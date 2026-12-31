#!/bin/bash
# Build the browser version, ready to publish: tools/web/build.sh <godot 4.7.1> <output folder>
# Needs the export templates, and an export_presets.cfg with a "Web" preset (no threads; leaves out tools/*, takes in *.bin). It's git-ignored.
set -e
GODOT=$1; OUT=$2; ROOT=$(cd "$(dirname "$0")/../.." && pwd); mkdir -p "$OUT/raw"; rm -f "$OUT"/data*.wasm
"$GODOT" --headless --path "$ROOT" --export-release "Web" "$OUT/raw/index.html"
SIZE=$(stat -c %s "$OUT/raw/index.pck"); PARTS=$(( (SIZE + 15999999) / 16000000 )); WASM=$(stat -c %s "$OUT/raw/index.wasm"); TAG=$(sha256sum "$OUT/raw/index.pck" | cut -c1-6)          # (each version's parts have names of their own: they can be there before the page that asks for them is)
cp "$OUT/raw/index.js" "$OUT/raw/index.audio.worklet.js" "$OUT/raw/index.audio.position.worklet.js" "$ROOT/tools/web/poster.jpg" "$OUT/"
# (so the game can take a finished song back out of the browser's memory: scripts/sound.gd)
HOOK='static delete(id){GodotAudio.samples.delete(id)}'; grep -qF "$HOOK" "$OUT/index.js" || { echo "the engine's script has changed: no place for daydreamForget"; exit 1; }
sed -i 's/godot_audio_sample_register_stream(streamObjectIdStrPtr,framesPtr[^{]*{/&globalThis.daydreamForget=(id)=>GodotAudio.samples.delete(id);/' "$OUT/index.js"; grep -q daydreamForget "$OUT/index.js"
[ "$OUT/engine.wasm" -nt "$OUT/raw/.engine" ] 2>/dev/null || { gzip -9 -n -c "$OUT/raw/index.wasm" > "$OUT/engine.wasm"; touch "$OUT/raw/.engine"; }
split -n $PARTS -d -a 1 "$OUT/raw/index.pck" "$OUT/data_${TAG}_"; for f in "$OUT"/data_*[0-9]; do mv "$f" "$f.wasm"; done
sed -E "s/(DATA_PARTS = )[0-9]+/\1$PARTS/; s/(DATA_TAG = ')[^']*/\1$TAG/; s/('index.pck': )[0-9]+/\1$SIZE/; s/('index.wasm': )[0-9]+/\1$WASM/" "$ROOT/tools/web/index.html" > "$OUT/index.html"
echo "game data $SIZE bytes in $PARTS part(s), engine $(stat -c %s "$OUT/engine.wasm") bytes"
