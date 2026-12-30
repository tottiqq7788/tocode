#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Tocode.app"
mkdir -p "$APP/Contents/MacOS"

FRAMEWORKS=(
  -framework AppKit
  -framework ApplicationServices
  -framework CoreGraphics
  -framework CoreImage
  -framework LocalAuthentication
  -framework Security
  -framework UserNotifications
  -framework ServiceManagement
  -framework Network
  -framework CryptoKit
  -framework IOKit
  -framework CoreAudio
  -lsqlite3
)

# App 与 CLI 各自一个 @main，分两次编译避免入口冲突。
APP_SOURCES=()
CLI_SOURCES=()
for file in Sources/*.swift; do
  base="$(basename "$file")"
  case "$base" in
    TocodeCLI.swift)
      CLI_SOURCES+=("$file")
      ;;
    TocodeApp.swift|AppDelegate.swift|StatusItemController.swift|MenuBuilder.swift|SettingsWindowController.swift|ContentPanel.swift|PanelLook.swift)
      APP_SOURCES+=("$file")
      ;;
    BookmarkNativeHostMain.swift)
      ;;
    TocodeCLIRunner.swift)
      CLI_SOURCES+=("$file")
      ;;
    *)
      APP_SOURCES+=("$file")
      CLI_SOURCES+=("$file")
      ;;
  esac
done

swiftc -O "${APP_SOURCES[@]}" \
  -o "$APP/Contents/MacOS/Tocode" \
  "${FRAMEWORKS[@]}"

mkdir -p build
swiftc -O "${CLI_SOURCES[@]}" \
  -o build/tocode \
  "${FRAMEWORKS[@]}"

swiftc -O -parse-as-library Sources/BookmarkNativeHostMain.swift \
  -o "$APP/Contents/MacOS/tocode-bookmark-host" \
  "${FRAMEWORKS[@]}"
cp "$APP/Contents/MacOS/tocode-bookmark-host" build/tocode-bookmark-host

mkdir -p "$APP/Contents/Resources/Extensions"
rm -rf "$APP/Contents/Resources/Extensions/bookmark-sync"
cp -R Extensions/bookmark-sync "$APP/Contents/Resources/Extensions/bookmark-sync"
cp Extensions/firefox/bookmark-sync@tocode.app.xpi \
  "$APP/Contents/Resources/Extensions/bookmark-sync-firefox.xpi"

cp Resources/Info.plist "$APP/Contents/Info.plist"

# 生成 app 图标（与菜单栏一致的 folder 符号）
mkdir -p "$APP/Contents/Resources"
swiftc -O scripts/render_icon.swift -o build/render_icon -framework AppKit
./build/render_icon build/icon_1024.png

ICONSET="build/AppIcon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
    sips -z "$s" "$s" build/icon_1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    sips -z "$((s * 2))" "$((s * 2))" build/icon_1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# 本地 ad-hoc 构建显式使用稳定 designated requirement。
# 否则默认 DR 会绑定每次变化的 cdhash，重编译后 TCC 会静默拒绝旧的 Apple Events 授权。
codesign --force --deep --sign - \
  --identifier "com.tocode.mac" \
  --requirements '=designated => identifier "com.tocode.mac"' \
  "$APP"

echo "Built $APP"
echo "Built build/tocode"
