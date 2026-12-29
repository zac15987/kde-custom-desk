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

## 踩過的坑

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
