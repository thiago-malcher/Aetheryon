#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BLENDER="/Applications/Blender.app/Contents/MacOS/Blender"

if [[ ! -x "$BLENDER" ]]; then
  echo "ERRO: Blender 4.5 LTS não encontrado em $BLENDER" >&2
  exit 1
fi

echo "==> [1/4] Gerando texturas PBR (512 / 1024 / 2048)..."
"$ROOT_DIR/Scripts/bake_assets.sh"

echo "==> [2/4] Blender 4.5 LTS: Arquitetura e props modulares de Valdren..."
"$BLENDER" --background --python "$ROOT_DIR/Tools/Blender/generate_valdren_architecture.py"

echo "==> [3/4] Blender 4.5 LTS: Guardião rigged, armas separáveis e 5 classes futuras..."
"$BLENDER" --background --python "$ROOT_DIR/Tools/Blender/generate_guardian_and_classes.py"

echo "==> [4/4] Blender 4.5 LTS: Ambientes naturais e 5 criaturas originais..."
"$BLENDER" --background --python "$ROOT_DIR/Tools/Blender/generate_nature_and_creatures.py"

echo "==> Pipeline Blender 4.5 LTS concluído com sucesso!"
