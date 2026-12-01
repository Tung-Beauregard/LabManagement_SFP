# SFPLAB 實驗室管理系統 — 專案指引

這份檔案給 Claude Code 開場時讀。目的是讓你(另一個 Claude)不必重問就能理解這個專案的架構、慣例與已知地雷,直接接手開發。

---

## 專案是什麼

森林化學研究室的實驗室管理系統,部署為 GitHub Pages 上的**單一 HTML 檔** (`index.html`),後端用 Firebase Firestore。UI 全程使用繁體中文。

- 部署位置:`tung-beauregard.github.io/LabManagement_SFP/`
- 後端:Firebase Firestore(專案 `labmanagementapp-d5b03`),Firebase SDK 10.13.2+
- 前端:單一 HTML,inline CSS 與 JavaScript,無建置步驟
- 檔案規模:約 12000 行

系統管理:藥品清單、試材清單、樣品清單、儀器管理、值週生輪值、圖書借閱、採購與報修流程、賣場清單、圖譜分析工具。

---

## 最重要的工作原則

### 1. 單一檔案、無建置
整個系統就是一個 `index.html`。不要拆檔、不要引入打包工具、不要改成需要 build 的架構。單檔部署 GitHub Pages 的優勢是零建置、零快取問題、備份就是一個檔。這是刻意的架構選擇。

### 2. 權威來源永遠是 git 上的版本
**絕對不要**用瀏覽器「另存網頁」匯出的檔案當基底。另存的檔案會被瀏覽器凍結當下的動態 DOM 內容(例如把 JS 執行後填入的清單變成靜態 HTML),而且常被瀏覽器外掛(如翻譯外掛 immersive-translate)注入雜訊、把 CDN 資源路徑改成本地路徑。這在過去造成過整段「幽靈靜態內容」殘留的問題。一律以 repo 裡的 `index.html` 為準。

### 3. 改動要精準、不擅自加東西
使用者偏好嚴格照要求改,不要加未要求的功能。若某個改動有副作用或牽涉架構決策,先說明、先討論,不要直接做。有新功能構想時先提出討論,範圍確定再實作。

### 4. 每次改完要驗證
改完至少做:CSS 大括號平衡檢查、抽出所有 inline `<script>` 跑 `node --check` 語法檢查、確認沒有未定義的 CSS 變數。有 Playwright 可用時,對關鍵流程做 headless 測試(這個專案已有這個測試慣例)。

### 5. 每次改完要更新版本號
只要動到 `index.html` 的內容,就把檔頭 `<meta name="app-version" content="...">` 的版本號往上加,格式 `YYYY.MM.DD.N`,同一天第二次改就是 `.2`(2026.08.05 以前用過 `YYYY.MM.DD-N` 的破折號格式,現在一律用點)。

這個值不是裝飾:頁面有更新偵測邏輯會定時抓自己的檔頭比對這個 meta,不一樣才會提示使用者更新,並用 `?v=` 重載破快取。版本號沒動的話,已經開著頁面的人不會收到提示,重整拿到的也可能還是快取裡的舊版,等於改了沒生效。

版本號要跟功能修改放在**同一個 commit**;分兩次推的話,中間載入頁面的人會拿到新程式碼配舊版本號,之後就不會再被提示更新。

---

## UI 與文案慣例

- 全程繁體中文
- UI 文案用分號和逗號,**不要用破折號(em-dash)**
- 不要用破折號是通用偏好,回覆使用者時也一樣
- `roomLabel()` helper:只對數字型房號(602/603)加「室」,不對「經德」「林場」加(避免「經德室」「林場室」)

---

## 主題系統

- 日間模式:實驗紀錄簿風格(近直角圓角 2px、細格線、無陰影)
- 夜間模式:深墨綠底配薄荷綠重點
- 兩套主題字體、圓角、版面完全一致,切換時只有顏色變
- 切換靠 `<html data-theme="day|night">`,設定存在該裝置的 localStorage(不共用、不佔 Firestore)
- 主題在 `<head>` 最前面用一小段 script 先套用,避免夜間模式先閃白底
- 所有顏色都走 CSS 變數(`--panel`, `--ink`, `--pine`, `--line` 等),日夜兩套變數對稱定義。新增 UI 時**務必用變數,不要硬編碼顏色**,否則夜間模式會出現亮塊
- **第二個軸:介面風格**。`<html data-skin="botanic">` 是「標本館」風格(日間 = 植物標本館:羊皮紙底、深林綠、襯線標題;夜間 = 實驗室儀表:深墨綠底、螢光薄荷、等寬字標題),同樣存 localStorage(`ui-skin`),與日夜獨立。所有規則都以 `html[data-skin="botanic"]` 為前綴疊在經典版之上,沒有這個屬性就是原本的經典日夜版,不能動到經典版的規則。側欄 emoji 圖示在這個風格下由 CSS mask 的 SVG 線條圖示取代(以 `data-page` 選擇),按鍵浮起、主要按鈕光暈、頁面淡入、彈窗放大、側欄底塊滑動這些動態也只在這個風格下啟用,並尊重 `prefers-reduced-motion`
- 標本館風格的「開場自畫線」:頁首底線用 `.hdr::after` 的 scaleX 畫出;首頁右上角的植物線稿(日)與層析圖(夜)是 `#page-dashboard` 裡的 inline SVG(`.bot-leafmark` / `.bot-ticmark`),用 `pathLength="1"` 加 stroke-dashoffset 描線,每次進首頁重播。夜間版另有同步 LED(`#syncLed`,離線或即時同步失敗轉琥珀色)與統計數字跑動、低庫存數字閃爍(MutationObserver 監看 `.stat .n` 與 `.dash-chip .n`)
- **Ctrl+K / Cmd+K 快速搜尋**(所有風格都有,標本館風格側欄另有按鈕):`cmdkIndex()` 每次開啟時從 items / matItems / smpItems / 儀器 / libraryBooks / todoItems 現算索引,另外也收已經即時同步在手上的 Firebase 資料:圖譜(spectraItems,含 GC 峰的成分名)、採買及報修(cpItems)、今天以後的儀器預約(iulItems)、藥品使用登記(culItems,非管理員只看自己的)、GC 的 KI 資料庫(gcKidb,選了會切到 GC 並送 `{gcOpenKi:名稱}` 打開 KI 面板篩出那一筆)、賣場清單(用品名、賣場、規格、留言內容都找得到)與賣場黑名單;儀器的使用步驟與維修紀錄文字放在儀器的關鍵字裡。頁面與動作永遠在最前;有輸入時每一類最多 6 筆,使用紀錄才不會把其他結果擠掉;選到項目會先 `switchPage` 再開該項目的詳細頁。清單每一項有框線、項目之間留 6px,避免手機上點錯

---

## Firestore 資料架構

- **每個項目一份文件**,分散在各 collection(不是每個 collection 一份大文件)。原因:embedded base64 照片會讓單一文件逼近 1MB 上限
- 共用設定用 blob 文件存在 `lab-data/` 底下(如 `system-settings-data`),用 `window.storage.set(KEY, JSON.stringify(data), true)` 寫入、`watchBlob(KEY, cb)` 即時同步。`watchCollection` 和 `watchBlob` 的第四個參數可以攔截錯誤(傳回 true 表示處理掉了),規則還沒放行的新功能用它顯示「還沒開通」,不要跳「同步中斷」
- 扣庫存、值週打勾、圖書借還都用 `runTransaction`,避免並發覆蓋
- 整批覆蓋(`fsReplaceAll`)只用於匯入備份,平常新增編輯都是單筆 `fsSetItem`。`fsReplaceAll` 依筆數(400)與內容大小(約 8 MB)分批送出,圖譜一筆就可能接近 900 KB
- `fsSetItem` 遇到同一筆資料正在存:內容完全相同(連點兩下)就共用前一次的結果;內容不同就排在前一次後面再寫一次(前一次是新增時,沿用它拿到的文件代號)。不要改回一律共用:斷線時 `set()` 要等連線回來才結束,使用者重開同一筆補資料再存,第二份內容會從來沒送出
- **全部資料備份**(帳號管理頁):匯出前一定要 `appDataLoaded`(資料沒載完時記憶體裡的清單是空的,拿那種檔還原會清掉整個集合);圖譜(`spectra`)、GC 雲端樣品與賣場清單不在開頁時的初次載入,匯出當下直接向資料庫讀;GC 的四份共用資料原樣存字串在 `raw_blobs`,還原時原樣寫回;每個集合另記 `counts`。匯入前確認框列出各集合「備份幾筆 / 目前幾筆」,備份裡是空陣列而現在有資料的集合不動,並先自動下載一份目前的資料(`SFPLAB匯入前自動備份_日期.json`)。新增 collection 或共用 blob 時要記得加進 `FULL_BACKUP_COLLECTIONS` / `FULL_BACKUP_LIVE_COLLECTIONS`(不在開頁載入裡的)/ `FULL_BACKUP_BLOBS` / `FULL_BACKUP_RAW_BLOBS`,並在 `FULL_BACKUP_LABELS` 給中文名稱。照片、儀器附件與圖譜原始檔在 Storage,不在備份檔裡
- **換頁會收起所有彈窗**(`closeAllModals`):藥品、試材、樣品表單走各自的關閉函式(`FORM_CLOSERS`),新增模式才會把最後打的字存進草稿。快速搜尋(Ctrl+K)疊在表單上面也叫得出來,選了項目會換頁,所以 `cmdkRun` 先用 `dirtyFormOverlay()` 看有沒有沒存的修改,有就先問
- **編號搶號(`id-claims` 集合)**:`CHEM-0012`、`W_Au_L_MeAcE_01` 這類「前綴+序號」的 id 是前端從清單取最大值加一算出來的,兩個人同一瞬間新增會算出同一號。`fsClaimFreeId` 先查該集合有沒有同 id 的既有文件,再用 transaction 在 `id-claims` 建「集合__編號」的佔位文件;搶輸的那邊會自動往下一號試並 toast 告知。正式寫入失敗時佔位文件會放掉。規則還沒放行 `id-claims` 或離線時 transaction 失敗,就退回只做查詢檢查,新增不會因此壞掉。佔位文件刻意不隨項目刪除而刪除,已印成 QR 的編號不該被重用

### 權限模型
- 權限採 role 判斷(member / admin / super_admin),用戶端與規則層雙重把關
- Firestore 規則檔在這個 repo 之外另行維護。新增 collection 時要同步在規則檔補上對應段落,位置插在 `system-settings-data` 之後、`match /{document=**}` catch-all 之前
- 規則檔用到的 helper 命名:`isActive()`, `isAdmin()`, `isSuperAdmin()`, `createdByRequester()`, `creatorUnchanged()`
- 交付規則時給**完整檔案**可直接貼上,不是只給新增片段

> 這個 repo 是公開的,所以安全現況、已知取捨與待補強項目都不寫在這裡。要處理相關工作時直接問使用者,他手上有本機筆記。

---

## 主要模組現況

