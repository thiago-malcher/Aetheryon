#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT_DIR/build"
echo "==> Compilando e executando probe mínimo de RealityKit + Metal (x86_64)..."
swiftc -target x86_64-apple-macosx14.0 \
  -framework AppKit \
  -framework Metal \
  -framework RealityKit \
  -framework QuartzCore \
  "$ROOT_DIR/Tools/RealityKitProbe/main.swift" \
  -o "$ROOT_DIR/build/rk_probe"

"$ROOT_DIR/build/rk_probe"
