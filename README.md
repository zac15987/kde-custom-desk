# kde-custom-desk

自製的 KDE Plasma 桌面套件：可切換的面板外觀、15 種會動的啟動器圖示、6 款有音效的登入啟動畫面、9 張 4K 桌布、會動的互動桌布，附一個用 Rust 寫的設定程式。目前有三款《Watch Dogs》風格的外觀，圖形都是自己重畫的，沒有使用遊戲的標誌或素材。

![三款面板：入侵網路、目標檔案、開機序列](docs/panels.png)

![設定程式](docs/settings.png)

![啟動畫面](docs/splash.png)

![桌布](docs/wallpaper.png)

## 安裝

環境：Plasma 6.8、Wayland。需要 `cargo`、`python3`、Qt 6、Kirigami 和 KAuth（CachyOS 的 KDE 版已內建）。

```fish
git clone https://github.com/zac15987/kde-custom-desk.git
cd kde-custom-desk
./install.fish
```

全部裝在 `~/.local`，不需要 sudo。改過原始檔或 `git pull` 之後重跑一次就會更新；面板正在使用的話會重新載入，消失幾秒。

## 使用

```fish
custom-panel gui      # 開啟設定程式（應用程式選單裡叫「KDE Custom Desk」）
custom-panel network  # 切換到「入侵網路」
custom-panel target   # 切換到「目標檔案」
custom-panel boot     # 切換到「開機序列」
custom-panel off      # 還原成原本的面板
custom-panel status   # 看目前是哪一款
custom-panel sync     # 手動改過設定檔後，套到執行中的面板
```

- 第一次套用時，原本的面板設定會備份到 `~/.local/state/custom-panel/original/`，`off` 用它還原，套用期間新釘選的程式會保留。
- 套用期間會拿掉虛擬桌面切換器、原本的時鐘、分隔線和「顯示桌面」按鈕，`off` 之後會回來。
- 換面板不會動到桌布，桌布分開設定（見下面）。

## 啟動畫面

登入時的動畫，在設定程式的「啟動畫面」分頁選，可以先預覽或全螢幕試播。下次登入生效。

```fish
custom-panel splash network       # 桌面準備好就進入（Plasma 內建的行為）
custom-panel splash network full  # 整段播完再揭開桌面，約 6～7 秒，按任意鍵或點一下可以提早進入
custom-panel splash off           # 換回原本的啟動畫面
custom-panel splash status        # 看目前是哪一款
```

**音效**：每款都有對應的音效，預設關閉。在「啟動畫面」分頁打開「音效」並調整音量，用「全螢幕試播」試聽。登入時要選「播完再進入桌面」才有聲音，而且需要 PipeWire（`pw-cat`）。音效全部由程式合成，沒有使用遊戲的音檔。

款式：`sequence` 幾何序列、`network` 入侵網路、`target` 目標檔案、`daylight` 白晝城市（由暗轉亮）、`boot` 開機序列、`reactor` 反應爐。和面板分開設定，`custom-panel off` 不會動到它。

## 自訂文字

啟動畫面和桌布上的大標題（原本是 PLASMA 或 CACHYOS）和系統名稱都可以改。在「啟動畫面」或「桌布」分頁輸入，預覽會立刻更新，按「套用文字」才寫進檔案。也可以用指令：

```sh
custom-panel words title ARCH      # 大標題，最多 16 個字
custom-panel words system Arch     # 小字裡的系統名稱，不設定就自動偵測
custom-panel words off             # 兩個都改回預設
custom-panel words status          # 看目前的文字
```

- 有標題的是幾何序列、入侵網路和開機序列；目標檔案只有系統名稱。其他款沒有這些字。
- 使用中的桌面和鎖定畫面會一起更新。登入畫面需要密碼，要在「桌布」分頁再按一次「套用」。

## 桌布

九張 3840×2160 的桌布，在設定程式的「桌布」分頁選，可以分別用在桌面、鎖定畫面和登入畫面。

