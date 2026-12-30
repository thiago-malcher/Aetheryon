#!/bin/bash
# Execute com a janela do jogo em primeiro plano e sem outra instância aberta.
set -eu
cd "$(dirname "$0")/.."
app=build/F032BFinal/Build/Products/Release/Aetheryon.app/Contents/MacOS/Aetheryon
out="$PWD/build/032b-$(date +%Y%m%d-%H%M%S)"
mkdir "$out"
run_benchmark() {
    local name="$1"
    shift
    /usr/bin/time -l "$app" -ApplePersistenceIgnoreState YES --verify-scene "$out/$name.png" "$@" > "$out/$name.log" 2>&1
    grep -E '^(LOD1_ACTIVE|APP_VERIFY_V2|UPDATE_MS)' "$out/$name.log"
    sips -g pixelWidth -g pixelHeight "$out/$name.png" | grep -q 'pixelWidth: 1920$'
    sips -g pixelHeight "$out/$name.png" | grep -q 'pixelHeight: 1080$'
    awk '/^FPS_SAMPLE /{if (!n || $2<lo) lo=$2; if ($2>hi) hi=$2; n++}
         END {print n,"janelas",lo,"a",hi; if (n<25) exit 1}' "$out/$name.log"
}
run_benchmark final
run_benchmark sem-sombras --no-shadows
run_benchmark anterior-culling --legacy-culling
echo "$out"