- **藥品危害性(GHS)**:`GHS` 照官方 GHS01–09 排序,`code`(explosive、flammable、oxidizing、gas、corrosive、toxic、irritant、health、environment、none)存在藥品的 `hazards` 陣列,不可改名(gas 是 2026-10 新增)。圖示是官方 GHS 圖示(Wikimedia Commons 的 GHS-pictogram-*.svg,公有領域),清掉 metadata 與編輯器屬性後內嵌在 `GHS_PICTO`,`ghsIconSvg(code,size)` 畫出來。新增/編輯表單的選擇器是大圖示方塊(手機一排三個),可複選、選到的打勾,「無/未知」和其他互斥;狀態一律由 `syncHazPicker()` 對齊
- **藥品的兩個號碼**:藥品編號 `CHEM-0012` 是身分,一瓶一號、永遠不改,QR 與網址都用它;櫃位編號(`A上-3`)給人找東西、歸位用,存成數字 `slot_no`,顯示時由 `slotPrefix(location)` 加上去(藥品櫃A-上 → A上、溶劑櫃A → 溶A、溶劑櫃小A → 小A、LC溶劑櫃 → LC、冷凍與冷凍庫都是「冷凍」,其他位置用名稱本身),`slotCode(item)` 組字。號碼以前綴為一組:表單欄位留空就自動編該組最大號 +1(`nextSlotNo`),換位置時欄位清空改編新的一組;自己填的號碼撞到別瓶會擋下,但號碼和原本相同時不擋(已經重號的瓶子也要能改存量);照片上傳完會再查一次,存完 4 秒後還有重號就跳警告。`handleSave` 整筆重建文件,`slot_no` 一定要在 payload 裡。舊文件沒有 `slot_no`,顯示空白,下次編輯存檔時自動編號。2026-10 依原本 Excel 藥品清單的原編號順序編好號
- **櫃子**:`cabinetOf(location)` 把「藥品櫃A-上/中/下」合成「藥品櫃A」,其他位置自己就是一個櫃子。藥品清單位置選單最上面有「整個櫃子」(值是 `cab:藥品櫃A`),`?item=cab:藥品櫃A` 會切到藥品清單並套用這個篩選(`applyCabinetFilter`,同時清掉搜尋字與危害篩選)
- **掃描 QR**(藥品清單工具列、Ctrl+K「掃描」):動態建立 `#qrScanOverlay`,有 `BarcodeDetector` 就用,沒有(iOS Safari、桌機 Chrome)才臨時從 jsdelivr 載入 jsQR 1.4.0(cdnjs 沒有這個套件)。掃到的字交給 `parseScannedCode`:網址只取 `?item=`,不會照著網址跳轉;只有編號(瓶蓋)就到藥品、樣品、試材、儀器清單找。開項目一律走 `openItemLink(type,id)`(`tryDeepLink` 也用它),找不到回傳 false。相機在關閉、切頁(`closeAllModals` 只拿掉 show,用 MutationObserver 跟著關)、切到背景時都會停;「改用拍照辨識」在手機會切到相機 App,這時只暫停即時畫面(`pauseQrLive`),回來還要收照片
- **藥品標籤**(管理員功能頁):勾選藥品或櫃子後下載給 EPSON Label Editor「匯入資料」用的 Excel(SheetJS)。實驗室的標籤機是 LW-600P(180 dpi,QR 一格最小 0.28 mm),12 mm 帶放不下網址 QR,所以瓶蓋(12 mm 方形)的 QR 只放藥品編號、下面印櫃位編號,要用網站的掃描;瓶身與櫃子(24 mm)的 QR 是網址。網址一律用 `LABEL_BASE_URL`(正式網址),在本機預覽產生的標籤才不會帶到 localhost。Label Editor 的範本(.lea 是 MFC 二進位格式)由使用者在 Label Editor 裡做,網站只產生資料
- **採購流程**:看板(6 欄含「已審核待訂購」)、比價工具(SheetJS 匯入 Excel)、支援藥品與耗材/儀器維修兩種類型
- **採買比價審核表**(`buildPurchaseReviewReport`):品項預設依新增時間(舊的在前);預覽畫面 # 欄的 ▲▼ 可調順序,編號整張連號,按鈕列印時藏起來(`.rep-move`)。調過的順序存在這台電腦的 localStorage(`cp-report-order`,`cpReviewItemsOrdered`),之後新進來的待審核項目接在後面照時間排;「恢復依時間排序」清掉。只影響這張表,不改採買資料
- **儀器管理**:緊湊格狀卡片、房號色碼(602/603/經德/林場)、軟體備份記錄、使用步驟頁
- **值週生**:逐項完成追蹤(記錄誰完成)、進度條、可展開明細
- **儀表板**:預設首頁,狀態藥丸與警示彙整卡
- **賣場清單**(`page-shops`,函式與元素都以 `shp` 開頭,2026-12 新增):用來查東西之前在哪家買、避開踩過雷的賣場。**獨立功能,和「採買及報修」無關,不要連動**;細節見「賣場清單細節」
- **圖譜分析(圖譜分析頁)**:子標籤 LC(未做)/ GC / FTIR / UV-Vis / 比色計算 / TGA / DSC
- **圖譜(藝廊頁)**:存好的圖譜縮圖牆,可綁定試材/樣品,可回 FTIR 編輯
- **總管理員功能**:側邊欄頁籤排序與改名(Firestore 同步)、儀器與存放位置的新增/編輯/刪除
- **側邊欄頁籤名稱**:預設名稱取自 HTML(`DEFAULT_NAV_LABELS`),改過的存在 `system-settings-data` 的 `nav_labels`({頁面: 名稱},最多 12 字,和預設相同就不存)。開頁時把「文字剛好等於預設名稱」的地方記在 `NAV_LABEL_TARGETS`(側欄、該頁頁首 h1、首頁快捷按鈕),`applyNavLabels` 只換這些;快速搜尋的頁面項目用 `navLabel()`,舊名稱留在搜尋關鍵字裡。`normalizeSystemSettings` 會丟掉不認得的鍵,新增設定欄位一定要加進去
- **首頁頁籤**:不在首頁時也有淺底色、左側色條與細框(`.nav-item[data-page="dashboard"]:not(.active)`),和下面的頁籤多隔 10px
- **側欄自動收合**(桌機有滑鼠才有,`@media (min-width:681px) and (hover:hover)`;手機抽屜與觸控平板不變):平常只剩 60px 寬的一排圖示,滑鼠移上去(或鍵盤 `:focus-visible` 移進去)稍停才展開成 196px、浮在內容上,展開時用負的 `margin-right` 抵掉多出來的寬度,右邊內容不跳。所有列都不換行,展開前後圖示位置不變(才不會點錯),所以自動收合時太長的頁籤名稱(約 8 個字以上)展開後會被截掉;收合時名稱、身分標籤、登出、檢查更新用 `visibility` 藏起來(點不到),身分改顯示一個正方形小方塊(`#ub_mini`,`renderUserBadge` 填:英數縮寫和手機版頭像一樣放兩碼,中文只放第一個字,因為兩個中文字在 28px 的方塊裡會擠成上下兩行),版本列只留同步燈。小方塊對 `.side-head`(包住標題與身分區的外層)置中再往上 7px(側欄上緣內距的一半),剛好落在側欄頂端和分隔線的正中間;只對身分區置中的話,上面隱藏的標題會讓它看起來偏低。`.side-head` 只是定位用的外層,不要加內距或邊框(身分區的下邊界要能穿出去,各模式的間距才會和沒包之前一樣,有量過 16 種模式逐一比對)。身分標籤(`#ub_code`)一定要跟著不換行,否則收合時會被擠成一字一行,也讓展開前後高度不同、圖示跳動(踩過的坑)。側欄底部「固定展開側欄」切 `html[data-nav="pin"]`(localStorage `nav-pin`,和主題一樣在 `<head>` 先套用)就是原本的樣子;切換後送一次 `resize` 讓圖表與選中底塊重新量
- **試材清單 / 樣品清單**:樣品以 `material_id` 連回試材,兩邊的詳細卡可互相跳轉;細節見下一節

---

## 試材與樣品模組細節

### 試材與樣品的關聯
- 資料模型沒有變:樣品文件自己存一份 `species`、`name_zh`、`source`、`acquired_date`、`part`(從試材**複製**過來,不是參照),另外用 `material_id` 記來源試材。其他模組(GC 匯出對話框、圖譜綁定、Ctrl+K、備份)都直接讀樣品上的這些欄位,所以不能改成只存連結
- 試材詳細卡用 `smpItems.filter(s=>s.material_id===item.id)` 反查「由這個試材製備的樣品」,並有「以此試材新增樣品」(`startSmpFromMaterial`);樣品詳細卡有「來源試材」可跳回去。樣品快照更新時要一併 `renderMatTable()`,因為試材表格有「已製備樣品」計數
- 樣品表單選了來源試材就帶入並**鎖住**中文名稱、學名、來源、取得日期(`smpLockedFields`),要改得先按「解除連結」。**部位不鎖**:同一個試材(例如全果)可能只取果皮或種子來萃取。**要鎖哪些欄位看試材本身有沒有填,不看表單現值**(`lockSmpMaterialFields`):試材的中文名稱是選填、樣品卻必填,使用者自己補的值之後重開還要能改;依表單現值判斷的話,重開時就會把使用者自己打的字也鎖住。重選試材時,試材沒填的欄位只清掉「上一個試材帶進來的」值,使用者自己打的保留
- 連結的試材後來被刪掉時,`populateSmpSelects(currentMaterialId)` 會補一個「(試材已刪除)」選項,否則 select 對不到值,一存檔 `material_id` 就默默變成 null

### 樣品表單(四個步驟:試材、萃取、重量與萃取率、照片)
- 一筆樣品是**分好幾天填完**的(第一天鮮重與含水量取樣,隔天烘乾後的乾重,再過幾天才有萃取物重量),所以允許含水量只填一部分先存;萃取率框會列出「還缺」哪幾項,清單上有琥珀色的待補標籤(`smpPendingTags`:含水量只填了一部分,或已有絕乾重卻沒有萃取物重量。刻意只挑這兩種沒有疑義的情況,免得對本來就不打算填的樣品一直提醒)
- **絕乾重有兩種來源**,由 `s_dry_mode`(hidden input,`moisture` / `manual`)切換。含水量模式下絕乾重是唯讀的,隨時依「試材鮮重 × (1 − 濕基含水率)」重算(`recomputeSmpDry`);手動模式下絕乾重自己填,含水量區只有在還有內容時才顯示(附一行「只留作紀錄」的說明),因為藏起來的值一樣會被驗證、被存進去,唯讀的人也要看得到原本量測的數值與照片
- **`s_dry_mode` 不寫進 Firestore**,只存在表單與草稿裡。開啟既有樣品或舊版草稿時由 `inferSmpDryMode` 從數值推斷:**只有「重算後 `toFixed(3)` 的結果和存著的絕乾重一模一樣」才算含水量模式**,其餘一律當手動。不要改成容差比對:手動填的 1082.1627 會落在容差內被判成換算模式,然後被改寫成 1082.163。這是為了保證「只是打開再存檔」不會動到使用者原本的絕乾重,改這段邏輯前先想清楚這件事
- 同理,`smpStoredRate`:匯入的舊資料可能只有萃取率、沒有任何重量。絕乾重與萃取物重量都還空著時,`updateExtractionRate` 保留原本的萃取率,不會因為使用者動了鮮重或切了一下模式就清成空白(`openSmpForm` 設定,新增與清除時歸零)
- 表單狀態一律靠 `syncSmpFormState()` 一次對齊(分離部、溶劑或萃取物、含水量、絕乾重、萃取率、鎖定、編號),`syncSmpLocks()` 是唯一決定欄位 disabled 的地方(唯讀模式、試材鎖定、日期未知三件事一起算;以前分散設定,後面的迴圈會把「日期未知」時該停用的日期欄重新打開)
- 編號規則沒變,**格式不可以改**(已經印成 QR 貼在瓶子上),編輯既有樣品也不重算。`nextSeqForPrefix` 要求前綴之後整段都是數字:粗萃物的前綴同時是分離部編號(`…_MeE_HexF_03`)的開頭,只用 `startsWith` 比對會把分離部的序號算進粗萃物(踩過的坑)

### 彈窗外框點一下關閉
- 在輸入框裡按住滑鼠選字、放開時游標跑到框外,瀏覽器會把這次 click 的 target 算成外框(兩者的共同祖先),以前就被當成「點外面」而關掉、填的內容全沒了。主程式最前面有一段 capture 階段的攔截:click 落在 `.overlay` / `.ui-dialog-overlay` / `.cmdk` 本身、但 pointerdown 不是在同一個元素上就擋掉(程式自己 dispatch 的 click 不擋,未存檔確認那段要靠它)。新增彈窗沿用這三種外框 class 就自動受保護。GC iframe 是另一個 document,裡面的 `.panel`(KI 資料庫、烷類組合)另有一段同樣的攔截