```fish
custom-panel wallpaper target desktop     # 桌面，所有螢幕，立刻生效
custom-panel wallpaper target lock        # 鎖定畫面
custom-panel wallpaper target login       # 登入畫面，會要求輸入密碼
custom-panel wallpaper target all         # 三個都換
custom-panel wallpaper off all            # 換回原本的（也可以只寫一個地方）
custom-panel wallpaper status             # 看目前各用哪一張
```

- 和啟動畫面同一組圖：`network` 入侵網路、`target` 目標檔案、`daylight` 白晝城市（淺色）、`boot` 開機序列。啟動畫面選同一款時，動畫的最後一格就是這張桌布，會直接接到桌面。
- 獨立的主題：`globe` 全球連線（從台灣出發）、`circuit` 電路核心、`corridor` 機房走道、`terrain` 等高線、`signal` 訊號山脊。
- 登入畫面只支援 Plasma Login Manager（Plasma 6.6 起的登入程式），不支援 SDDM。

## 動態桌布

桌面可以改用會動的桌布，在設定程式的「動態桌布」分頁選，有即時預覽。內容有四種：

- 「入侵網路」「開機序列」：會跟著滑鼠反應，並隨機發生衝擊波、放電、斷電等事件。開機序列的六個面板是這台電腦的真實數值。
- 影片：循環播放，可以有聲音。
- 網頁：網址或本機的 HTML 檔，滑鼠和鍵盤都能用。可以隱藏頁首和頁尾、縮放或自動填滿螢幕，或用 CSS 選擇器隱藏其他部分。需要 `qt6-webengine`。

```fish
custom-panel live boot                # network、boot、video、web，所有螢幕，立刻生效
custom-panel live set EventPace 20    # 改設定，項目用 status 看
custom-panel live status
custom-panel live save 儀表板         # 儲存現在的網址和隱藏、縮放設定，之後用 live site 儀表板 切換
custom-panel live off                 # 換回之前的桌布
```

- 有視窗最大化、全螢幕、鎖定畫面或使用電池時預設會暫停，每一項都可以改。
- 網頁：在桌面按右鍵可以切換儲存的網站；選「點選隱藏」再點網頁上不要的部分，就會隱藏並記住。每個儲存的網站各自記住隱藏和縮放的設定。
- 設定存在 Plasma 裡，和桌面右鍵的桌布設定是同一份。想讓每個螢幕不同，用桌面右鍵的設定。
- 開機序列會顯示正在執行的程式名稱，截圖或分享螢幕前可以在設定裡關掉。

## 設定

三款面板各有一份設定，在設定程式裡調整會立刻出現在面板上，不用重新啟動。存在 `~/.config/custom-panel/config.json`，沒寫到或寫錯的項目用預設值（`theme/plasmoid/contents/defaults.json`）。

| 項目 | 範圍 | 說明 |
|---|---|---|
| `icon` | 15 種 | 啟動器圖示，id 列在 `emblems.js` |
| `animate` | 開關 | 所有動畫 |
| `idle` | 開關 | 圖示平時持續運轉 |
| `speed` | 0.2～3 | 平時運轉的速度 |
| `glow` | 0～1 | 爐心藍光，0 是關閉 |
| `pulse` | 3～60 秒，0 關閉 | 脈衝間隔（設定程式的拉桿到 30 秒） |
| `opacity` | 0.2～1 | 面板背景濃度 |
| `fps`（共用） | 10～60 | 圖示每秒更新幾次 |
| `battery_saver`（共用） | 開關 | 用電池時停止平時運轉，只留脈衝 |
| `words.title`、`words.system`（共用） | 最多 16、20 個字 | 啟動畫面和桌布的標題、系統名稱，空白就用預設 |
| `splash.sound`、`splash.volume`（共用） | 開關、0～1 | 啟動畫面的音效和音量，預設關閉 |

CPU 用量（單一核心，實際桌面「目標檔案」量 14 秒）：平時運轉關閉 3.5%，開啟（每秒 30 格）7.5%。

## 檔案

