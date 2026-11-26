param(
  [string]$NistDir = '',
  [string]$WorkDir = 'C:\SFPLAB-NIST',
  [string]$ReqFile = ''
)
# Helper of tools\nist-bridge.ps1 (not started by hand, not part of the deployed site).
# Reads a few library spectra from the NIST copy installed on this PC, so the GC-MS page can draw the measured
# spectrum of a peak against the library spectrum of the compound it was identified as.
#
# How: NIST's own search component (nistms32.dll in the MSSEARCH folder, the same one MS Search and AMDIS use;
# its interface is the public "NIST MS Search DLL" API, NISTMS.H). The automation files the bridge uses for
# searching (SRCRESLT.TXT) only carry hit lists, and lib2nist cannot open mainlib / replib, so this is the only
# supported way to get one library spectrum. The DLL is 32-bit, so the bridge starts this script with the
# 32-bit PowerShell (SysWOW64); it is a separate short-lived process, so a problem inside the DLL never takes
# the bridge down, and the library files are only open for the few milliseconds a lookup takes.
#
# The spectra belong to the licensed library: they are printed to stdout for the bridge to hand to the page of
# the same PC and are never written to disk here. Nothing in the NIST folder is changed.
#
# Request file: one line per spectrum, "lib<TAB>id<TAB>cas". With lib and id (from the search result's
# "Lib: <<mainlib>>; Id: 82549") the exact record is read; with only a CAS number, mainlib is tried first
# and then lib (replib has no CAS index). Output: one line of ASCII JSON,
#   {"ok":true,"spectra":[{"lib":"mainlib","id":82549,"cas":"4889-83-2","name":"...","formula":"C10H16","mw":136,"peaks":"27:73 29:49 ..."},null,...]}
# (null where nothing was found), or {"ok":false,"error":"..."}.

