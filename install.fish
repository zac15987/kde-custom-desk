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
theme/live-wallpaper/build.sh $out/plasma/wallpapers/local.customdesk.livewallpaper; or exit 1
mkdir -p $share/{plasma,wallpapers,applications,icons/hicolor/scalable/apps} $bin
cp -r $out/plasma/. $share/plasma/; or exit 1
rm -r $out
cp theme/wallpapers/*.png $share/wallpapers/
install -m755 custom-panel target/release/custom-panel-config $bin/; or exit 1
string replace 'Exec=custom-panel-config' "Exec=$bin/custom-panel-config" <data/local.custompanel.config.desktop >$share/applications/local.custompanel.config.desktop
cp data/local.custompanel.config.svg $share/icons/hicolor/scalable/apps/
# 啟動畫面和桌布上的標題、系統名稱（預設是這台電腦的）
$bin/custom-panel words sync >/dev/null
# KDE 看資料夾的修改時間決定要不要重建選單快取，只覆寫檔案的話，選單會一直顯示舊的名稱
touch $share/applications
type -q kbuildsycoca6; and kbuildsycoca6 2>/dev/null
echo "已安裝。"

# 面板正在用的話，重新套用一次才會載入新版
set now ($bin/custom-panel current 2>/dev/null)
if contains -- "$now" network target boot; and not set -q PANEL_NO_RESTART
    $bin/custom-panel $now
end
echo "開啟設定：custom-panel gui（或從應用程式選單找「KDE Custom Desk」）"