### 表單共通的地雷(藥品、試材、樣品三個表單同一套寫法)
- **草稿計時器**:`debounce()` 回傳的函式有 `cancel()` 與 `flush()`。關閉表單時編輯模式要 `cancel()`、新增模式要 `flush()`;儲存成功後先 `cancel()` 再 `clearDraft()`。以前沒有這兩步,700ms 的計時器會在表單關閉、`editingId` 被設回 null 之後才觸發,把剛編輯的既有資料整張存成「新增草稿」,下次按新增就冒出上一筆的內容(踩過的坑)
- **儲存鎖**:用「第幾次開啟表單」的計數(`smpFormSession` / `smpSavingSession`,試材是 `mat…`,藥品是 `chem…`)擋同一張表單重複送出,只停用儲存、刪除、清除三顆鈕;**取消與 ✕ 不能鎖**,離線時 Firestore 的 `set()` 要等連線回來才會結束,鎖住就關不掉表單。表單上的值在第一個 await 之前一次抓齊,儲存完成時只有畫面上還是同一次開啟的表單才收尾(關表單、清草稿);使用者中途去開了別筆,就不要動那張表單。建立者欄位要從函式開頭抓到的 `existingItem` 取
- **編輯存檔以最新文件為底**(`mergeOntoLatest(list, existingItem, data)`):表單只認得自己的欄位,直接 `set(表單內容)` 會洗掉別的功能或新版程式寫進去的欄位(藥品的 `slot_no` 就被這樣洗掉過)。合併只做第一層,樣品的 `moisture` 另外合併。新增欄位時表單照樣要把自己的欄位寫齊,不能靠合併補
- **藥品存量**:扣庫存是另一條路(使用登記的 transaction),藥品表單開著時存量可能已經被扣過。開表單時記下存量(`chemFormQtyAtOpen`),存檔時欄位沒動過就沿用即時同步拿到的最新存量,不要把開表單時的舊數字寫回去
- 「複製並編輯」與「以此試材新增樣品」開的是預先填好的新增表單,手上有草稿時先 `confirmReplaceSmpDraft()` 問過再取代,不要把兩份內容混在一起;採購的「快速新增至藥品清單」同理,用 `openForm(null,{noDraft:true})` 開、`await` 完才填值(`openForm` 是 async,不等的話草稿會在之後蓋掉帶入的值)。只有這種新增存好才移除那張採購卡,記號是 `chemCpSourceId`(只在快速新增設定,開表單與關表單都清掉);不要再借用採購對話框的 `cpActionId`,它在標記訂購 / 到貨時也會被設上
- 表格列的刪除鈕與縮圖一律 `createElement` / `addEventListener` 綁定,不要用 inline `onclick` 拼字串;寫進 `innerHTML` 的資料欄位一律過 `escapeHtml`(數字欄位也一樣,文件裡存的不一定是數字)。還留著的 inline `onclick` 字串參數用 `jsArg(v)`(轉成 JS 字串常值再跳脫;`'${escapeHtml(v)}'` 擋不住,瀏覽器會先把 `&#39;` 還原成引號),放進 `src` / `href` 的網址用 `safeUrl(u)`,圖譜存的 SVG 用 `sanitizeSvg(svg)`(只留繪圖元素;各圖譜工具新增元素種類時要加進 `SVG_SAFE_TAGS`)
- **藥品使用登記**的編號是 `CUL-<文件代號>`(一般成員只同步得到自己的紀錄,從本機清單取最大號加一會人人都是 CUL-0001);舊資料裡仍有不同人同編號的紀錄,所以刪除一律認 `_doc_id`。「儲存並扣除庫存」不經過 `fsSetItem`,有自己的防連點(`culSaving`)

---

## 賣場清單細節

使用者指定:主畫面是小卡、主要寫**品名**;點開是「在哪買過」加**一個留言板**,不要星星評分;黑名單**大家都能加入、修改、移出**。賣場的真實名稱只放在資料庫,不要寫進程式碼或 repo(測試與草稿用甲紙行、丙五金這類假名)。

- **四個集合,一筆一份文件**,多人同時寫才不會互相蓋掉:`shop-items`(品名)、`shop-buys`(每買一次一筆)、`shop-messages`(一則一份)、`shop-blacklist`(一家一份)。監聽在 `shpStartSync`(從 `startRealtimeSync` 呼叫,**不要放進 `loadAllAppData`**:規則沒放行時整頁會載入失敗);四個都收到第一次資料才畫,避免先閃「還沒有紀錄」。規則還沒放行時頁面寫「還沒開通」、停用新增鈕
- **同名合成一張**:`shpNorm`(NFKC、去掉所有空白與看不見的字元、小寫)相同就當同一樣東西或同一家賣場。兩個人同時新增同一樣會有兩份品名文件,`shpModel` 以品名分組,畫面仍是一張小卡;`shpOpenId` 記的是品名文件的代號,改名或合併後仍對得到。改品名(建立者或管理員)要把同組的文件一起改;改成已經有的名稱等於合併,會先問
- **購買紀錄只新增、不覆蓋**:詳細頁一家只列最新的一筆(先比購買日期,沒填日期的排最後,同一天比記錄時間),這筆沒貼連結就沿用之前那筆的。記錄的人與管理員可以修改、刪除。沒有購買紀錄的東西不顯示小卡,品名與留言留著,再記同一樣就回來
- **記一筆**用 `db.batch()` 把品名(新的才建)、購買紀錄、留言一起寫入。`id` 不要用「前綴+序號」的格式(會觸發 `fsClaimFreeId`),這裡一律用 Firestore 自動代號
- **黑名單**的文件代號是 `s:` 加上正規化後的賣場名稱(`/` 換成全形),用交易建立,同一家加不了第二次。修改時在交易裡比對打開表單時的內容:別人剛改過就顯示對方寫的、再按一次才蓋過去;剛被移出就改成重新加入。移出會刪掉所有正規化後同名的文件
- **留言框是固定的 HTML**:即時同步只換它上下的清單(`shpSetHtml`,內容沒變就不動 DOM),打到一半的字、游標與注音選字才不會不見。送出成功才清空,失敗時字留著
- 三個彈窗在 HTML 裡的順序(詳細頁、記一筆、黑名單)不要換:兩張表單疊在詳細頁上面,Esc 關的是排最後的那個。每次打開表單都換一個新的 `shpForm` / `shpBForm` 物件,存完回來時用它認是不是同一張(斷線時寫入要等連線回來才結束);只停用儲存鈕,取消與 ✕ 不能鎖
- **連結**:`shpCleanUrl` 從貼上的分享文字取出網址,只收 http(s);`shpHref` 在顯示時再檢查一次,規則也會擋。黑名單的賣場不顯示連結
- 規則對「修改不存在的文件」回的是 `permission-denied`(不是 `not-found`),所以修改購買紀錄前後都自己看那筆還在不在,才不會把「已經被刪掉」講成「沒有權限」(踩過的坑)
- 字數上限(品名與賣場 60、規格 100、連結 2000、留言 2000、原因 1000)在輸入框、程式與規則三邊都有,要改就一起改

---

## 圖譜分析模組細節(近期重點)

### FTIR(圖譜分析頁的 FTIR 子標籤)
- 完整功能:上傳 .asp/.spc、找峰、官能基指認、KM/ATR 轉換、疊圖比對、匯出 PNG/SVG/CSV
- 官能基對照表 `FTIR_BANDS`:英文短標(如 `C-H (CH₂ asym)`、`Aromatic C-H`)+ 中英雙語詳細。以不含氮有機物為主,含氮官能基收錄但不加權
- **峰標籤對齊**:垂直排列(rotate -90)、`text-anchor="start"` + `dominant-baseline="middle"`,x 對齊峰尖。rotate(-90) 之後文字由下往上讀,`start` 才會從峰頂上方往上長;用 `end` 會往下長、壓在峰上(2026-08 到 2026-09-29 之間就是這樣,踩過的坑)。**不要用 `dominant-baseline="central"`**,那會讓標籤系統性偏左(踩過的坑)
- 密集峰的標籤仍會與鄰峰交疊,這是垂直標籤的空間限制;若要徹底解決需做引線法(標籤拉到圖頂 + 細線接回峰尖),尚未實作
- **X 軸波數範圍**(標題與座標軸卡片,`ftirState.xmax` 左端 / `xmin` 右端,`ftirResolveRange`):兩格都空時畫法與以前完全相同(4000 到 min(最低波數,650)、每 100 一小格,有 node 逐字比對過);有指定時 Y 軸只依範圍內的數據縮放(曲線兩端內插到框線、Y 刻度小數位數跟著間距加多)、X 刻度間距自動調整,**找峰也只在範圍內找**(峰數上限與突出度門檻以這一段為準),峰表、CSV、存入圖譜都跟著;疊圖時範圍內沒有數據的光譜不佔高度。只填一格用預設補另一端,填反自動對調,數值夾在 min(資料最低,650) 到 max(資料最高,4000),範圍或與實際數據的重疊不到 20 cm⁻¹ 就退回全範圍。範圍存在圖譜的 `settings.xmin/xmax`,舊圖譜沒有就回到全範圍
- **Y 軸範圍**(同一張卡片,`ftirState.ymin` / `ymax`,`ftirBuildSVG` 的 `spec.yrange`):預設自動(空白),可填負數與 0;只填一格另一端用自動值,兩格都填但填反就對調,上限不大於下限時(上下限相同,或只填下限卻比自動上限還高)整個用自動並在 `#ftirYHint` 提示。自動時提示寫出目前的自動範圍方便照著填;疊圖的 Y 值是位移堆疊後的高度。手動時曲線與峰標籤裁在框內(`<clipPath>` id 每張圖不同,藝廊同一頁多張圖才不會套錯),峰尖在範圍外的不標、表格滑過時不畫圈(`markers[].out`),標籤離峰尖的畫面間距維持跟自動時一樣。範圍存在圖譜的 `settings.ymin/ymax`,舊圖譜沒有就是自動(還原時先確認是數字,`isFinite(null)` 是 true)。兩格都空時疊圖畫法與以前逐字相同
- **單譜照原始數值畫**(2026-11-05 修正):以前單譜畫的是 y−最小值,刻度卻從最小值起算,基線不在 0 的光譜曲線會偏離刻度(最低吸光度 0.3 的光譜整條掉到框外,一般 ATR 光譜也會差 0.01 到 0.03)。現在單譜的 `_base` 設成 `_min`,曲線落在真正的吸光度上;最小值剛好是 0 的光譜畫法逐字相同,疊圖不受影響
- **平滑處理**(資料轉換下面的卡片,`ftirState.smooth`,`ftirApplySmooth`):傅立葉平滑(`ftirFourierSmooth`,FFT 乘高斯低通 exp(-ln2·(f/fc)²),fc 以 Nyquist 為 1,兩端奇對稱鏡射補長度再補零到 2 的次方;鏡射中心用兩端各 5 點的最小平方直線在端點的值,單純平均在斜坡上會偏)與 Savitzky-Golay(`ftirSgSmooth`,頭尾用整窗擬合取值,等同 scipy `savgol_filter` 的 mode='interp',有用 scipy 逐點比對過)。套用在原始吸光度上,之後才做 KM / ATR 與找峰;兩種都開時先傅立葉再 SG。`item.y` 不動,兩種都關時 `ftirApplySmooth` 回傳原陣列,畫法與以前逐字相同。打開任一種平滑時卡片裡出現琥珀色提醒(`ftirSmoothWarn`),寫出第一條光譜在目前範圍內最高峰平滑前後的高度差,並建議比較峰高或寫論文時用小參數。設定存在圖譜的 `settings.smooth`,舊圖譜沒有就是不平滑
- **存圖譜**:存繪好的 SVG + 峰表(不是原始數據),因為原始數千點會逼近 1MB。單譜額外存原始數據與設定供「回圖譜分析編輯」;疊圖不存原始數據,要改請走下面的「原始檔送回圖譜分析」
- **圖譜詳細頁**:建立者或管理員可以「✎ 改名」(只改圖譜名稱,圖上畫的標題要回圖譜分析改)。原始檔每列有勾選框,「送到圖譜分析」(`galSendToAnalysis`)用 fetch 下載後(Storage 下載網址允許跨來源;`galFetchFile` 只接受本專案 bucket 的網址,圖譜文件是使用者寫的):FTIR 與 UV-Vis 載進暫存光譜、全部選取、套回圖譜存的設定(`ftirApplySettings` / `uvApplySettings`;FTIR 與 UV 的 `settings` 現在單譜、疊圖都存,舊圖譜只有 `ymode`,其他回預設、標題清空);能管理這張的人載入後 `ftirEditingId` / `uvEditingId` 設成這張,按鈕變「更新此圖譜」覆蓋原本那張(疊圖也行)。載回來的光譜帶 `fromSpec` 與 `srcPath`,更新時這些檔不重傳、原本的 `files` 全部保留(不刪檔),另記 `fig_paths`(圖上實際用到的檔,`galFigPaths`),詳細頁只預設勾這些;沒有 `fig_paths` 的圖譜全部能讀的都勾。自己另外加檔(`ftirHandleFiles` / `uvHandleFiles`)就回到存成新的一張;編輯中那張被刪掉時也改存新的一張。下載期間使用者關掉詳細頁或換開別張(`galOpenId`)就不切頁。GC 的原始檔用 `{gcImportFiles:[{name,text}]}` 送進 iframe(只收 `ev.source===parent`),走 `importGcFile` 還原成樣品;iframe 第一次載入時訊息先排隊(`gcWhenReady`)
- **原始檔跟圖綁在一起**:存入圖譜時,FTIR 與 UV-Vis 把上傳的原始檔、GC 把每個樣品的完整匯出 CSV,用 `uploadSpectrumFiles()` 存到 Storage 的 `lab-photos/spectra-files/{uid}/{specId}/…`(與照片、儀器附件同根目錄、同規則),清單記在文件的 `files` 欄位;詳細頁列出可下載,刪圖譜時一併刪檔。舊文件沒有 `files`,讀取端要容忍

