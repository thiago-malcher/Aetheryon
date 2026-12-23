#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT_DIR/build"
echo "==> Compilando e executando Tools/AssetBaker (texturas PBR + modelos USDA)..."
swiftc -O -target x86_64-apple-macosx14.0 \
  -framework CoreGraphics \
  -framework ImageIO \
  -framework UniformTypeIdentifiers \
  "$ROOT_DIR/Tools/AssetBaker/main.swift" \
  -o "$ROOT_DIR/build/aetheryon_asset_baker"

"$ROOT_DIR/build/aetheryon_asset_baker"
