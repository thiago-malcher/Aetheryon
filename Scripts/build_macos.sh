#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
echo "==> Compilando Aetheryon.app (Release, Intel x86_64) via Xcode..."
xcodebuild \
  -project "$ROOT_DIR/Apps/macOS/Aetheryon.xcodeproj" \
  -scheme Aetheryon \
  -configuration Release \
  -arch x86_64 \
  -derivedDataPath "$ROOT_DIR/build/DerivedData" \
  build

APP_PATH="$ROOT_DIR/build/DerivedData/Build/Products/Release/Aetheryon.app"
echo "==> Aplicativo gerado em: $APP_PATH"
file "$APP_PATH/Contents/MacOS/Aetheryon"
