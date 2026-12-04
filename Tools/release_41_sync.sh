#!/bin/bash
set -euo pipefail

ROOT="/Users/joyren/Antigravity/03-技术与开发项目/Random APP/Random"
SSH_KEY="/Users/joyren/.ssh/renqiaoyi_root_ed25519"
REMOTE="root@43.139.116.30:/var/www/random-site"

cd "$ROOT"

echo "── 1/5 推送 main 分支到 GitHub（自动触发 Windows Tauri 2 云端构建） ──"
git push origin main

echo "── 2/5 更新 GitHub 仓库简介、官网与 Topics ──"
gh repo edit RenJoyStars/Random \
  --description "中学一线老师写的开源课堂点名器 · 支持 macOS / Windows 双端桌面应用与全平台离线网页版，导入自己的花名册即可磁带卡座点名、拓展屏投屏、Mini 悬浮球、随机分组与 12 合 1 课堂小工具，纯本地零联网" \
  --homepage "https://renqiaoyi.cn/random/" \
  --add-topic windows --add-topic tauri --add-topic pwa

echo "── 3/5 打包 macOS Universal DMG 并上传到网站源站 ──"
rm -f dist/Random-4.1-Universal.dmg
python3 Tools/make_dmg.py --app dist/Random.app --out dist/Random-4.1-Universal.dmg
scp -i "$SSH_KEY" dist/Random-4.1-Universal.dmg "$REMOTE/Random-4.1-Universal.dmg"
echo "  ✅ macOS 通用版 DMG 已同步到源站"

echo "── 4/5 等待 GitHub Actions 完成 Windows 构建并下载成品 ──"
sleep 5
RUN_ID="$(gh run list --workflow=build-windows.yml --branch=main --limit 1 --json databaseId --jq '.[0].databaseId')"
echo "  正在监听 Actions Run #$RUN_ID ..."
gh run watch "$RUN_ID" --exit-status

rm -rf dist/win-build
mkdir -p dist/win-build
gh run download "$RUN_ID" -n Random-4.1-Windows-x64 -D dist/win-build

echo "── 5/5 上传 Windows 成品到网站源站并更新 GitHub Release v4.1 ──"
scp -i "$SSH_KEY" dist/win-build/Random-4.1-Windows-x64-Portable.exe "$REMOTE/Random-4.1-Windows-x64-Portable.exe"
if [ -f dist/win-build/Random-4.1-Windows-x64-Setup.exe ]; then
  scp -i "$SSH_KEY" dist/win-build/Random-4.1-Windows-x64-Setup.exe "$REMOTE/Random-4.1-Windows-x64-Setup.exe"
fi
gh release upload v4.1 \
  dist/Random-4.1-Universal.dmg \
  dist/win-build/Random-4.1-Windows-x64-Portable.exe \
  dist/win-build/Random-4.1-Windows-x64-Setup.exe \
  website/Random-4.1-Offline.html \
  --clobber

echo "全部双端构建、GitHub Release 与网站 CDN 源站同步完成！"
