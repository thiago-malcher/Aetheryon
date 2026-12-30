#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/032C Documentation/Captures/F032C/realitykit
swiftc -swift-version 6 -module-cache-path build/032C/ModuleCache -target x86_64-apple-macosx15.0 Tools/Art032C/Atelier.swift -o build/032C/Atelier
case "${1:-}" in
    --capture) shift ;;
    "") set -- --play ;;
    *) echo "Use --capture ou execute sem argumentos."; exit 2 ;;
esac
exec build/032C/Atelier -ApplePersistenceIgnoreState YES "$@"
