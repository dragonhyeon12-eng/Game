#!/usr/bin/env bash
# Stamp the game page with a web build's index.pck size and data part count, and check nothing else got touched.
#   tools/web/stamp_page.sh <page.html> <build out dir with data*.wasm>
set -euo pipefail
page=$1; out=$2
size=$(cat "$out"/data*.wasm | wc -c)
parts=$(ls "$out"/data*.wasm | wc -l)
sed -i -E "s/(fileSizes: \{ 'index.pck': )[0-9]+/\1$size/; s/(const DATA_PARTS = )[0-9]+/\1$parts/" "$page"
grep -q "'index.pck': \['data.wasm', 'application/octet-stream'\]" "$page" || { echo "stamp_page: the file map line is damaged" >&2; exit 1; }
grep -q "fileSizes: { 'index.pck': $size," "$page" || { echo "stamp_page: size not stamped" >&2; exit 1; }
grep -q "const DATA_PARTS = $parts;" "$page" || { echo "stamp_page: part count not stamped" >&2; exit 1; }
echo "stamped $page: index.pck $size bytes in $parts parts"
