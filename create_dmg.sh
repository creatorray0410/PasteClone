#!/bin/bash
set -e

cd "$(dirname "$0")"

VERSION="${1:-1.0.0}"
APP_NAME="PasteClone"
DMG_NAME="${APP_NAME}-v${VERSION}.dmg"
DMG_TEMP="dmg_temp"

echo "📦 Creating DMG for ${APP_NAME} v${VERSION}..."

# Ensure app is built
if [ ! -f "${APP_NAME}.app/Contents/MacOS/${APP_NAME}" ]; then
    echo "Building app first..."
    bash build.sh
fi

# Clean up
rm -f "${DMG_NAME}"
rm -rf "${DMG_TEMP}"

# Create temp directory with app and Applications symlink
mkdir -p "${DMG_TEMP}"
cp -R "${APP_NAME}.app" "${DMG_TEMP}/"
ln -s /Applications "${DMG_TEMP}/Applications"

# Create a README for the DMG
cat > "${DMG_TEMP}/README.txt" << 'EOF'
PasteClone - Mac 剪贴板管理工具

安装方法：
  将 PasteClone.app 拖拽到 Applications 文件夹即可。

首次使用：
  1. 从 Applications 或 Launchpad 启动 PasteClone
  2. 菜单栏会出现剪贴板图标
  3. 按 Shift+Command+V 打开剪贴板历史面板
  4. 如需完整功能，请在系统设置中授予辅助功能和输入监控权限

快捷键：
  Shift+Command+V  打开/关闭面板
  Command+1~9       快速粘贴
  Esc               关闭面板
  双击卡片           粘贴该项目

更多信息请访问：https://github.com/guanglei/PasteClone
EOF

# Create DMG
hdiutil create -volname "${APP_NAME}" \
    -srcfolder "${DMG_TEMP}" \
    -ov -format UDZO \
    "${DMG_NAME}"

# Clean up temp
rm -rf "${DMG_TEMP}"

echo "✅ DMG created: ${DMG_NAME}"
ls -lh "${DMG_NAME}"