### UV-Vis(圖譜分析頁的 UV-Vis 子標籤)
- 讀 Analytik Jena SPECORD 50 PLUS(WinASPECT)的 `.dat`:ASCII 標頭(NPOINTS、XUNITS、YUNITS…)後接 `XDATA=` / `YDATA=` 各 NPOINTS 個小端序 float32(另有內容相同的 OrgXData / OrgYData);也收兩欄「波長,數值」的 .csv / .txt。標籤後面可能先接換行才是資料,換行有幾個位元組只用 XDATA 判斷一次(4×NPOINTS 個位元組後面接著 YDATA=),YDATA 用同樣的位移;不要改回「遇到 CR / LF 就跳過」,吸光值第一個位元組剛好是 0x0A / 0x0D 時整條光譜會錯位(約每 128 個檔一個)。疊圖顏色用 `UV_COLORS`(10 色)取餘數
- **原始單位**:.dat 讀檔頭 YUNITS;兩欄的 CSV / TXT 沒有正式單位,`uvGuessUnit` 先看檔頭字樣、再看數值範圍(最大值 > 5 當百分比)猜一個,匯入時用 `uvUnitDialog` 一個檔一列請使用者確認(取消就不匯入那些文字檔)。文字檔在 `UV_LIB` 裡另存 `raw` 與 `srcUnit`,光譜清單上有單位選單可事後改,改了用 `uvRawToAbs` 重新換算
- 匯入時一律換算成吸光度保存(%T、%R 用 −log₁₀(v/100)),三種顯示模式(吸收度、%T、KM)都從吸光度算;KM 與 FTIR 共用 `ftirTransform(x,y,'km')`,找峰共用 `ftirDetect`(%T 模式先反相找谷)
- 同軸疊圖(不像 FTIR 會位移堆疊)、λmax 標籤水平放在峰上並高低錯開、可設顯示波長範圍;存入圖譜的 type 是 `uv`,peaks 用 `{sample,wn,val}`,藝廊詳細頁對 uv 顯示「λmax / 數值 / 樣品」欄
- 模組函式全部以 `uv` 開頭,狀態在 `uvState`,暫存光譜在 `UV_LIB`(只在本機記憶體)

### DSC 與 TGA(圖譜分析頁的 DSC、TGA 子標籤)
- 兩頁共用一套(函式以 `th` 開頭,模組物件 `DSC_M` / `TGA_M`,HTML id 以 `dsc` / `tga` 開頭,`thEl(M,'Lib')` 取元素);計算在 `dsc…` / `tga…`。暫存曲線只在本機記憶體
- **讀檔**(`thReadCurves` → `thParseText` / `thParseSheets` → `thCurvesFromCols`):PerkinElmer Pyris 匯出的 CSV 依欄名找 Time、Program Temperature、Sample Temperature、Unsubtracted Heat Flow / Weight,減掉 Baseline 欄(DSC 是 Baseline Heat Flow,TGA 是 Baseline Weight),x 用樣品溫度;整理過的 Excel / CSV 是「溫度欄 + 訊號欄」,每個訊號欄配左邊最近的溫度欄,一欄一條曲線(TGA 同一組有「名稱」又有「名稱%」時只留 mg 那欄,derivative 欄不收)。文字檔先當 UTF-8,有亂碼再用 Big5。分隔字元三種都試,看第一列數字附近切出幾個數字(只看前 5 行時,檔頭很長的 Tab / 分號檔會讀不到)。欄名列 = 第一列數字的上一列(文字檔與 Excel 同一套,`thColsFromRows`);再上一列有樣品名時只用在顯示(`label`,合併儲存格的名字往右帶到下一個溫度欄),比對時間、溫度、熱流、重量一律用原本的欄名(`name`),不然檔頭上多一行標題就認不出 Time。溫度欄超過 ±5000 °C 的曲線讀檔時就擋掉。列數多時不要用 `Math.max(...陣列)`(十幾萬列會爆堆疊)。實驗室真正的 TGA 8000 原始匯出檔還沒拿到過,欄名是照 Pyris 的命名猜的
- **升降溫段**(`thSegments`):有時間欄用程序溫度對時間的速率(±0.5 °C/min)切;沒有時間欄看 ±w 點的溫差,w 依取樣密度放大到前後差 1 °C 左右(密集或慢速的數據用 ±5 點會整條變恆溫)。先丟掉恆溫與太短的段**再**編「第 n 次升溫 / 降溫」(開頭一小段沒地方併,以前會佔掉第 1 次)。速率用兩端各去掉 w 點後的中段直線擬合(端點相減會把相鄰恆溫的幾點算進來,低估 1–7%,ΔH 就跟著偏高)。DSC 預設畫第 2 次升溫,TGA 預設最長的升溫段。x 是樣品溫度,每段開頭會往回走一點(降溫結束時樣品還沒追上),照原始數據畫,不要「修」。`thResample` 用整數索引走格點,溫度大到不合理就丟錯,溫度幾乎沒變(只有恆溫)時原樣回傳,格點不會是空的
- **DSC 自動判讀**(`dscAutoEvents`,保守,寧可少標):在均勻溫度格點上 SG 平滑;峰 = 扣掉寬窗移動中位數基線後的局部極值,找到的峰挖掉再估一次基線(最多三輪,免得寬峰旁邊冒出假峰),要整個峰都在可信範圍內、高過附近起伏 4 倍、兩端高低差不能比峰大(那是台階)。每段開頭跳過 max(速率×1 分鐘, 跨度 8%)、結尾跳過 max(速率×0.5 分鐘, 跨度 3%),**沒有時間欄又沒填速率時當 40 °C/min**(否則折返處的彎曲會被當成峰)。Tg 只在升溫段找:一次微分上單獨的鼓包(半高寬 3–20 °C、旁邊沒有反向的凹)、前後兩段直線基線真的差一階、轉折寬度 3–25 °C;比台階高兩倍以上的峰在旁邊就算峰,Tg 附近比台階矮的半個峰拿掉。合成曲線測試與實驗室 15 個檔都看過圖
- 峰值:兩端連直線當基線。自動峰的積分範圍不是找峰用的「殘差回到峰高 5%」那兩點(兩端還在峰上,ΔH 少一到兩成),而是再往外走到殘差掉進雜訊或峰高 0.5%;一路記著走過的最低點,殘差比它高出一個雜訊就停(**不能只和前一點比**,緩緩爬上鄰峰時每一步都只高一點點,會把鄰峰整個吃掉、鄰峰從表上消失,踩過的坑),延伸後峰頂換了位置就不延伸。延伸的範圍只用來算面積與 Onset;重疊判斷、挖峰重估基線、大峰前後的排除區都用偵測範圍(`d1`/`d2`、`da`/`db`),不然大峰旁邊的小峰會被排除。合成峰面積誤差 1–9%,兩峰相鄰的合成組合都分得開;Onset 是轉變開始那一側(升溫段低溫側、降溫段高溫側,`G.cool`)最陡處切線和基線的交點;ΔH = 面積 ÷ 速率 × 60(mJ),填了樣品重才換 J/g;Tg 的中點是曲線落在前後兩條基線正中間的溫度,ΔCp 要有速率與重量。手動量 Tg 時切線若幾乎和基線平行,起點、終點落在框外就不算(顯示 —)
- **吸熱朝上 / 朝下**只把縱軸反過來,數值正負照原本(吸熱為正);錯開疊圖時刻度數字改成比例尺。預設標示 Tg / Tm(吸熱)/ Tc(放熱),表上可改字(清空就回到預設)
- **縱軸**(左側「縱軸」卡片,使用者要求「太平時要能自動 / 手動調」):DSC 自動範圍預設只看可信段(`G.lo`–`G.hi`,略過每段開頭的上衝與結尾的彎曲,超出的裁掉;可取消),單位「自動」在起伏不到 0.2 時換成千分之一(mW → μW、W/g → mW/g,`TH_SMALL_UNIT`),也可固定;最小、最大、刻度間距可手填(單位同縱軸,空著是自動,`thYRange`);單位在「自動」時一填數值(含錯開量)就固定在當下的單位,不然資料一變數值就差 1000 倍。可信段各條自己判斷,某條在顯示範圍裡沒有可信段(段太短)就那條全部算進範圍。TGA 的 TG 軸自動貼著資料,百分比而且失重超過一半才畫滿 0–100%;TG 可換 mg(只有原始檔是 mg 的曲線),DTG 可換每分鐘(要有速率:時間欄或曲線設定填的,沒有的曲線維持每 °C);TG、DTG 各自有最小、最大、間距。表上的最大失重速率跟著 TG 與 DTG 單位(有效位數三位,小樣品的 mg/°C 很小),存進圖譜的 peaks 一律是 %/°C;每分鐘時軸名寫 dW/dt,兩種混在一起只寫 DTG,圖例在各條單位不同時標出各自的單位。刻度一律走 `thTicks`(格數有上限,極端數值直接不畫,不會無窮迴圈);溫度範圍(手填或圖譜存的)只收 −300 到 3000 °C
- **TGA**(`tgaGrid` / `tgaCandidates` / `tgaSteps`):重量換成相對起始重量(最前面 5 點平均)的百分比;DTG = −dW/dT,SG 微分,平滑寬度可調(預設 10 °C)。失重峰要過整條的雜訊門檻、最大峰的 2%(突出度)與 3%(速率),**還要高過前後 40 °C 局部粗糙度的 35 倍**:高溫段常整片抖動,只看整條雜訊會標出一串假峰;兩端兩個平滑半寬內不找。相鄰兩峰之間 DTG 最低處當階段分界,失重 = 階段起點重量 − 終點重量,殘餘量是這段最後一點。DTG 預設失重峰朝下(畫 dW/dT),可切朝上。不做 T5% / T10%(使用者決定)
- 判錯的自動標示按 ✕ 記進該曲線、該段的 `ev[seg].hide`(±3 °C 內算同一個,改靈敏度不會又冒出來),「還原」清掉;「手動量測」按下後在圖上拖一段範圍(`thBindMeasure`,量完自動關掉,不然手機上會擋住捲動),DSC 選量 Tg 或峰,TGA 在範圍內 DTG 最高處加峰;手動的存在 `ev[seg].man`,標示文字在 `ev[seg].lab`
- 圖例預設「自動」:在四角與左右中間挑曲線點與標籤最少的位置(`thLegendSvg` 的 `pts`)。clipPath id 每次隨機,因為藝廊卡片把很多張 SVG 直接內嵌在同一頁
- **存入圖譜**:type `dsc` / `tga`,peaks 是數值表(DSC `{sample,seg,tag,kind,t,onset,end,dh,dh_unit,dcp}`;TGA 每階段 `{kind:'step',t,rate,t1,t2,loss}` 加每條一列 `{kind:'res',t,val}`),藝廊詳細頁用 `galThermalRows` 畫表(文件是使用者寫的,每個值都再檢查);`settings.items` 記每條曲線的「檔名 + 欄名」與名稱、段、速率、重量、標示,送回圖譜分析時 `thRestoreItems` 依檔名與欄名對回去(`thCleanEv` 逐欄檢查)。同一個檔拆成好幾條曲線時原始檔只上傳一次。存之前先用接近真實的原始檔項目估文件大小,超過 900 KB(TGA 疊十幾條、TG 與 DTG 都畫)就不上傳、直接說原因,上傳後再量一次實際大小;儲存進行中 `M.saving` 擋住重複送出,重畫也不會把存入鈕打開(`thEnableOutputs`)。藝廊刪掉正在「更新此圖譜」的那張時,DSC / TGA 也改回存成新的一張;TGA 手動加的峰和已標的峰相距 2 °C 內就提示、不記錄
- 表格用 `.th-table`,刻意蓋掉全域的 `table{table-layout:fixed}`、`th` 大寫,以及手機版把表格拆成一格一格的規則(數值表在手機上維持表格、左右捲動);藝廊詳細頁另有 `#galDetailBody .th-table` 的規則,因為 `#galDetailBody th` 的 ID 選擇器會蓋過 class