$ErrorActionPreference = 'Stop'
function Out-Json([string]$json) { [Console]::Out.WriteLine($json); [Console]::Out.Flush() }
function ConvertTo-JsonText([string]$s) {
  $sb = New-Object Text.StringBuilder
  foreach ($ch in $s.ToCharArray()) {
    $c = [int]$ch
    if ($ch -eq '"' -or $ch -eq '\') { [void]$sb.Append('\').Append($ch) }
    elseif ($c -lt 32 -or $c -gt 126) { [void]$sb.Append('\u').Append($c.ToString('x4')) }
    else { [void]$sb.Append($ch) }
  }
  return $sb.ToString()
}
function Stop-WithError([string]$msg) { Out-Json ('{"ok":false,"error":"' + (ConvertTo-JsonText $msg) + '"}'); exit 0 }

try {
  if ([IntPtr]::Size -ne 4) { Stop-WithError 'nist-spectrum.ps1 要用 32 位元的 PowerShell 執行' }
  $dll = [IO.Path]::Combine($NistDir, 'nistms32.dll')
  if (-not $NistDir -or -not [IO.File]::Exists($dll)) { Stop-WithError ('這份 NIST 裡沒有 nistms32.dll,無法讀取圖庫質譜:' + $NistDir) }
  if (-not $ReqFile -or -not [IO.File]::Exists($ReqFile)) { Stop-WithError '沒有要讀的項目' }

  $items = New-Object 'Collections.Generic.List[object]'
  foreach ($line in [IO.File]::ReadAllLines($ReqFile)) {
    if (-not $line.Trim()) { continue }
    $f = $line.Split("`t")
    $lib = if ($f.Length -gt 0) { $f[0].Trim() } else { '' }
    $id = 0; if ($f.Length -gt 1) { [void][int]::TryParse($f[1], [ref]$id) }
    $cas = if ($f.Length -gt 2) { $f[2].Trim() } else { '' }
    if ($lib -and $lib -notmatch '^[A-Za-z0-9_\-]{1,40}$') { $lib = '' }
    if ($cas -and $cas -notmatch '^\d{2,7}-\d{2}-\d$') { $cas = '' }
    $items.Add(@{ lib = $lib; id = $id; cas = $cas })
  }
  if ($items.Count -eq 0) { Stop-WithError '沒有要讀的項目' }
  if ($items.Count -gt 40) { Stop-WithError '一次最多讀 40 筆' }

  # libraries to open, in the order they are first needed; mainlib is added for look-ups by CAS number
  $libs = New-Object 'Collections.Generic.List[string]'
  $hasLib = { param($n) $n -and [IO.Directory]::Exists([IO.Path]::Combine($NistDir, $n)) }
  foreach ($it in $items) {
    if ($it.cas -and -not $libs.Contains('mainlib') -and (& $hasLib 'mainlib')) { $libs.Add('mainlib') }
    if ($it.lib -and -not $libs.Contains($it.lib) -and (& $hasLib $it.lib)) { $libs.Add($it.lib) }
  }
  if ($libs.Count -eq 0) { Stop-WithError '這份 NIST 裡找不到對應的圖庫資料夾' }

  Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SfplabNistDll {
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern bool SetDllDirectory(string p);
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern IntPtr LoadLibrary(string p);
  [DllImport("kernel32.dll")] public static extern uint SetErrorMode(uint m);
  [DllImport("nistms32.dll", CallingConvention=CallingConvention.Cdecl, EntryPoint="nistms_search")]
  public static extern void Search(int type, IntPtr io);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)] public delegate void Cb(IntPtr iq);
  public static void OnCb(IntPtr iq) { }
  public static Cb Keep = new Cb(OnCb);
  public static IntPtr CbPtr() { return Marshal.GetFunctionPointerForDelegate(Keep); }
  public static IntPtr Zero(int n) { IntPtr p = Marshal.AllocHGlobal(n); Clear(p, n); return p; }
  public static void Clear(IntPtr p, int n) { for (int i = 0; i < n; i++) Marshal.WriteByte(p, i, 0); }
  public static IntPtr Text(string s) { byte[] b = System.Text.Encoding.GetEncoding(1252).GetBytes(s); IntPtr p = Zero(b.Length + 8); Marshal.Copy(b, 0, p, b.Length); return p; }
  public static IntPtr Bytes(byte[] b) { IntPtr p = Zero(b.Length + 8); Marshal.Copy(b, 0, p, b.Length); return p; }
  public static string Read(IntPtr p, int off, int max) {
    byte[] b = new byte[max]; Marshal.Copy(new IntPtr(p.ToInt64() + off), b, 0, max);
    int n = Array.IndexOf(b, (byte)0); if (n < 0) n = max;
    // NIST stores Greek letters with the DOS code page (0xE0 alpha, 0xE1 beta, 0xEB delta); 437 has no beta, it gives sharp s
    return System.Text.Encoding.GetEncoding(437).GetString(b, 0, n).Replace('ß', 'β');
  }
}
'@
  # no "file not found" / critical-error boxes from the DLL: nobody is there to click them
  [void][SfplabNistDll]::SetErrorMode(0x8003)
  [void][SfplabNistDll]::SetDllDirectory($NistDir)
  if ([SfplabNistDll]::LoadLibrary($dll) -eq [IntPtr]::Zero) { Stop-WithError '載入 nistms32.dll 失敗' }

  $M = [Runtime.InteropServices.Marshal]
  # NISTMS_IO (NISTMS.H, #pragma pack 1, 32-bit pointers). The DLL shipped with MS Search uses the 6-byte record
  # locator { long loc; char ftype; char lib; } followed by 2 slack bytes, so both locators take 8 bytes
  # (checked on NIST 20: error_code sits at offset 88, not 80).
  $O = @{ num_libs = 0; lib_paths = 4; lib_types = 8; work = 12; active = 16; in_loc = 24; string_in = 32; out_loc = 48
          libms = 56; hit_list = 64; aux = 76; callback = 84; err = 88 }
  # NISTMS_SEARCH_TYPE
  # (PowerShell variable names ignore case: these must not be called $ID or $CAS, the look-up below has $id and $cas)
  $T_INIT = 0; $T_CLOSE = 1; $T_GET = 2; $T_CASNO = 6; $T_IDSRCH = 7; $T_SETVER = 38
  # NISTMS_AUX_DATA with 8-byte locators: ident 16, casno 20, mw 28, name 36 (512 bytes), formula 548 (24 bytes)
  $io = [SfplabNistDll]::Zero(256)
  $err = { $M::ReadInt32($io, $O.err) }
  $M::WriteIntPtr($io, $O.string_in, [SfplabNistDll]::Text('2.1.1'))
  [SfplabNistDll]::Search($T_SETVER, $io)
  if ((& $err) -ne 0) { Stop-WithError ('這個版本的 NIST 搜尋元件不支援(SET_VERSION ' + (& $err) + ')') }

  $dllWork = [IO.Path]::Combine($WorkDir, 'dllwork')
  [void][IO.Directory]::CreateDirectory($dllWork)
  $types = New-Object byte[] ($libs.Count + 1)
  for ($i = 0; $i -lt $libs.Count; $i++) { $types[$i] = if ($libs[$i] -eq 'mainlib') { 1 } elseif ($libs[$i] -eq 'replib') { 4 } else { 2 } }
  $paths = (@($libs | ForEach-Object { [IO.Path]::Combine($NistDir, $_) + '\' }) -join "`r")
  $M::WriteInt32($io, $O.num_libs, $libs.Count)
  $M::WriteIntPtr($io, $O.lib_paths, [SfplabNistDll]::Text($paths))
  $M::WriteIntPtr($io, $O.lib_types, [SfplabNistDll]::Bytes($types))
  $M::WriteIntPtr($io, $O.work, [SfplabNistDll]::Text($dllWork + '\'))
  $M::WriteIntPtr($io, $O.callback, [SfplabNistDll]::CbPtr())
  [SfplabNistDll]::Search($T_INIT, $io)
  if ((& $err) -ne 0) { Stop-WithError ('NIST 圖庫開不起來(代碼 ' + (& $err) + ')') }
  $M::WriteIntPtr($io, $O.work, [IntPtr]::Zero); $M::WriteIntPtr($io, $O.lib_paths, [IntPtr]::Zero); $M::WriteIntPtr($io, $O.callback, [IntPtr]::Zero)

  $active = [SfplabNistDll]::Zero(8); $M::WriteIntPtr($io, $O.active, $active)
  $hl = [SfplabNistDll]::Zero(512); $locs = [SfplabNistDll]::Zero(6 * 64); $M::WriteIntPtr($io, $O.hit_list, $hl)
  $ms = [SfplabNistDll]::Zero(16384); $aux = [SfplabNistDll]::Zero(4096)
  $strBuf = [SfplabNistDll]::Zero(64); $M::WriteIntPtr($io, $O.string_in, $strBuf)
  $setStr = { param([string]$s) [SfplabNistDll]::Clear($strBuf, 64); $b = [Text.Encoding]::ASCII.GetBytes($s); $M::Copy($b, 0, $strBuf, [Math]::Min($b.Length, 60)) }
  # returns the 6 locator bytes of the record, or $null
  $find = { param([string]$lib, [int]$id, [string]$cas)
    $li = $libs.IndexOf($lib); if ($li -lt 0) { return $null }
    $M::WriteByte($active, 0, [byte]($li + 1)); $M::WriteByte($active, 1, 0)
    [SfplabNistDll]::Clear($locs, 6 * 64)
    $M::WriteInt32($hl, 0, 32); $M::WriteIntPtr($hl, 4, $locs); $M::WriteInt32($hl, 8, 0)
    $M::WriteInt32($io, $O.out_loc, 0); $M::WriteInt16($io, $O.out_loc + 4, 0)
    $M::WriteInt32($io, $O.err, 0)
    $b = New-Object byte[] 6
    if ($id -gt 0) {
      & $setStr ([string]$id)
      [SfplabNistDll]::Search($T_IDSRCH, $io)                      # the location comes back in output_spec_loc
      if ((& $err) -ne 0 -or $M::ReadInt32($io, $O.out_loc) -eq 0) { return $null }
      $M::Copy([IntPtr]($io.ToInt64() + $O.out_loc), $b, 0, 6)
    } else {
      & $setStr $cas
      [SfplabNistDll]::Search($T_CASNO, $io)                   # locations come back in the hit list
      if ((& $err) -ne 0 -or $M::ReadInt32($hl, 8) -lt 1 -or $M::ReadInt32($locs, 0) -eq 0) { return $null }
      $M::Copy($locs, $b, 0, 6)
    }
    return ,$b
  }
  $out = New-Object Text.StringBuilder
  [void]$out.Append('{"ok":true,"spectra":[')
  $first = $true
  foreach ($it in $items) {
    $json = 'null'
    try {
      $loc = $null; $lib = ''; $byId = $false
      if ($it.lib -and $it.id -gt 0) { $loc = & $find $it.lib $it.id ''; $lib = $it.lib; $byId = [bool]$loc }
      if (-not $loc -and $it.cas) {
        foreach ($l in @('mainlib', $it.lib)) { if (-not $l -or $loc) { continue }; $loc = & $find $l 0 $it.cas; $lib = $l }
      }
      if ($loc) {
        [SfplabNistDll]::Clear($ms, 16384); [SfplabNistDll]::Clear($aux, 4096)
        $M::Copy($loc, 0, [IntPtr]($io.ToInt64() + $O.in_loc), 6)
        $M::WriteIntPtr($io, $O.libms, $ms); $M::WriteIntPtr($io, $O.aux, $aux); $M::WriteInt32($io, $O.err, 0)
        [SfplabNistDll]::Search($T_GET, $io)
        $n = $M::ReadInt32($ms, 0); $ident = $M::ReadInt32($aux, 16); $casno = $M::ReadInt32($aux, 20)
        # the record must be the one asked for; anything else means this DLL lays its structures out differently
        $want = if ($byId) { $ident -eq $it.id } else { [string]$casno -eq ($it.cas -replace '-', '') }
        if ((& $err) -eq 0 -and $n -gt 0 -and $n -le 800 -and $want) {
          $pk = New-Object Text.StringBuilder
          for ($i = 0; $i -lt $n; $i++) {
            $mz = $M::ReadInt32($ms, 4 + 4 * $i); $ab = $M::ReadInt32($ms, 4 + 3200 + 4 * $i)
            if ($mz -gt 0 -and $mz -lt 5000 -and $ab -gt 0) { if ($pk.Length) { [void]$pk.Append(' ') }; [void]$pk.Append($mz).Append(':').Append($ab) }
          }
          $c = [string]$casno
          $casText = if ($casno -gt 9999) { $c.Substring(0, $c.Length - 3) + '-' + $c.Substring($c.Length - 3, 2) + '-' + $c.Substring($c.Length - 1) } else { '' }
          $json = '{"lib":"' + (ConvertTo-JsonText $lib) + '","id":' + $ident + ',"cas":"' + $casText + '","name":"' + (ConvertTo-JsonText ([SfplabNistDll]::Read($aux, 36, 512))) +
                  '","formula":"' + (ConvertTo-JsonText ([SfplabNistDll]::Read($aux, 548, 24))) + '","mw":' + $M::ReadInt32($aux, 28) + ',"peaks":"' + $pk.ToString() + '"}'
        }
      }
    } catch { $json = 'null' }
    if (-not $first) { [void]$out.Append(',') }
    [void]$out.Append($json); $first = $false
  }
  [void]$out.Append(']}')
  $M::WriteInt32($io, $O.err, 0)
  try { [SfplabNistDll]::Search($T_CLOSE, $io) } catch {}
  Out-Json $out.ToString()
} catch {
  Stop-WithError ('讀取圖庫質譜失敗:' + $_.Exception.Message)
}
