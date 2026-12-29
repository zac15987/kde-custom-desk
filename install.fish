#!/usr/bin/env fish
# 編譯並安裝到 ~/.local，不需要 sudo。改過原始檔後重跑一次就會更新。
cd (path dirname (status filename)); or exit 1
for tool in cargo python3
    type -q $tool; or begin; echo "找不到 $tool，請先安裝。" >&2; exit 1; end
end
set share (set -q XDG_DATA_HOME; and echo $XDG_DATA_HOME; or echo ~/.local/share)
set bin ~/.local/bin
set out (mktemp -d)

cargo build --release; or exit 1
python3 theme/build.py $out; or exit 1
mkdir -p $share/{plasma,wallpapers,applications,icons/hicolor/scalable/apps} $bin
cp -r $out/plasma/. $share/plasma/; or exit 1
rm -r $out
cp theme/wallpapers/*.png $share/wallpapers/
install -m755 wd-panel target/release/wd-panel-config $bin/; or exit 1
string replace 'Exec=wd-panel-config' "Exec=$bin/wd-panel-config" <data/local.watchdogs.config.desktop >$share/applications/local.watchdogs.config.desktop
cp data/local.watchdogs.config.svg $share/icons/hicolor/scalable/apps/
echo "已安裝。"

# 面板正在用的話，重新套用一次才會載入新版
set now ($bin/wd-panel current 2>/dev/null)
if contains -- "$now" a b c; and not set -q WD_NO_RESTART
    $bin/wd-panel $now
end
echo "開啟設定：wd-panel gui（或從應用程式選單找「WD Panel 設定」）"
