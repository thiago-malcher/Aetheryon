#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
dir="$PWD/Documentation/Captures/F032C/bench/isolado"
mkdir -p "$dir"
app=build/F032C/Build/Products/Release/Aetheryon.app/Contents/MacOS/Aetheryon
if [ "$#" -eq 0 ]; then
    set -- baseline hero pose foliage lights water buildings materials reload shadows repeat
fi
for mode in "$@"; do
    case "$mode" in
        baseline|hero|pose|foliage|lights|water|buildings|materials|reload|repeat) args=(--probe-default) ;;
        shadows) args=(--no-shadows) ;;
        *) exit 2 ;;
    esac
    if pgrep -x Aetheryon >/dev/null; then echo 'Outra instância ativa'; exit 1; fi
    if [ -e "$dir/$mode.png" ]; then echo "A captura $mode já existe"; exit 1; fi
    echo "$mode $(date)"
    AETH_PROBE="$mode" "$app" -ApplePersistenceIgnoreState YES --verify-scene "$dir/$mode.png" "${args[@]}" > "$dir/$mode.log" 2>&1
    grep APP_VERIFY "$dir/$mode.log"
    sips -g pixelWidth -g pixelHeight "$dir/$mode.png" | grep -q 'pixelWidth: 1920$'
    sips -g pixelHeight "$dir/$mode.png" | grep -q 'pixelHeight: 1080$'
done
