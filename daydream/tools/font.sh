#!/bin/bash
# The game's font: Gowun Dodum (OFL, fonts/OFL.txt), cut down to the letters scripts/words.gd uses. usage: font.sh GowunDodum-Regular.ttf [python]
cd "$(dirname "$0")/.."; P=${2:-python3}
$P - "$1" <<'PY'
import sys, subprocess
t = set(open('scripts/words.gd', encoding='utf8').read()) | {chr(c) for c in range(32, 127)} | set('·•—…’“”≡')
subprocess.run([sys.executable, '-m', 'fontTools.subset', sys.argv[1], '--text=' + ''.join(sorted(c for c in t if c.isprintable())), '--output-file=fonts/dream.ttf', '--layout-features=*', '--no-hinting'], check=True)
PY
ls -la fonts/dream.ttf
