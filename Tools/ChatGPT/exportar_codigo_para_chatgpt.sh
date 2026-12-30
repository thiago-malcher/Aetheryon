#!/bin/bash
set -euo pipefail
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
OUT="$HOME/Desktop/Aetheryon_Codigo_$(date +%Y%m%d_%H%M%S).zip"
cd "$ROOT"
python3 - "$OUT" <<'PY'
import pathlib, subprocess, zipfile, sys, re
root=pathlib.Path.cwd()
out=pathlib.Path(sys.argv[1])
ext={'.swift','.metal','.h','.c','.cpp','.mm','.py','.sh','.pbxproj','.xcconfig','.plist','.entitlements','.md','.usda'}
roots={'Apps','Engine','Tools','Tests','Scripts','Documentation','Server'}
top={'Package.swift','Package.resolved','AGENTS.md','README.md','GDD.md','ARCHITECTURE.md','ART_DIRECTION.md','LORE.md','ROADMAP.md','PROTOCOL.md','DECISIONS.md','ASSET_MANIFEST.md','THIRD_PARTY_NOTICES.md','CHANGELOG.md','PROGRESS.md'}
files=subprocess.check_output(['git','ls-files','-z']).split(b'\0')
count=0
with zipfile.ZipFile(out,'x',zipfile.ZIP_DEFLATED) as z:
    for raw in files:
        if not raw: continue
        rel=pathlib.Path(raw.decode('utf-8','surrogateescape'))
        if rel.is_absolute() or '..' in rel.parts: continue
        if rel.as_posix() not in top and (rel.parts[0] not in roots or rel.suffix.lower() not in ext): continue
        if any(p.startswith('.') or p.lower() in {'assets','resources','build','deriveddata','node_modules','xcuserdata','screenshots','captures','secrets','credentials','private'} for p in rel.parts): continue
        if re.search(r'(^|[._-])(secret|secrets|credential|credentials|token|apikey|api_key|password|private)([._-]|$)',rel.name,re.I): continue
        p=root/rel
        if not p.is_file() or p.is_symlink() or not p.resolve().is_relative_to(root.resolve()): continue
        if p.stat().st_size>3_000_000: continue
        data=p.read_bytes()
        if b'\0' in data: continue
        # Heurística de redução de risco; revisão humana ainda necessária.
        if re.search(rb'-----BEGIN [A-Z ]*PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9_-]{20,}|AKIA[A-Z0-9]{16}',data): continue
        z.writestr(rel.as_posix(),data)
        count+=1
    if not count: raise RuntimeError('Nenhum arquivo de código encontrado')
    rev=subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip()
    z.writestr('SNAPSHOT_INFO.txt',f'HEAD: {rev}\nArquivos textuais selecionados da cópia de trabalho rastreada: {count}\nSem histórico Git, modelos, texturas ou builds.\n')
with zipfile.ZipFile(out) as z:
    assert z.testzip() is None
print(f'ZIP criado: {out}\nArquivos selecionados: {count}\nRevise o conteúdo antes de anexar ao ChatGPT.')
PY
open -R "$OUT"
