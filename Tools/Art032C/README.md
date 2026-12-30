# Oficina isolada de Valdren • 032C

Proposta artística provisória. Trabalhar na raiz do repositório. A bancada usa AppKit, RealityKit e Metal no Intel e exige macOS 15 para as partículas. Não substitui o cliente. Os executáveis de Fase031 não participam deste fluxo. A única entrada de Fase031 é a biblioteca de modelos e animações CC0.

## Abrir a bancada

Executar `bash Scripts/atelier_032c.sh` na raiz. A janela de 1920 × 1080 usa WASD para deslocamento, N para alternar o horário e Esc para fechar. As colisões limitam a faixa de caminhada, a fonte e o braseiro. Não há combate, coleta, diálogos ou interação implementados nesta bancada.

## Reconstrução dos estudos

As etapas escrevem somente os derivados 032C. Usar uma cópia da área de trabalho para novas iterações que precisem conservar os resultados desta revisão. A composição lê as texturas locais por referência absoluta temporária na pasta build/032C. Os USDZ contêm as próprias imagens.

```sh
blender032c=/Applications/Blender.app/Contents/MacOS/Blender
run_blender_032c() {
    local script="$1"
    shift
    "$blender032c" -b --factory-startup -t 6 --python-exit-code 1 -P "Tools/Art032C/$script.py" -- "$@"
}
run_blender_032c cast A B C
run_blender_032c walk
run_blender_032c modules
run_blender_032c objects lanterna eter braseiro fonte bau barril espada escudo broquel casa bosque piso rio margem jardim
run_blender_032c audit
bash Scripts/atelier_032c.sh --capture
```

A etapa cast usa as bases glTF, exclui a pele coberta, associa grupos de pesos às juntas homônimas, transfere rotações em relação ao repouso e compõe a guarda. Os módulos em repouso servem para inspeção. As peças vestidas são exportadas em conjunto. O broquel de B e o escudo de A têm fixação rígida no osso da mão esquerda. A capa ainda segue a coluna sem simulação de tecido. A marcha do estudo A usa a parte inferior de Walk_Carry_Loop, com deslocamento vertical da pelve pela altura da sola mais baixa.

A opção `--capture` gera a série ajustada. As tomadas históricas em importacao foram preservadas antes da intervenção nos materiais. Os testes iniciais do Blender têm sufixos teste, kit ou pose. A avaliação usa os arquivos sem esses sufixos. Os registros de contato usam o formato [quadro, objeto A, objeto B, pares de triângulos] ou [quadro, sole_z_m, altura]. Não confundir contato desejado da mão com perfuração verificada.

## Medição no cliente

```sh
xcodebuild -project Apps/macOS/Aetheryon.xcodeproj -scheme Aetheryon -configuration Release -arch x86_64 -derivedDataPath build/F032C CODE_SIGNING_ALLOWED=NO build
swift test --scratch-path build/032C/Tests --disable-sandbox
bash Scripts/benchmark_032c.sh
python3 Tools/Art032C/bench.py
```

O script recusa sobrescrever as imagens já existentes da série isolada. Reproduzir em uma cópia limpa. Os controles de exclusão só entram em vigor com --verify-scene e a variável AETH_PROBE. A rota segue usando o Guardião anterior e a cena histórica para manter comparabilidade. A bancada não fornece evidência de taxa de quadros desse percurso.

Para conferir o pacote da revisão a partir da raiz, executar `python3 Tools/Art032C/verify.py --bench` e `(cd Documentation/Captures/F032C && node ../../../Tools/Art032C/gallery-test.js)`. O segundo comando verifica os caminhos gerados pelo script da galeria em um DOM simulado.