### 比色計算(圖譜分析頁的「比色計算」子標籤)
- 對應實驗室的 Excel 檢量線表:Test = RAW − Blank(各濃度各自的 Blank);檢量線用各濃度 Test 平均值做最小平方回歸,圖上標 y = mx + b 與 R²,誤差棒是三重複 SD
- 樣品當量 = ((Test − b) / m) ÷ (樣品濃度/1000),單位 mg 標準品當量 / g 樣品;SE = SD/√n(原 Excel 的 `STDEV/(3*(1/2))` 是 `^` 打成 `*` 的手誤,已改正)
- 版面照原本的 Excel 做成試算表格(`table.as-sheet`):欄是濃度點 / 樣品,列是濃度、RAW1–3、Blank,底下接自動算的 Test、Mean、SD、當量列。白格直接打字(`input` 事件只重算計算列,不重畫輸入格,焦點不會跑掉),Enter / 上下鍵換列,點一格 Ctrl+V 可貼整塊 Excel 範圍(`assayPasteAt`,左側整欄都不是數字就當標籤欄略過;只去掉結尾的空列,中間的空列照樣佔一列,範圍內的空格會清掉,跟 Excel 貼上一個矩形一樣。以前把中間空列濾掉,只做二重複時 Blank 會往上補進 RAW3),欄可加減
- 框選:拖曳或 Shift+點選矩形範圍、點列名選整列、點欄號選整欄(`asSel`),Delete 清空、Ctrl+C 以 `copy` 事件寫成 TSV;計算列只換 `tr.calc` 所以框選在重算後仍保留,整張重畫時才清掉
- 輸出:複製結果(跟 Excel 同樣直式排列的 TSV)、CSV(每列一個樣品)、檢量線 PNG/SVG
- **匯出 Excel**(`assayXlsxParts` / `assayExportXlsx`):用 JSZip 直接組 OOXML,不經 SheetJS(社群版不能寫圖表與樣式)。排法與原本範本相同(列 2–11 檢量線、13–29 樣品),格子放活的公式(IF/COUNT 保護空格、AVERAGE、STDEV、SLOPE/INTERCEPT/RSQ 放在資料右邊兩欄外、QT 與 SE 參照斜率截距格),`fullCalcOnLoad` 讓 Excel 開檔即重算;另附原生散佈圖(`xl/charts/chart1.xml`,線性趨勢線顯示方程式與 R²)錨在檢量線右側
- 狀態在 `assayState`,存在 localStorage(`assay-calc`),只在本機

