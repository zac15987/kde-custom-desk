# 動態桌布筆記

`theme/live-wallpaper/` 是 Plasma 6 的桌布外掛，內容可以選「入侵網路」「開機序列」「影片」「網頁」。`install.fish` 會一起安裝，設定程式的「動態桌布」分頁和 `custom-panel live` 用來切換和調整。

```sh
theme/live-wallpaper/preview.sh network   # 在一般視窗裡看，不安裝。也可以用 boot
                                          # 視窗裡按 1～6 觸發事件
theme/live-wallpaper/build.sh 資料夾       # 組出外掛
theme/live-wallpaper/build.sh shaders     # 改過 shaders/*.frag 之後重新編譯
```

圖片、標題和節點座標都取自 `theme/splash/`，組裝時才複製，所以標題會跟著 `custom-panel words` 改變。

## 設定存在哪裡

只存在 Plasma 的桌布設定（`contents/config/main.xml` 定義項目和預設值），`custom-panel live` 透過 PlasmaShell 的 `evaluateScript` 讀寫，所以設定程式和桌面右鍵的設定頁不會不一致。設定程式只寫有改過的項目，會寫到所有螢幕。

- `live off` 要換回的外掛記在 `original-wallpaper.json` 的 `live`。原本的圖片不用記，因為換外掛不會動到它。
- `custom-panel words` 會改 `WordsStamp`，讓正在播的桌布重新讀標題。
- Plasma 執行中第一次安裝可以直接套用。更新外掛後，已經載入的 QML 要重新啟動 plasmashell 才會換新。
- 設定程式的預覽是從安裝位置載入同一份場景；網頁不預覽，因為 WebEngine 要在程式啟動前初始化。

## 做法的依據

