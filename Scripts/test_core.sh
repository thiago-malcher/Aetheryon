#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
echo "==> Executando testes automatizados do Core e World (SwiftPM)..."
swift test --package-path "$ROOT_DIR"
