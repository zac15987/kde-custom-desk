# 運作方式與踩過的坑

## 啟動器圖示

- 圖示是 `Emblem.qml` 用 Canvas 逐格畫的，蓋在原本的啟動器（Kickoff）上面，點擊和提示仍由 Kickoff 處理。滑鼠移上去時運轉會加速。
- 原本的靜態圖示會被隱藏；萬一動畫載入失敗，看到的就是靜態版，啟動器照樣能用。
- 設定程式改完設定，會執行 `custom-panel sync`，透過 D-Bus 呼叫 Plasma 的 `evaluateScript` 寫入小工具設定，所以不用重新啟動面板。網路上有人回報 [某些元件用這個方法不會即時更新](https://bugs.kde.org/show_bug.cgi?id=506862)，實測自己的小工具可以。
- 是否使用電池由 Plasma 的 `powermanagement` 資料引擎提供。

## 運作方式

這是自己設計的做法，不是社群常見的做法。一般人改面板多半用現成的 Plasma 主題或 Panel Colorizer。

- **兩個島其實是同一個面板**：主題的面板背景是全透明的，由小工具在面板最底層自己畫兩塊背景。中間放一個會撐開的「空隙」小工具，它的左右邊界就是兩島的邊界。工作列要設 `fill=false`，否則會佔滿空隙。
- **最大化偵測**：用 `TaskManager.TasksModel`，只看同一個螢幕、目前的虛擬桌面。
- **毛玻璃範圍**：Plasma 依面板檢視的 `panelMask` 決定模糊範圍。小工具依兩島的形狀產生 SVG，放在 `$XDG_RUNTIME_DIR/custom-panel/`，再用它的遮罩覆寫 `panelMask`。
- **風險**：`panelMask` 和工作列的內部結構都不是公開介面，Plasma 大改版後，背景、動畫或模糊可能失效。遇到時用 `custom-panel off` 還原。

## 啟動畫面

- 五款都是標準的 Plasma 啟動畫面主題，設定寫在 `~/.config/ksplashrc`，在系統設定裡也選得到。
- **播完再進入**：Plasma 6.8 沒有這個設定，桌面一準備好 `ksplashqml` 就會結束（[有人提案加入延遲](https://discuss.kde.org/t/ksplash-delay-feature-for-plasma-workspace-and-plasma-desktop/43453)）。所以用 systemd 的 drop-in（`~/.config/systemd/user/plasma-ksplash.service.d/custom-panel.conf`）把 `ksplashqml` 換成設定程式的 `--splash` 模式。它接手同一個 D-Bus 名稱 `org.kde.KSplash`，收到 `desktop` 才會揭開桌面。這是自己設計的做法，沒有查到別人這樣用。
- **保險**：桌面 20 秒內沒準備好就直接揭開，25 秒一定結束。在系統設定改選別的啟動畫面時，播放器會自動讓給 `ksplashqml`。
- 登入後畫面有問題：切到文字終端機（Ctrl+Alt+F3）登入，執行 `custom-panel splash off`。

## 啟動畫面的圖層

- `theme/art/render.sh` 一次產生桌布、`theme/splash/art/` 的圖層和 `theme/splash/scenes.js`（每個元件的位置與出場時間）。後兩者是產生出來的，不要手改。
- 入侵網路、目標檔案、開機序列和反應爐的出場時間不用 `scenes.js` 裡的，由 `splash.js` 的 `STAGE` 決定。設計依據在 [animation-study.md](animation-study.md)。
- 底圖和面板是 GPU 圖層，會動的光點、標籤才用 Canvas 畫。
- 座標是 1920×1080。16:10 的螢幕左右各會切掉約 5%，重要內容要放在 x 100～1820 之間。

## 反應爐的打光

- `reactor.py` 把同一座機器分四種光源各算一張（房間、線圈、48 格、爐心），`reactor.frag` 在線性光裡相加。所以點亮哪個零件，旁邊的金屬就真的被照亮。
- 光的強弱隨時間的變化在 `splash.js` 的 `light()`，和著色器分開，可以測試。
- 揭開桌面時沒有遮罩圖形：光最強、畫面全被蓋住的那一格把機器換成透明，之後光越暗，桌面越清楚。
- 沒有 GPU 時（Qt 用軟體繪圖）只顯示儀表和黑底。
- QML 裡 `id` 會蓋過同名的屬性，不會有警告。這裡踩過一次：Loader 叫 `film`，屬性也叫 `film`，判斷永遠成立。

## 自訂文字

- 圖層和桌布的底圖不含標題和系統名稱，由 `lettering.js` 即時畫上去。每塊文字後面的乾淨背景存在 `theme/splash/art/<款式>-<位置>.png`。
- `custom-panel words sync` 做三件事：把文字寫進各啟動畫面的 `words.js`（`ksplashqml` 只能讀這個）、用 `custom-panel-config --wallpaper` 畫出桌布、更新使用中的桌面和鎖定畫面。`install.fish` 也會執行它。
- 自訂文字的桌布檔名後面有八位代碼（`WatchDogs-Network-39e6947e.png`），因為檔名不變時 Plasma 不會重新載入圖片。不再使用的會自動刪除。
- 換標題字型要改名：和系統裡的 Open Sans 同名時，Qt 會選到寬度不對的那一個。

## 桌布

- **桌面**：和 `sync` 一樣透過 `evaluateScript` 寫入。
- **鎖定畫面**：寫 `~/.config/kscreenlockerrc`，和系統設定寫的是同一處。
- **登入畫面**：登入程式用另一個帳號執行，讀不到家目錄。做法和[系統設定的登入畫面模組](https://invent.kde.org/plasma/plasma-login-manager)相同：呼叫 KDE 的 `org.kde.kcontrol.kcmplasmalogin.save`，由它要求密碼、複製圖檔並寫入 `/etc/plasmalogin.conf`。沒有查到官方的指令可用。
- 每次更換時，KDE 會刪掉登入畫面的舊圖檔副本，所以還原時要找回原始圖檔。更換前會先在 `/usr/share/wallpapers`、`~/Pictures` 依檔名找好並記下來；找不到就還原成系統預設，並且會說明。
- 原本的設定記在 `~/.local/state/custom-panel/original-wallpaper.json`。

## 踩過的坑

### 啟動畫面的收尾沒有出現

畫布用 `Canvas.Threaded` 時會排隊，畫得慢就越落越後，播完時螢幕上還是舊畫面。改用 `Canvas.Cooperative`，並限制畫布寬度再由 GPU 放大。量格數要看 `frameSwapped`，`painted` 在排隊時也會照樣觸發。

### 第二個螢幕沒有啟動畫面

QML 的 `Window` 只設 `screen` 不夠，沒有同時設 `x`、`y` 時，視窗還是會放到第一個螢幕。

### 連續切換後面板消失

`custom-panel` 出現 `start of the service was attempted too often`，面板沒有回來。`plasma-plasmashell.service` 限制 1 分鐘內最多啟動 3 次，連續換款就會撞到，面板本身沒有當掉。`custom-panel` 現在每次啟動前會先執行 `reset-failed` 把計數歸零。

如果面板又沒出現，手動叫回來：

```fish
systemctl --user reset-failed plasma-plasmashell.service; systemctl --user start plasma-plasmashell.service
```

### 兩島中間出現模糊方塊

模糊範圍的 SVG 比面板窄時，Plasma 偶爾會用到還沒縮放的遮罩，讓空隙也被模糊。SVG 的寬度改成和面板一樣就好了。

### 修改面板設定要先停 plasmashell

`plasmashell` 結束時會把記憶體裡的設定寫回檔案，執行中直接改 `~/.config/plasma-org.kde.plasma.desktop-appletsrc` 會被蓋掉。所以 `custom-panel` 是先停止服務、改檔、再啟動。

## 已知限制

- 程式開太多、空間不夠時，兩島會直接合併，圖示也會變窄。

## 搬移專案資料夾後編譯失敗

出現 `Could not create symlink for include_prefix` 時，是 `target/` 裡的快取還記著舊路徑，執行 `cargo clean` 再重跑安裝就好。

## 常改的地方

| 想改什麼 | 位置 |
|---|---|
| 面板高度（`62`） | `custom-panel` 的 `thickness` |
| 色碼 | `theme/build.py` 開頭、`theme/plasmoid/contents/ui/Theme.qml` 和 `emblems.js`，部分 QML 直接寫色碼 |