| 路徑 | 內容 |
|---|---|
| `custom-panel` | 切換、還原、同步設定的 Python 腳本 |
| `src/` | 設定程式：Rust 用 [cxx-qt](https://github.com/KDAB/cxx-qt)，介面是 Kirigami（[KDE 官方的 Rust 教學](https://develop.kde.org/docs/getting-started/rust/rust-app/)用的組合） |
| `theme/build.py` | 產生三個 Plasma 主題和小工具用的 SVG |
| `theme/plasmoid/` | 小工具 `local.custompanel`：監控、時鐘、背景、動畫 |
| `theme/plasmoid/contents/ui/emblems.js` | 所有啟動器圖示的畫法。設定程式透過 `src/qml/` 裡的符號連結共用同一份 |
| `theme/plasmoid/contents/ui/Preview.qml` | 設定程式上方的三款預覽，用面板自己的元件組成，從安裝位置載入 |
| `theme/splash/` | 啟動畫面。`splash.js` 是畫法，`SplashClock.qml` 是時間軸，Plasma、播放器和設定程式共用 |
| `src/player.rs`、`src/qml/Player.qml` | 「播完再進入」用的播放器 |
| `theme/live-wallpaper/` | 動態桌布的 Plasma 外掛，做法和測試方式在 [docs/live-wallpaper.md](docs/live-wallpaper.md) |
| `theme/wallpapers/` | 九張 3840×2160 桌布 |
| `theme/art/` | 產生桌布和啟動畫面圖層的程式。`render.sh` 約 5 分鐘重畫全部，需要 Blender、Pillow、numpy、pycairo。`extra.py` 畫獨立主題和白晝城市，`hall.py` 是機房的 3D 場景，`reactor.py` 是反應爐的 3D 模型，`chicago.sh` 用 [watch-dogs-fanmade](https://github.com/zac15987/watch-dogs-fanmade) 的城市模型產生 `chicago/`：白天由 `chicago.py`（Blender）算圖，夜晚從網頁截圖（結果已收在專案裡，平常不用跑） |
| `theme/splash/lettering.js`、`Lettering.qml` | 畫可以自訂的文字，啟動畫面、預覽和桌布共用。標題字型 `art/title.ttf` 是 Open Sans 改名的子集（[OFL](theme/splash/art/title-OFL.txt)） |
| `theme/sounds/` | 啟動畫面的音效，由 `theme/art/sounds.py` 合成（需要 numpy、ffmpeg，約 10 秒）。`src/sound.rs` 負責播放，做法和研究紀錄在 [docs/sound-study.md](docs/sound-study.md) |
| `theme/splash/wave.frag`、`reactor.frag` | 白晝城市的掃描波、反應爐的打光與曝光。改過要用 `qsb` 重新編譯成 `art/` 裡同名的 `.qsb`：`/usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o theme/splash/art/reactor.qsb theme/splash/reactor.frag` |
| `src/login.cpp` | 透過 KDE 的授權機制更換登入畫面的桌布 |

### 新增圖示

在 `emblems.js` 的 `icons` 加一項（座標是 100×100），設定程式會自動列出來。`s.a` 是平時轉動的角度、`s.b` 是心跳、`s.k` 是脈衝累積的圈數、`s.q` 是壓縮回彈、`s.f` 是閃光。

### 測試

```fish
cargo test
/usr/lib/qt6/bin/qmltestrunner -platform offscreen -input tests
```

更多運作方式和踩過的坑在 [docs/internals.md](docs/internals.md)。參考影片的逐格分析和動畫設計規律在 [docs/animation-study.md](docs/animation-study.md)。

## 授權

[MIT](LICENSE)。這是愛好者作品，和 Ubisoft 沒有關係，也沒有得到授權或背書；《Watch Dogs》是 Ubisoft 的商標。`theme/art/land.json` 的海岸線來自 [Natural Earth](https://www.naturalearthdata.com/)（公有領域）。白晝城市的芝加哥建築資料 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，以 [ODbL](https://opendatacommons.org/licenses/odbl/) 授權。