- 外掛結構照 [KDE 的範本](https://lxr.kde.org/source/plasma/libplasma/templates/plasma6-wallpaper/README)。
- 「靜態底圖 + 即時特效」和下面的滑鼠接法是自己設計的，沒有查到別人這樣用。
- 會動的東西用 GPU 畫（ShaderEffect）。更新用 Timer，不用動畫元件，以免整個桌面用螢幕的最高更新率重畫。

## 開機序列的面板

常見的監控畫面都是「標籤 + 一個大數字 + 單位 + 最近一段時間的曲線」，例如 [Grafana 的 Stat](https://grafana.com/docs/grafana/latest/panels-visualizations/visualizations/stat/)；要看哪些項目參考 [btop](https://github.com/aristocratos/btop) 和 [SysDash](https://github.com/marcopixel/SysDash)。所以六個面板是 CPU、記憶體、程式排行、顯示卡、網路、儲存空間，全部是這台電腦的真實數值。排版和顏色門檻（80% 橘、92% 紅）是自己決定的。

- 程式排行的百分比以整顆 CPU 為 100%，同名的程式加在一起，每 3 秒讀一次 `/proc/*/stat`。
- 記憶體只分「已用」和「可用」。系統回報的 cache 和 used 會重疊，三段相加會超過總量。
- 讀 NVIDIA 顯示卡的用量會讓它一直醒著，所以只有螢幕接在它上面時才讀，否則顯示 ASLEEP。
- 中間的圖示由 `emblem.frag` 即時繪製，三角形的轉法和脈衝時的收縮、回彈跟工作列圖示（`emblems.js`）相同。

## 隨機事件

`Scene.qml` 決定什麼時候發生哪一種，兩個場景各自在 `onHappened` 裡反應。間隔是 `EventPace` 的 0.55～1.45 倍，設 0 關閉；`Events` 是允許自動發生的種類。

| 事件 | 開機序列 | 入侵網路 |
|---|---|---|
| `pulse` | 圖示收縮回彈、衝擊波依序掃過面板 | 光波從一個節點傳開 |
| `surge` | 圖示對三個面板放電 | 附近節點放電，入侵一個節點 |
| `scan` | 光束橫掃 | 光束橫掃 |
| `intake` | 資料吸入中心，再觸發脈衝 | 粗線上的資料暴增 |
| `glitch` | 整個畫面訊號錯亂 | 同左 |
| `blackout` | 斷電，面板逐一重新啟動 | 城市熄滅，一區一區恢復 |

CPU 或下載量突然升高時也會觸發。

## 滑鼠和鍵盤

桌面圖示層在桌布上面，會先收到滑鼠。[Plasma 6.8.3 之後，沒有圖示的「桌面」版面也不再把點擊傳給桌布](https://discuss.kde.org/t/did-plasma-desktop-6-8-3-intentionally-stop-passing-mouse-clicks-to-wallpaper-plugins-in-desktop-layout/52046)。在 6.8.4 實測：

| 接法 | 桌布收到 | 圖示 |
|---|---|---|
| 最上層放 `PointHandler` | 點擊 | 正常 |
| 最上層放 `HoverHandler` | 移動 | 滑鼠移上去的反應消失 |
| `HoverHandler` 掛在視窗根部 | 收不到 | 正常 |
| `HoverHandler` 掛在圖示層的 `MouseEventListener` 上 | 移動 | 正常 |

所以 `Watcher.qml` 用第一種加第四種。圖示層的元件是依屬性找到的，不是公開介面，Plasma 改版後可能失效；失效時桌布照樣會動，只是不理滑鼠。

網頁有兩種狀態：在圖示後面時，移動和點擊是用 JavaScript 模擬的，不能打字和捲動；選「操作網頁」後會移到圖示前面，滑鼠和鍵盤都是真的。

## 暫停規則

情況和選項參考 Wallpaper Engine。[官方說明](https://help.wallpaperengine.io/en/functionality/applicationrules.html)沒有列出完整的預設值，所以預設值是自己決定的。同時符合好幾項時，用最省電的那個。每個螢幕分開判斷。

- 網頁暫停時會換成截圖，再把網頁凍結。
- 偵測不到「螢幕關閉但沒有鎖定」：試過看 `frameSwapped` 有沒有停，在虛擬的 KWin 裡不會停。

## 網頁自動填滿

`Fitter.qml` 等頁面靜止後，在 100% 下量出看得見的內容範圍（不含兩側空白、固定在畫面上的元素、和頁面同寬的背景），算出縮放後再量一次，放不下就每次縮小 6%。面板上緣來自 `ContainmentItem.availableScreenRect`。一個畫面放得下的頁面同時配合寬和高（最多 300%），比較長的頁面只配合寬度（最多 200%）。這是自己設計的，門檻是試出來的。

## 點選隱藏和儲存的網站

操作方式參考 [uBlock Origin 的元素選擇器](https://github.com/gorhill/uBlock/wiki/Element-picker)。`Picker.qml` 在網頁上蓋一層透明的板子接住滑鼠，用 `elementsFromPoint` 找出下面的元素，再取一個在頁面上唯一的 CSS 選擇器（id、class、class 組合，最後才用位置）。程式跑在獨立的 JavaScript world，網頁看不到也不能冒充。

選擇器來自網頁，又要經過 shell 交給 `custom-panel live call`，所以整段先做 percent-encoding，只剩不會被 shell 解讀的字元。

儲存的網站放在 `WebSites`（JSON）。規則只寫在 `custom-panel`：改到已儲存網站的隱藏或縮放，會一起更新那一筆。

## 停用的螢幕

Plasma 會保留停用螢幕的桌面，桌布元件還在，但沒有視窗。網頁在那裡會一直產生畫面，沒有人取走，記憶體每秒增加約 300 MB，幾十秒就讓整台電腦卡死（2026-12-31 在實際桌面發生）。所以 `main.qml` 的 `placed` 在沒有視窗時完全不載入內容。

## 測試方式

改過載入或暫停的部分，要測「兩個螢幕、停用其中一個」，並用 `systemd-run --user --scope -p MemoryMax=3G -p MemorySwapMax=0` 限制記憶體。

不要直接裝到正在用的桌面，寫壞會影響整個 plasmashell。用另外的 `HOME`、`XDG_RUNTIME_DIR`、`dbus-run-session` 和 `kwin_wayland --virtual` 開一個看不見的桌面，在裡面跑 `plasmashell`。

- 送假的滑鼠和鍵盤：Wayland 協定 `org_kde_kwin_fake_input`，KWin 要設 `KWIN_WAYLAND_NO_PERMISSION_CHECKS=1`。
- 雙顯卡的電腦上，只把 plasmashell 指定到 AMD 會退回軟體繪圖，要連 KWin 一起指定：`__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json`。
- QML 的 `top`、`left`、`bottom` 是保留的屬性名稱，自己的屬性用了會整個載入失敗。

2560×1600、每秒 30 格、AMD 內顯，整個 plasmashell 的 CPU 用量（單一核心，量 5～14 秒）：開機序列約 24%，入侵網路約 14%，暫停約 2%。
