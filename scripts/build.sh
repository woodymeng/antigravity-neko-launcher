#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MASCOT="${1:-neon}"
MASCOT="$(echo "$MASCOT" | tr '[:upper:]' '[:lower:]')"

case "$MASCOT" in
  neon|carbon|hydrogen) ;;
  *)
    echo "ERROR: Unknown mascot '$MASCOT'. Choose one of: neon, carbon, hydrogen" >&2
    exit 1
    ;;
esac

DIST_DIR="$ROOT_DIR/dist"

VERSION="${VERSION:-1.0.0}"
[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+){2}$ ]] || { echo "Invalid version" >&2; exit 1; }
mkdir -p "$DIST_DIR"
BUILD_DIR="$(mktemp -d "$DIST_DIR/.build.XXXXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT
APP_BUNDLE="$BUILD_DIR/Antigravity Studio.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"
RES_DIR="$APP_BUNDLE/Contents/Resources"
mkdir -p "$MACOS_DIR" "$RES_DIR/splash" "$RES_DIR/videos" "$RES_DIR/audio"

echo "[1/5] Compiling universal Swift v$VERSION hybrid launcher..."
for arch in arm64 x86_64; do
  swiftc -O -target "${arch}-apple-macosx13.0" \
    -framework AppKit \
    -framework WebKit \
    -framework AVFoundation \
    -framework CoreGraphics \
    -framework QuartzCore \
    "$ROOT_DIR/src/main.swift" \
    -o "$BUILD_DIR/$arch"
done
lipo -create "$BUILD_DIR/arm64" "$BUILD_DIR/x86_64" -output "$MACOS_DIR/AntigravityNekoLauncher"

echo "[2/5] Copying widescreen splash stage & trio/video/audio assets..."
cp -f "$ROOT_DIR/src/splash/index.html" "$RES_DIR/splash/index.html"

for ext in png jpg jpeg webp; do
  if [[ -f "$ROOT_DIR/assets/trio.$ext" ]]; then
    cp -f "$ROOT_DIR/assets/trio.$ext" "$RES_DIR/trio.$ext"
    echo "      -> Found 16:9 trio fallback visual: assets/trio.$ext"
    break
  fi
done

if [[ -d "$ROOT_DIR/assets/videos" ]] && [[ -n "$(ls -A "$ROOT_DIR/assets/videos" 2>/dev/null)" ]]; then
  cp -R "$ROOT_DIR/assets/videos/." "$RES_DIR/videos/"
fi
if [[ -d "$ROOT_DIR/assets/audio" ]] && [[ -n "$(ls -A "$ROOT_DIR/assets/audio" 2>/dev/null)" ]]; then
  cp -R "$ROOT_DIR/assets/audio/." "$RES_DIR/audio/"
fi

echo "[3/5] Building macOS squircle icons (.icns) for Neon, Carbon, Hydrogen..."
for m in neon carbon hydrogen; do
  src_img=""
  for ext in png jpg jpeg webp; do
    if [[ -f "$ROOT_DIR/assets/${m}.${ext}" ]]; then
      src_img="$ROOT_DIR/assets/${m}.${ext}"
      break
    fi
  done
  if [[ -z "$src_img" ]]; then
    echo "ERROR: Missing asset for mascot '$m' in $ROOT_DIR/assets/" >&2
    exit 1
  fi
  swift "$ROOT_DIR/scripts/make_squircle_icon.swift" "$src_img" "$RES_DIR/${m}.icns"
done

echo "[4/5] Applying active Dock mascot: $MASCOT..."
cp -f "$RES_DIR/${MASCOT}.icns" "$RES_DIR/AppIcon.icns"
printf '%s\n' "$MASCOT" > "$RES_DIR/mascot.txt"

echo "[5/5] Writing Info.plist & ad-hoc signing launcher bundle..."
cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>Antigravity Studio</string>
  <key>CFBundleDisplayName</key>
  <string>Antigravity Studio</string>
  <key>CFBundleIdentifier</key>
  <string>com.github.antigravity-neko-launcher</string>
  <key>CFBundleVersion</key>
  <string>$VERSION</string>
  <key>CFBundleShortVersionString</key>
  <string>$VERSION</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleExecutable</key>
  <string>AntigravityNekoLauncher</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

plutil -lint "$APP_BUNDLE/Contents/Info.plist" >/dev/null
codesign --force --sign - "$APP_BUNDLE"
codesign --verify --strict "$APP_BUNDLE"
rm -rf "$DIST_DIR/Antigravity Studio.app"
mv "$APP_BUNDLE" "$DIST_DIR/"
echo "Done! Built v$VERSION: $DIST_DIR/Antigravity Studio.app (mascot: $MASCOT)"