### GC-MS(圖譜分析頁的 GC 子標籤)
- **用 iframe 完全隔離**。這個工具(TIC Bench)有大量 CSS class 與主系統撞名(drop、row、sp、card、lab、ctl…)。試過 scope 隔離(`.gcms-root` 前綴 + id 加 `gc_`),但主系統的全域規則(如 `.sp{flex:1}`)會反向洩漏到 GC 元素,造成版面錯亂、按鈕點不到。**iframe 是唯一乾淨解法**
- iframe 內容是原封不動的 GC-MS 原始碼,以 base64 存在主檔的 `GC_IFRAME_B64` 常數,執行時 `atob` 解出寫入 `srcdoc`
- 橋接:父窗用 postMessage 傳主題(日夜同步)、iframe 用 ResizeObserver 回報高度自動撐高
- **左欄可收合**:左欄最上面的「‹ / ›」鈕(`#railTog`)切 `.wrap.railoff`,收起來只剩 34px 的細邊,成分表與圖拿到全部寬度;狀態記在 iframe 的 `tb.railOff`(只存這台)。成分表的 RT、KI、rKI 欄收窄(64 / 48 / 52px),RT 標題可換行(class 是 `thwrap`;**不要用 `wrap`**,那是 GC 工具主版面的 class,用了整列標題會被撐成 588px 高,踩過的坑)
- iframe 寬度 860px 以下時左欄(載入、樣品、參數)疊到上面:載入與樣品並排,參數排成多欄小格(`.rail .ctl` 用 auto-fill grid),480px 以下才變一欄。這段 media query 要放在 `.rail` / `.ctl` 的基本規則之後,放前面會被蓋掉(以前的版本就是這樣,疊上去後每一格都拉滿整列)
- **iframe 高度回報只量 `.top` + `.wrap`,不可量 `body`**。KI 候選選單這類浮層掛在 body 上會把 body 撐高,父層跟著加高 iframe,浮層又重新定位,形成無限來回跳動(踩過的坑)。另外底部固定多報 250px,因為選單是 `position:fixed`,不留空間會被 iframe 邊界切掉
- 功能:CSV 解析(Agilent/Shimadzu/Thermo)、ALS 基線、積分找峰、Kovats KI、萜類 KI 資料庫、成分表編輯、烷類 RT 組合、疊圖(樣品列多選)、局部放大插圖、峰標籤拖曳、單檔完整匯出入(自帶 TIC 與所有設定)、存入圖譜藝廊
- **局部放大插圖**(`s.insets`,最多 4 組):面板自動排在右上,按住外框可以拖(位移存在各組的 `dx` / `dy`,限制在圖框內;連接虛線面板在選取框上方接底邊、拖到下方接頂邊);面板裡的編號也能拖(存在各組的 `lp`,以峰頂 RT 為鍵,和主圖的 `labelPos` 分開)。「放大圖回原位」清掉這些位移。主圖上放大區間內的峰怎麼標由 `s.izMain` 決定:`all` 全部標、`big` 只標 Area% ≥ `s.izMainPct`(預設 1)、`none` 不標只在放大圖標;放大圖裡一律全部標,不受成分表「標」欄與「只標 ≥1%」影響(那兩個寫的是 `s.labels`,只用在主圖;以前放大圖也照 `s.labels` 篩,按「只標 ≥1%」小峰會一起從放大圖消失)。單檔匯出入帶著 `izMain` / `izMainPct`
- **疊圖的標準化與基線平滑**(`overlaySVG`,疊圖模式說明列上的兩個勾選框,存在 `params.ovNorm` / `params.ovSmooth`,預設都開):標準化時每個樣品以自己最高峰的峰頂(原始訊號 `hy`,bleed 標記之後的不算,`ovRef`)為 100%,Y 軸改成 Relative abundance (%)、固定到 110%,溶劑峰這類更高的部分被圖框裁掉(`clipPath#ovclip`);沒有偵測到峰的樣品用積分範圍內的最大值。和最濃的樣品比放大 1.5 倍以上的樣品做基線平滑(`ovSmoothBase`):峰的範圍(`il`–`ir`)照原始數據畫,峰外用移動平均(視窗依放大倍數 7–41 點,平均前先把峰換成兩端連線),峰邊緣前後 4 點漸變。積分參數是全域共用的,濃淡差很多時淡的樣品可能抓不到峰。左欄參數改動時 `params` 用 `Object.assign` 重建,左欄以外的設定才不會被洗掉
- 修改 GC-MS 的流程:解出 base64 → 改 → 語法檢查 iframe 內 JS → 重新 base64 → 回填 `GC_IFRAME_B64`
- **匯出 Word(期刊格式)**:iframe 的「匯出 Word」只送 `{gcExportDocx, rows, svg, title}` 給主系統,主系統用 JSZip(cdnjs)直接組 OOXML(`gcExportDocx` / `gdxBuildParts`):A4、字 12pt、中文標楷體英數 Times New Roman、三線表 0.75pt、E-/Z- 斜體、Area% 前二高差距 <5 兩列紅粗否則只標最高、≥10 未標紅整列紫、右下「精油量/鮮重/萃取率」註記。重量可從樣品清單帶入
- 圖上標題框字體為 Times New Roman + 標楷體(依字元自動落字),`s.showTitle` 可整個關掉(含 PNG 與存入圖譜)
- **匯出正式報告**(iframe 的「正式報告」鈕,送 `{gcExportReport, rows, svg, title, name, date}`,主系統 `gcExportReport` / `grxBuildParts`):依實驗室既有的成分分析報告版面,A4 四邊 2 cm;第一頁「精油基本資料」與「氣相層析圖譜條件」兩張格線表(0.5pt),層析圖(本工具的 SVG 轉 PNG,寬 16.3 cm)放在條件表最後一列;分頁後是「Peak # / Compound / Retention time / KI / rKI / Relative area / Identification」三線表(不標色)。欄寬是依實際字串長度重新分配過的(日期格 4.5 cm、儀器與管柱值 10pt、三線表左右內距 60 twips),改欄寬前先確認這些字串仍各佔一行。對話框可從樣品清單帶入植物名稱/學名/來源/蒸餾方法/蒸餾日期/蒸餾者/採集日期/收率;層析條件記在 localStorage(`gc-report-cond`),預設值是實驗室的 Agilent 6850/5973 + HP-5MS 條件;整張報告表(精油基本資料、層析條件、分析者與日期)依「GC 樣品名稱|資料日期」邊打邊存在 localStorage(`gc-report-info`,最多留 300 個樣品;鍵不用圖上標題,改標題也找得回來),下次對同一個樣品匯出整份帶回;新的樣品才用全域的最後一次層析條件。「從樣品清單帶入」只記不還原,選單每次從頭選才會真的帶入。「植物名稱」和「學名」是可以打字的下拉選單(`grxCombo`),每一項是一組「學名+植物名稱」,挑一個兩格一起帶入;內容由 `grxNamePairs` 現算,不另外存:先列這台電腦報告填過的(取自 `gc-report-info`,最近用的在前),再列試材與樣品清單裡的。OOXML 封裝骨架與期刊格式共用 `gdxPackage(body)`
- **手動積分表**(峰表上方可收合的面板,`parseTabulate` / `manualPeaks` / `tabulateText`):格式就是 MSD ChemStation「Tabulate → Copy」的內容(Peak #、Ret Time、Type、Width、Area、Start Time、End Time,第八欄 Height 選填;ChemStation 複製出來的第八欄是空的,「填入自動積分結果」會填峰頂扣基線的峰高;Tab 或空白分隔,標題列略過)。套用後該樣品 `s.manualOn=true`,`activePeaks()` 改回傳表內的峰,自動積分與 rtMin / minPct 篩選都不再作用(刪峰 `s.dropped` 仍有效);Area(%)、KI、圖上編號、Word / CSV 匯出、存入圖譜全部跟著走。Area 留空或填 `-` 的列,用 Start–End 兩端連成的直線基線重新積分;相鄰兩列 End / Start 相接(≤1.5 個取樣點)視為連峰,共用一條基線、交界處垂直切開。面積單位比照 ChemStation(abundance × 0.1 秒,即 abundance·min × 600,`CS_AREA`),用實際檔案對過大峰比值 594–601
- 成分名、標記、標籤位置都以峰頂 RT `toFixed(3)` 為鍵;ChemStation 的峰頂 RT 與本工具會差 0.001–0.003 min,所以切換手動 / 自動時用 `carryEdits()` 把 ±0.03 min 內最近那支的標註抄到新鍵,不要改成直接搬移(兩邊都要留)
- **圖上標籤與插圖編號錨在原始訊號的峰頂 `hy`,不是扣基線後的 `h`**(自動與手動模式都是,`integrate` / `manualPeaks` 都會記 `hy`)。手動表的 Start 若落在峰的側翼(例如 Start 只比峰頂早 0.018 min 的大峰),Start–End 直線基線從側翼高處起算,`h` 只剩峰頂的兩成,以前標籤就埋進峰裡(踩過的坑);`h` 仍保留 ChemStation 定義的峰高,供手動表的 Height 欄使用
- 「圖上顯示積分基線」(`s.showInt`)會畫出每支峰的基線與兩端切線(自動模式畫 ALS 基線),勾著的時候 PNG 與存入圖譜也會帶著線
- **自動積分有兩版**,由樣品上的 `s.algo` 決定(`integrate()` 是分派器,外加以樣品為鍵的 WeakMap 快取,回傳峰物件的複本):
  - `integrateV2`(2026-10,`s.algo===2`):多尺度偵測。雜訊模型是「變異數 = a + g × 訊號強度」(SG(7,2) 殘差依強度分箱、加權最小平方擬合,完全不變的平頂段排除在外,下限用相對值以維持尺度不變);單點尖刺先修掉;在多個高斯尺度上找峰,要跨尺度都成立且超過依雜訊算出的門檻(使用者的「峰突出度」是額外的最低值);基線用 ChemStation 的畫法,峰群起訖點之間拉直線、重疊峰垂直切開,大峰拖尾上的小峰用切線削出;每支峰都帶 `bl`。對實驗室自己的四個檔與蘭嶼酸橘手動積分比過(Area% 平均誤差約 0.05 個百分點),也測過飽和平頂峰、輕度平滑或內插過的匯出檔、空白樣品、基線階梯、數值縮放
  - `integrateV1`(原本的):ALS 基線 λ 1e5 + 7 點平均找局部極大,突出度只跟相鄰谷比。限制:基線會爬進寬峰底下、峰頂有雜訊的寬峰會整支漏掉或被切碎、小峰常被漏
  - **新載入的樣品一律 `algo:2`**(`parseCSV`);升級前存在瀏覽器裡的樣品沒有這個欄位,維持舊版,因為成分名稱、標記、刪峰都以峰頂 RT 為鍵,換演算法峰會重新編號。烷類 RT 那一列的「積分」選單可逐個樣品切換,切換時用 `carryEdits()` 把成分名稱、標記、標籤位置抄到 ±0.03 min 內最近的峰,刪過的峰也一併對應。單檔匯出入帶著 `algo`,舊匯出檔沒有就是舊版
  - 新版的演算法與評分工具是在本機另外開發的(多個候選版本對同一套評分與壓力測試比較後選出),原始碼直接貼在 GC iframe 裡,要改時沿用 `gc-extract` / `gc-inject` 流程
- Agilent 的 `CHROMTAB.CSV` 檔名全都一樣,樣品名在檔頭的欄名列 / 值列(`"Path","File","Date Acquired","Sample","Misc"`),`parseCSV` 會從那裡取名
- **直接讀 DATA.MS**(MSD ChemStation 的質譜原始檔,`parseMS` / `msSample`):可選檔或把整個 `.D` 資料夾拖進來(`walkDir` 只找裡面的 DATA.MS)。TIC 取每筆掃描最後 4 個位元組(儀器記下的 TIC,和 CHROMTAB.CSV 逐點相同);RT 從整數毫秒四捨五入到小數第 3 位,不要改用 `toFixed`(遇到 x.xxx5 會捨錯邊)。ChemStation 自己在剛好 .5 的點偶爾捨去、規則對不出來,一個檔約十幾點差 0.001 分鐘,同一個檔走 CSV 或 DATA.MS 的 Area% 差不到 0.001 個百分點。原始檔放 IndexedDB(`tb-ms`,以樣品 id 為鍵,`MSDB`),樣品上只記 `s.ms={scans}`;localStorage 放不下質譜。刪樣品時一併刪 IndexedDB
- **峰的質譜**(`peakSpectrum`):峰頂前後各一次掃描平均,扣背景(峰兩側、峰外 0.25 分鐘內 TIC 最低的各 3 次掃描,避免相鄰峰的谷底把自己的離子扣掉),整數質量(有些檔是每 0.1 質量一點),最大峰 999。成分表每列的「譜」展開質譜圖與 NIST 候選
- **實測與圖庫質譜對照**(展開「譜」或點 Peak # 那一格;`cmpSVG`、`libSpecFetch`、`fillMsRow` 裡的 `draw`):上半畫這次分析實測的質譜,下半倒過來畫鑑定結果在圖庫裡的標準質譜,共用 m/z 軸。預設對照目前採用的候選(同 CAS),沒有採用就第一候選;點候選表的任一列換對象(`msCmp`),一次把這支峰所有候選的圖庫質譜要回來,切換不用再等。版面看這一列實際的寬度(`.mswrap` 是容器查詢的容器,左欄有沒有收合都算得準):夠寬時圖在左、候選表在右,1040px 以下改成上下(圖在上,候選表用整列寬度);質譜圖刻意不做大,畫布也跟著改小,字才看得清楚。管理員的「CAS 加到 …」按鈕限制寬度並可換行(以前不能換行,會把候選表撐寬,最右邊的「採用」被切掉,踩過的坑);手機上展開列固定在看得到的範圍,候選表在 `.hitwrap` 裡左右捲動。沒有 NIST 候選但這支峰有 CAS(`edits.cas`)也能對照。候選記住 MF 最高那筆在圖庫裡的位置 `rec:[圖庫, 編號]`(`parseNist` 留 `id`,`nistGroups` 存 `rec`;只是位置),舊的搜尋結果沒有 `rec` 就用 CAS 找(先 mainlib,再候選所在的圖庫;replib 沒有 CAS 索引),連 CAS 都沒有的候選要重搜才能對照。讀不到時只畫實測並在圖下寫原因(連不到連線程式 `offline`、連線程式是舊版 `old`(/spectrum 回 404)、圖庫裡沒有、其他錯誤),失敗不快取,下次展開再試。**圖庫質譜是有授權的資料,只放在這一頁的記憶體(`libSpecCache`)給畫面用:不能存進樣品(`s.nist` 會上雲端)、localStorage、IndexedDB、任何匯出檔或存入圖譜的內容,「複製 MSP」也只複製實測的。之後加功能不能破壞這一點**
- **NIST 比對**:頁面把每支峰的質譜寫成 MSP,POST 到本機的 `tools/nist-bridge.ps1`(`http://localhost:28790/search`),由它交給 NIST MS Search 的自動搜尋介面(AUTOIMP.MSD → FILESPEC.FIL → MSP,`nistms$.exe /INSTRUMENT /PAR=2`,等 SRCREADY.TXT,讀 SRCRESLT.TXT)。NIST 讀完 FILESPEC.FIL 會把它刪掉,所以每次都重寫;AUTOIMP.MSD 用完還原,不影響同台電腦的 ChemStation / AMDIS。暫存檔放 `C:\SFPLAB-NIST`(NIST 是 32 位元舊程式,路徑不能有空白)。搜尋用的圖庫與輸出名次(建議 20)在 NIST 自己的設定裡
- **圖庫質譜怎麼讀**(連線程式的 `POST /spectrum`,`tools/nist-spectrum.ps1`):body 是 `{items:[{lib,id,cas}]}`(一次最多 40 筆),回 `{ok,spectra:[{lib,id,cas,name,formula,mw,peaks:"27:73 29:49 …"}|null]}`。用的是 NIST 自己的搜尋元件 `nistms32.dll`(就在 MSSEARCH 資料夾裡,MS Search 與 AMDIS 也用它;介面是 NIST 公開的 MS Search DLL API,`NISTMS.H`)。**其他路都走不通**:自動搜尋的結果檔 SRCRESLT.TXT 只有命中清單、沒有質譜;lib2nist 開不了 mainlib / replib。這個 DLL 是 32 位元,所以連線程式另外用 32 位元的 PowerShell(`SysWOW64`)跑 `nist-spectrum.ps1`,一次約 1 秒;獨立的短命程序,DLL 出問題不會拖垮連線程式,圖庫檔也只開幾毫秒(NIST 程式開著時一起用沒問題,有實測)。踩過的坑:① MS Search 附的這顆 DLL 用的是 6 位元組的紀錄位置(`{long loc; char ftype; char lib}` 加 2 位元組補齊),`NISTMS_IO` 裡兩個位置各佔 8 位元組,`error_code` 在位移 88 而不是 80,照 4 位元組的版本排欄位會每個呼叫都回 0 筆卻不報錯;② 依編號找(`NISTMS_ID_SRCH`)的結果放在 `output_spec_loc`,依 CAS 找(`NISTMS_CASNO_SRCH`)的結果放在 hit list;③ PowerShell 變數名稱不分大小寫,常數叫 `$ID` 會被函式參數 `$id` 蓋掉,把編號當成搜尋種類送進 DLL(所以常數都叫 `$T_…`);④ 圖庫裡的名稱用 DOS 字碼頁存希臘字母(0xE0 是 α),要用 437 解碼。小程式讀到的紀錄會核對編號或 CAS,對不上就當沒有(別版 NIST 的 DLL 欄位排法若不同,不會回錯的質譜)。圖庫名稱只收 `[A-Za-z0-9_-]`,而且要是 NIST 資料夾底下實際存在的資料夾。`/ping` 的 `spectrum:true` 表示有這個功能,`version` 是 3
- **「啟動 NIST 連線程式」鈕**:搜尋時連不到連線程式(fetch 丟 TypeError 或逾時)才出現(`nistOffline`)。按下去 iframe 送 `{gcLaunchNist:1}`,主系統確認來源是 `gcFrame` 之後在頂層頁面點一個 `sfplab-nist://start` 連結(iframe 自己開會被擋,或整個工具被換成錯誤頁;使用者在 iframe 裡按的那一下,瀏覽器也算到上層頁面,所以不會被當成沒經同意);iframe 之後每秒 ping 一次,60 秒內連上就把上次那次搜尋(`nistLast`)重做。`sfplab-nist:` 要先在那台電腦雙擊 `tools/nist-bridge-install.cmd` 登記(只寫目前使用者的 HKCU,不需要系統管理員;移除用 `nist-bridge-uninstall.cmd`;資料夾搬家要重跑)。登記的指令是用 PowerShell 跑 `nist-bridge-launch.ps1`,它沒有 param 區塊,Windows 若把連結接在指令後面,會落進 `$args` 一律不理,只以最小化視窗開 `nist-bridge.cmd`;不要改成直接登記 `cmd /c ...`,接上去的內容會被 cmd 解析,連線程式也會把它當成 `-Port` 而啟動失敗。連線程式已經在執行時第二個會直接結束(exit 0,視窗不停留),所以多按幾次沒關係
- NIST 結果檔是純 ASCII,**希臘字母不可靠**:α 和 β 都寫成 `a`(a-Pinene 可能是 β-Pinene),γ 寫成 `c`,立體標記 1α,4aβ 變成 `1a,4aa`,所以名稱不能靠字串換。名稱順序(`candInfo`):① CAS 對到 KI 資料庫(`dbByCas`;雲端還沒補 CAS 的內建項目用 `DB_DEFAULT_CAS` 對,`dbCas`)用實驗室的名稱與 KI;CAS 對不到時名稱和資料庫完全相同(不分大小寫,`dbByName`)也算,Wiley 的命中常沒有 CAS(例如 p-cymene),兩邊都有 CAS 卻不同就不算;② 實驗室名稱對照(`aliasByCas`,見下);③ 連線程式依 CAS 查的 NIST 名稱(`c.nname`);④ 結果檔名稱,只換 `.alpha.`、`para-` 這種確定的(`fixName`),另外有些圖庫把 γ 寫成 r(r-Eudesmol,使用者確認),前面不是英數字、後面接字母的 `r-` 換成 γ(`r-1` 這種相對立體標記不換)。同一批資料裡 `e-Cadinene` 的 CAS 是 δ-Cadinene、`a-elemene` 的 CAS 是 β-Elemene,所以 `a-`、`e-` 都不能直接換。成分表上方有「名稱對照規則」可展開
- **實驗室名稱對照**(`gc-name-alias-data`):在成分表自己打字改掉某支峰的名稱,而這支峰有同一個 CAS(`edits.cas`)的 NIST 候選、那個 CAS 不在 KI 資料庫、也沒有別人設定過時,格子下方問要不要記住(`offerAlias`;從選單挑的用 `pickingName` 擋掉;等這一輪事件跑完、格子還在畫面上才問,表格因雲端更新重畫造成的失焦不問)。記住後全實驗室遇到這個 CAS 都用這個名稱;自動填入(`edits.auto`)的列收到新的對照就跟著換名稱與自動帶入的 rKI(`applyAliases`,換過的標 `edits.byAlias`,對照被刪掉時改回;**只改記憶體不存檔**:同一台電腦的舊分頁手上樣品可能過時,自己存回去會蓋掉另一頁的成果,所以每次收到共用資料都重套一次,等使用者下一次有動作時一起存),自己填過、改過、從選單挑過或送出提案的列不動。KI 資料庫有這個 CAS 時名稱以資料庫為準;對照的名稱剛好是資料庫裡沒有 CAS 的某筆時,KI 照名稱帶入,但仍算對照換的。雲端讀進來的對照一律過濾(`cleanAliases` / `gcAliasClean`:CAS 驗檢查碼、名稱 1 到 120 字、沒有控制字元、開頭不是 = + @ -(否則匯出 CSV 會被 Excel 當公式)、同一個 CAS 留第一筆)。「名稱對照規則」面板(有 DATA.MS 或 NIST 結果的樣品都有)列出全部對照,設定者或管理員可刪
- **CAS 對照表**:連線程式啟動時用 lib2nist 把 NIST 的 RI 資料庫(`nist_ri`)匯出成文字,依 CAS 建「CAS → 顯示名稱」,存在 `C:\SFPLAB-NIST\nist_names.tsv`,約 3.9 萬筆(另外 10 萬筆沒有 CAS)。資料來自有授權的圖庫,只留在那台電腦,搜尋時只回傳結果裡出現的 CAS。lib2nist **只能開使用者圖庫格式(像 nist_ri)**,NIST 主圖庫 mainlib / replib 開不了(Could not open input file),同義名沒辦法從主圖庫拿。lib2nist **不能用隱藏視窗啟動**,會一直閒置不輸出(踩過的坑);整理用一次 regex 掃全檔,逐行的 PowerShell 迴圈要三分多鐘。lib2nist 先匯出到 `nist_ri.part.msp`,log 裡這一次有「Converted N spectra」才改名成 `nist_ri.msp`(它失敗時結束碼也是 0);表先寫成 `.tmp` 再換上;新表筆數不到原本的九成就不換;匯出失敗(例如有人關掉 lib2nist 視窗)時保留原本的表,下次啟動再試。重建期間用 `nist_names.lock` 擋第二個連線程式(再按一次「啟動」開出來的那個會直接結束)
- **顯示名稱怎麼選**(`Select-Name`,`Get-NameScore`):`.alpha.` 換回 α,`(.+/-.)` 換成 (±),去掉 `(9CI)` 這類 CAS 版次標註(`Format-NistName`)。主名稱是 CAS 索引名(有「, 」)時先換成第一個不是索引名的同義名(和舊版相同);結果仍像系統名(分數 15 以上;沒有方括號、立體標記、ξ、母體字根的單純取代基名稱要 20 以上,6,10-Dimethyl-5,9-undecadien-2-one、5,6,7,8,4'-Pentamethoxyflavone 這類大家照寫的名稱才不會被 NIST 排在前面的冷門名稱 Dihydropseudoionone、Ponkanetin 換掉。計分:每個位置編號 3 分、bicyclo 或立體的方括號 30、ξ 20、(1R… 立體標記 15、Cadina-1(10),4-diene 這種母體字根 9、帶位置的取代基字首 4)才再往下找,依 NIST 同義名的順序取第一個:分數 9 以下且至少低 10 分、不比原名長、5 個字以上、不是只拿掉位置編號、不是代號、商品名或註記(`Test-UsableSynonym`:大寫縮寫、結尾的型號、空白後的括號說明、unspecified / related / artifact / alkaloid 這類字、單獨的類別字如 Carboximide、看起來不像化學的小寫字、沒有母音的字、舊式 a-/b- 希臘字母、methylethyl、舊式 Δ 雙鍵寫法)、不加原名沒有的 E/Z 或 cis/trans、不丟掉帶倍數取代基的位置編號(2,3,5-Trimethyl-6-butylpyrazine 不換成 Butyltrimethylpyrazine)、而且符合這筆記錄的分子式(`Test-FormulaFit`:名稱提到的元素分子式要有,分子式的 Br、Cl、F、I、S、P、Si 名稱要提到(英式 sulph 也算),醇、酮、醛、醚不能和原名互換:3-Ethoxy-3,7-dimethyl-1,6-octadiene 不是 Ethyl linalool)。符合的有好幾個時,和原名同類的優先(Brassicasterol 先於 Brassicasterin),結尾是單一大寫字母、羅馬數字或 Base 的排最後(Grotan B、Chroman I;Cembrene A 沒有別的可選時照用)。取到的帶 (+)/(−) 而 NIST 也列了不帶的,用不帶的。NIST 在位置編號前的 `.delta.` 是雙鍵的 Δ,換成 Δ 而不是 δ。這些規則是拿整張表新舊逐筆比對、再經審查調出來的:取最低分會把 2,4-Lutidine 換成 α,γ-Dimethylpyridine;有些 NIST 記錄的同義名清單屬於別的化合物(14504-09-7 是 C6Cl6O2,卻列 8-Bromoguanine);NIST 同義名裡也有 Kodaflex txib、Rcra waste number U208 這種東西。1,8-Cineole、Terpinen-4-ol、2-Methyl-1-butene、1,2,3-Trimethoxybenzene 這類常用名不動。檔案第一行是 `#sfplab-names v2`,沒有這行的舊表會重建一次(舊版連線程式讀到這行會跳過,不受影響)
- **RI 只有 mainlib / replib 的命中才有**,Wiley 沒有;同一化合物 Wiley 的重複譜很多,前 20 名常全是 Wiley,就拿不到 RI。同一 CAS 在別的命中有 RI 就借用;連線程式另把每次看到的 CAS → RI 記在 `C:\SFPLAB-NIST\ri_cache.tsv` 並隨結果回傳,瀏覽器也有快取 `tb.nistRi`。試過輸出改 50 名,120 支峰只多 1 支有 RI 還慢很多,不值得;NIST 26 試用版附的 MSPepSearch 開不了 NIST 的 mainlib / replib(錯誤 -10),只能開 Wiley 這類使用者圖庫,不能拿來補 RI。NIST 沒有 RI 的,管理員可以在候選表「新增到資料庫」自己填文獻值
- 連線程式的 PowerShell:變數名稱不分大小寫,函式裡的 `$names` 會蓋掉全域的 `$Names`(踩過的坑)。同一 CAS 的多筆命中合併(`nistGroups`),合併後前 8 名一定留,之後 MF 高於 800(`NIST_KEEP_MF`,使用者要求)的也全部留;能列幾筆受 NIST 設定的輸出名次限制,改之前搜的結果要重搜才會多出來。搜尋後自動填入第一候選,**使用者自己填過或改過的列不動**(`edits.auto`);**第一候選 MF(Match Factor,符合係數,滿分 999)低於 `MF_AUTO`(700)不自動填**,之前自動填的也清掉,MF 欄改顯示第一候選的 MF 並標琥珀色(`mfCell`)。峰太小或不純時第一名常是錯的(例:CF-Gen Yuan 20.316 分,峰頂 TIC 約 3,200,第一名是含氯萘醌);rKI 只有自動帶入的(`edits.rkiAuto`)才會跟著換成分;從選單或「譜」的「採用」選 NIST 候選(`useCand`)時,候選有 rKI 就換成它的,沒有的話自己打的 rKI 保留、自動帶的清掉(以前會先依名稱查到資料庫的 rKI,又被候選的空值蓋掉,踩過的坑)。rKI 和實測 KI 差超過容差標琥珀色。結果存在樣品的 `s.nist`,單檔匯出入帶著
- **Identification 自動判斷**(`identText`,2026-11 使用者指定):成分名稱是 Unknown、未知、「?」這類(`isUnknownName`,可帶編號)或還沒填名稱就不標;有 rKI 標 `MS,KI`;沒有 rKI 標 `MS`。原本每列的 MS / KI 勾選框拿掉了,舊資料裡的 `e.ms` / `e.ki` 不再使用。改名稱或 rKI 時這一列的 Identification 跟著換。化合物選單最上面固定有「Unknown」,沒有 KI、也沒有 NIST 結果的峰一樣叫得出選單
- 成分表多 MF 欄(有質譜或 NIST 結果的樣品才顯示)。CAS 只在比對時用,存在 `edits.cas`,表上不顯示(使用者要求拿掉,不要加回來);CSV 匯出仍有 CAS、rKI_source、MF 欄。**複製表格**也帶 rKI 引用(`buildTable` / `rkiNotes`):rKI 上標字母、註腳與參考文獻放在表格最後一列(跨全部欄、無框線,貼到 PPT 才會跟著表格走),純文字版用 Unicode 上標字母。引用文字在 iframe(`srcText` / `refSegs`)與主系統(`gcSrcText` / `gcRefSegs`)各有一份,改措辭兩邊都要改
- **成分名稱的斜體**(`nameSegs`,依 IUPAC 與精油文獻慣例):cis/trans、E/Z、R/S、endo/exo、syn/anti、erythro/threo、meso、rac/rel、ent、epi、allo、o-/m-/p-、n-/sec-/tert-/t-、d-/l-/dl-、N-/O-/P-、指示氫 1H-、稠環位置 [e] 斜體;希臘字母、數字、括號、(+)/(−)、D-/L- 正體。單一字母要前面不是字母、後面接 `- , )` 才算(Vitamin E、Germacrene D 不會被誤判)。成分格平常用 `nameHTML` 顯示,點進去編輯時換回純文字(`plainForEdit`),存的值一律是純文字;圖上標籤用 `nameSVG`(tspan)。iframe 隨 Word 成分表送 `cmpSeg`,主系統 `gdxCompoundRuns` 照分段輸出;舊版快取的 iframe 沒有 `cmpSeg` 就退回只把開頭的 E-/Z- 斜體。參考文獻的書名、資料庫名稱也是斜體(`GC_REFS` 分段)
- **rKI 的出處與報告引用**:KI 資料庫每筆可帶「來源」(第四個元素,例如 `Adams 2007 (KI)`、`NIST 20`、`標準品實測` 或自填的文獻)。每支峰的 rKI 記住出處(`edits.rkiSrc`;自己打的 rKI 沒有出處,報告列「未註明出處」),iframe 隨成分表送 `src`。主系統匯出 Word(期刊格式)與正式報告時,表下自動加註(`gcRkiNoteXml`):KI 是 Kovats 對數式、rKI 各來源;用到兩種以上來源時 rKI 右上角標 a、b…(`gdxRun` 的 `sup`,rPr 裡 `vertAlign` 要排在 `sz` 之後,順序錯 Word 會說檔案損毀),接著列參考文獻(`GC_REFS`,NIST 依版本自動產生,不認得的標籤原樣列出)。舊版快取的 iframe 送來的列沒有 `src`,就只註 KI 的算法
- **指數的種類**:Adams (2007) 每個化合物列兩個值,AI 是升溫程式的線性式(van den Dool & Kratz),KI 是 Kovats 對數式;本工具 `calcKI` 用對數式(2026-10 使用者決定維持),所以參考值應對 Adams 的 KI 欄。NIST 的 RI 接近 AI。內建 80 筆經 CAS 比對:27 筆是 KI、34 筆是 AI、13 筆兩欄相同、6 筆對不到;標籤記在 `DB_DEFAULT_SRC`(只記標籤,不放書上的數值),雲端沒填來源且 KI 仍是內建值時用它(`dbSrc`)。「補上內建 CAS 與來源」把 CAS 與標籤寫進雲端
- **Adams 這本書不能整本匯入**:電子版(ed. 4.1)版權頁明載未經出版社書面同意不得重製或存入資訊檢索系統;而且 repo 是公開的,書上的數值不要寫進程式碼。需要時由管理員查書,逐筆填進雲端 KI 資料庫並標來源

#### GC-MS 的資料層(分兩種,不要搞混)

**共用資料**走 Firestore 的 `lab-data/` blob,由主系統代讀寫:

| blob key | 內容 | 誰能改 |
|---|---|---|
| `gc-ki-database-data` | KI 資料庫,每筆 `[名稱, KI]`、`[名稱, KI, CAS]` 或 `[名稱, KI, CAS, 來源]`(CAS 可多個,分號隔開,存之前驗檢查碼;來源是 KI 的出處) | 只有管理員 |
| `gc-ki-pending-data` | 待審提案佇列 | 誰都能提案;只有管理員能核准/退回/移除 |
| `gc-alkane-sets-data` | 烷類 RT 組合 | 誰都能新增;改與刪限建立者本人或管理員 |
| `gc-name-alias-data` | 名稱對照,每筆 `{cas, name, created_by_uid, created_by, at}`(一個 CAS 一筆,CAS 驗檢查碼,名稱最多 120 字,最多 3000 筆) | 誰都能新增;改與刪限設定者本人或管理員 |

**本機資料**留在 iframe 的 localStorage(`tb.samples`、`tb.params`、`tb.cur`、`tb.overlaid`、`tb.kitol`)。
樣品綁哪一組烷類(`alkSetId`)也是本機設定,不影響別人。

**雲端樣品(選用)**:預設照舊只存本機;按左欄「存到雲端」(勾選的樣品,沒勾就是目前這個)才另存一份到雲端,這台的那份仍是工作副本。
- 資料放法:`gc-samples` 是清單用的小文件(名稱、日期、峰數、`rev`、`body_sig` / `nist_sig`、`tic_len` / `nist_len`、`ms_path`),`gc-sample-data` 是同一個文件 id 的內容,`body`(標註與設定,欄位和完整匯出檔的設定區塊相同,另記 `alkSetId`)、`params`、`nist`、`tic` 都存 JSON 字串;DATA.MS 以 gzip 壓縮存 Storage 的 `lab-photos/gc-samples/{uid}/{id}/DATA.MS.gz`。只有建立者本人與管理員看得到、改得了(規則檔有對應段落,一般成員列清單一定帶 `where created_by_uid ==`)
- 同步:樣品上記 `s.cloud={id, rev, st, sig, nsig, at, owner, owner_uid}`。iframe 的 `save()` 會排 `cloudFlush`(2.5 秒),比對 `cloudBody` 與 NIST 結果的雜湊(`h32`,主系統的 `gcH32` 是同一個算法,兩邊要一起改),有變才送 `{gcCloud:{op:'save'}}`;NIST 沒變不送。積分參數是全域設定,不算進雜湊。共用烷類組合還沒推來(`sharedReady`)前不存,免得把對不到的組合寫上去。自動存檔回來只換左欄標籤與標題下的狀態列(`cloudRefreshUi`),不整個重畫,使用者可能正在成分表裡打字
- 版本:主系統用交易比對 `rev`,雲端比較新就回 `conflict`(附雲端的雜湊);內容其實一樣(上次存上去但回覆沒收到)就直接對齊,不算衝突。衝突時狀態列給「載入雲端版本 / 用這台的覆蓋」。登入後與頁面回到前景時問一次版本(`op:'revs'`),別台改過、這台沒改的自動換成雲端的,樣品 id 不變。建立、存檔、刪除都用交易:離線時交易會直接失敗(標 err,30 秒後重試),batch 會一直等連線
- 左欄 × 只移除這台的那份;刪雲端那份走狀態列或「雲端樣品」面板。從面板一次打開好幾個時積分參數不變,只打開一個時套用那個樣品存的參數(和匯入一樣)
- 全部資料備份含這兩個集合(`FULL_BACKUP_LIVE_COLLECTIONS`);規則還沒放行時匯出略過、匯入不動它們。Storage 裡的質譜檔不在備份裡

**批量**:「匯入」可以一次選好幾個完整匯出檔(`importMany`),一次好幾個時不套用檔裡的積分參數,只有一個檔時照舊套用;圖譜藝廊送回來的原始檔也走這裡。「匯出勾選」把勾選的樣品各一個完整匯出檔交給主系統(`{gcExportZip:{files}}`,`gcExportZip`)用 JSZip 打包成一個 zip。左欄的勾選框本來是疊圖用的,現在也是「存到雲端」「匯出勾選」的對象

**比對參考**(烷類 RT 那一列的「比對參考」鈕,`pnRef`):勾選圖譜藝廊的 GC 圖譜或左欄其他樣品當參考,成分表在 Compound 右邊多一欄「參考」,列出參考裡 KI 相差 ±10(`REF_TOL`,使用者指定)以內、已經有名稱的成分,同名併成一筆,依 |ΔKI| 排序、最多顯示 3 個;點名稱就採用(`refUse`:和自己打名稱一樣先查 KI 資料庫帶 rKI,資料庫沒有才用參考的 rKI 與出處,自己打的 rKI 不動)。勾選記在 `s.refs`(`g:圖譜 id` / `s:樣品 id`),只存這台,不進 `cloudBody`。圖譜藝廊的內容由主系統 `gcPushGalRefs` 推來(開 iframe 時與 spectra 即時同步時),只送 type 為 gc、有名稱與 KI 的峰;存入圖譜的峰表另記 `rkisrc`(舊圖譜沒有,採用時出處留空)。左欄樣品當參考時用它目前的標註與自己綁的烷類組合算 KI,沒有 KI 的不能勾。名稱是 Unknown、未知、「?」這類(可帶編號)的不當參考(`refNameOk`)。成分表包在 `.tblwrap`(橫向捲動)裡:多了參考欄後表格可能比右邊的空間寬,不包的話整頁會超出 iframe 右邊被切掉

橋接協定:iframe 碰不到 Firestore,所以**只送出意圖**(`{gcRequest:{op,payload}}`),
主系統驗權限後用 Firestore `runTransaction` 讀取伺服器當下的三份共用資料再修改,交易重試時不顯示成功提示;核准提案與加入 KI 資料庫放在同一交易完成;
寫完由 `watchBlob` 推回 `{gcShared:{...}}`。身分與 role 由主系統用 `{gcIdentity:...}` 推進去。

- **樣品校正快照**:完整 CSV 匯入與面板「套用」時,校正內容存入該樣品的 `alkSnapshot`,使用獨立的本機 id;重新整理與雲端清單更新都保留原計算。下拉清單以「樣品快照」標示,仍可另選共用組合。失去綁定且沒有快照時顯示提示、KI 留空,不可默默取第一組。舊資料沒有快照時沿用原共用綁定。
- **烷類草稿**:編輯值放在 `alkDrafts`,原始基準放在 `alkDraftBases`;同步時保留未存輸入,`gcAlkSaved` 更新成功儲存的基準。儲存時在交易內比較 `baseSet`,同一組已被別人修改或刪除就保留草稿並提示複製為新版本。匯入快照可選用或複製,不直接修改共用清單。
- **計算與輸入**:`calcKI` 維持對數式,以兩端碳數差插值;校正碳數與 RT 必須正值、遞增且不重複。手動積分的起訖與峰頂需在原始資料範圍內,總面積為零時百分比為 0。NIST 自動重搜保留手動 rKI 與來源,低 MF 清除自動名稱時同樣保留。
- **本機儲存與待機**:儲存失敗會在 GC 頂部保留警示,提醒匯出 CSV 備份;全部本機狀態成功儲存後才清除。iframe 將真實操作節流送出 `gcActivity`,主系統核對來源後重設既有待機計時。

- **不要在 iframe 裡自己判斷權限就寫入**。iframe 端的隱藏按鈕只是 UI,真正的把關在主系統的 `gcDeny()` 與 `gcOwns()`
- 兩邊收訊息都要核對來源:主系統只處理 `ev.source` 是 `gcFrame` 的 GC 訊息(`gcRequest`、`gcActivity`、`gcLaunchNist`、`gcCloud`、`gcExportZip`、存入圖譜、匯出 Word 與正式報告),iframe 只收 `ev.source===parent` 的。新增會寫資料或開連結的訊息也要照這樣做
- 名稱對照的 `alias.set` / `alias.delete` 自己一個交易,只讀寫 `gc-name-alias-data`:規則還沒放行這份資料時,才不會連另外三份共用資料都寫不進去
- 新的 blob 要先在規則檔放行才讀得到。`watchBlob` 的第四個參數可以攔截錯誤(傳回 true 表示處理掉了):名稱對照遇到 `permission-denied` 時當成「功能未開放」(`gcAliasOk=false`,iframe 不問要不要記住、規則面板寫尚未開放),不跳「同步中斷」
- 雲端還沒有這幾份 blob 時會自動建立第一版(KI 資料庫限管理員建,烷類組合誰先開誰建)
- 升級前留在各人瀏覽器的 `tb.kidb` 已凍結不再寫入,管理員可用 KI 面板的「併入本機舊清單」把它併上雲端

---

## 開發模式偏好

- 務實漸進:先穩定一個模組再加下一個
- 改檔案前先確認拿到的是最新 live 版(使用者會在 session 開始時上傳,或從 git 拉)
- 複雜架構決策前先給清楚說明與誠實的風險評估
- 大功能拆階段做,每階段獨立可驗證(GC-MS 就是分「搬進來能用」與「接 Firestore」兩階段)

---

## 待辦 / 未實作(依規劃)

- 認證與權限的強化工作(內容不列在這裡,開工前問使用者)
- 毒性化學品自動偵測(比對台灣法規 PDF 的 CAS 號,紅色警告標籤)
- 點數/獎勵系統(需先討論)
- FTIR 密集峰標籤引線法(選配)
- 平面圖 + 財產清單 + 儀器 icon 拖曳定位(桌機限定,已討論,未做)

---

## 技術棧速查

- 前端:單一 HTML + inline CSS/JS,GitHub Pages
- 後端:Firebase Firestore + Storage
- 函式庫:SheetJS(Excel 匯入)、qrcodejs、SVG 手繪(圖譜工具)
- 字體:Noto Sans TC + IBM Plex Mono(Google Fonts,擋外網時退回系統字體)
- 測試:Playwright headless
- 網路限制:Google Fonts、Firebase SDK、App Check(若啟用)需外網;實驗室網路若擋外網要注意

### 開發輔助腳本(`tools/`)

不參與部署;除了 `nist-bridge` 開頭的幾支之外都只給開發用:

- `tools/gc-extract.ps1 -Out <檔案>`:把 `GC_IFRAME_B64` 解出成可編輯的 HTML
- `tools/gc-inject.ps1 -Source <檔案>`:改完後重新編碼寫回 `index.html`
- `tools/check-syntax.ps1`:抽出主檔與 GC iframe 的 inline script 跑 `node --check`,並檢查 CSS 大括號平衡
- `tools/test-gc.cjs`:GC 回歸測試,從目前 `index.html` 解碼測試,使用隔離瀏覽器、合成 TIC 與會重試的交易替身,不連正式 Firebase 或 NIST。執行 `node tools/test-gc.cjs`;需可載入 Playwright,或用 `PLAYWRIGHT_MODULE` 指定套件絕對路徑,`CHROME_PATH` 可指定本機 Chrome。
- `tools/serve.ps1 [-Port 8765]`:不需要 node 或 python 的本機靜態伺服器(PowerShell 的 HttpListener),開 `http://localhost:8765/` 預覽。Google 登入需要 http 來源,直接雙擊開 `file://` 不行
- `tools/nist-bridge.cmd`(呼叫 `nist-bridge.ps1`):**這支不是開發用,是給裝有 NIST 的電腦跑的**,GC 頁面的「NIST 搜尋」靠它。預設 port 28790(8790 在這台被別的程式佔了),只接受實驗室網站與 localhost 來源;沒有 `-NistDir` 時,先看 `C:\SFPLAB-NIST\nistdir.txt` 的第一行(網頁的「啟動」鈕不能帶參數,要固定用某一份 NIST 就寫在這裡;**這個檔以它為準**,寫的位置不在(隨身碟沒插)就說明並停下,不會默默改用別份;讀檔時認 BOM;沒有 BOM 就同時用嚴格 UTF-8 與 ANSI 各解一次,取找得到 NIST 的那個(記事本預設存無 BOM 的 UTF-8,PowerShell 5.1 的 `Get-Content` 會當成 Big5 讀、中文路徑變亂碼;反過來有些 Big5 字如「羅」「簡」剛好也是合法 UTF-8,只試一種會錯);看不見的格式字元(從「內容」視窗複製路徑常帶的 U+202A、U+200B)先清掉)。工作資料夾在找 NIST 之前就建好,因為找不到時的訊息會叫人把 `nistdir.txt` 寫進去。沒有這個檔再掃每顆本機磁碟與隨身碟根目錄的 `NIST*\MSSEARCH`:C 槽優先,其餘固定磁碟、再來隨身碟,**第一顆找到的磁碟就停**;排序只看磁碟類型,輪到那顆才探測(`IsReady`、列資料夾),所以 C 槽有裝就完全不碰隨身碟,每顆的探測都包在 try 裡,掃描中拔掉也只是跳過;每顆先找 NIST20 / 23 / 26 / 17 再找其他 `NIST*`;只看根目錄一層,所以資料夾深處的舊版備份(例如 `D:\01_實驗室資料\GCMS\NIST02`)不會被抓到;網路磁碟與光碟不找;**路徑有 `[` `]` 或反引號的不收**,因為後面的 `Test-Path` 都沒有 `-LiteralPath`,會把它們當萬用字元(收進來會找不到 SRCREADY.TXT、還會蓋掉 ChemStation 的 AUTOIMP.MSD)。每次搜尋前會再確認(`Invoke-NistSearch` 開頭,`$NistMode` 是 param / pin / scan):`nistdir.txt` 每次重讀,改了就跟著換、不見就報錯;掃描到的只有不見了才重掃(隨身碟換了代號也跟得上);`-NistDir` 給的只檢查。固定模式找不到時,錯誤訊息直接點名 `nistdir.txt` 與裡面的路徑(重開連線程式沒用,它還是讀同一個檔;而且從網頁「啟動」鈕開時視窗是最小化的,啟動失敗只會停在工作列上);其他模式的訊息請使用者「關掉連線程式視窗再搜一次」,因為網頁只在連不到連線程式時才顯示「啟動」鈕。**NIST MS Search 一次只能開一份**:另一個資料夾的 nistms.exe 在跑(ChemStation / AMDIS 開的,或切換前用的那份)時,我們的啟動會被交給它、它讀自己的 AUTOIMP.MSD,搜尋只會等到逾時,所以 `Invoke-NistSearch` 在寫 AUTOIMP.MSD 前先用 `Get-CimInstance Win32_Process` 檢查並直接報「請先關掉那個 NIST 視窗」。`nist-bridge.cmd` 用「結束碼不是 0 就 pause」而不是 `if errorlevel 1`:PowerShell 叫不起腳本時回傳 -196608,負數會讓舊寫法直接關窗,也可用 `-NistDir` 指定
- `tools/nist-spectrum.ps1`:連線程式的小幫手,不是手動執行的。由 `nist-bridge.ps1` 用 32 位元 PowerShell 啟動,從這台電腦的 NIST 讀幾筆圖庫質譜(給 GC 頁面的實測與圖庫對照圖),只印到標準輸出、不寫檔。**更新連線程式時要整個 `tools` 資料夾一起換**,少了這個檔連線程式會回報要更新
- `tools/nist-bridge-install.cmd` / `nist-bridge-uninstall.cmd`(呼叫 `nist-bridge-install.ps1 [-Uninstall]`):同樣給裝有 NIST 的電腦,登記或移除 `sfplab-nist:` 連結,讓 GC 頁面的「啟動 NIST 連線程式」鈕叫得出 `nist-bridge.cmd`(連結實際執行的是 `nist-bridge-launch.ps1`)

改完 `index.html` 至少要跑一次 `check-syntax.ps1`。機器上沒有 node 時,改用 `serve.ps1` 開起來看瀏覽器 console 有沒有語法錯誤,並實際操作改到的流程。

---

## 這份檔案的維護

改動架構或加重要模組後,順手更新這份 CLAUDE.md,讓它一直反映最新現況。它跟著 git 走,所以在任何一台機器開 Claude Code 都會讀到同一份。

**這個 repo 是公開的**,任何人都看得到這份檔案。不要在這裡寫安全弱點、現有取捨、憑證或內部風險評估;那類內容留在使用者的本機筆記。
