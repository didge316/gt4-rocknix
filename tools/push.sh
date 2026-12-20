#!/bin/bash
# push.sh — deploy the GT4 port to a ROCKNIX device (Flip 2 / RP5 reference:
# root@192.168.1.145). Run from this repo's tools/ dir: the PortMaster-shape
# launcher, binaries and metadata come from the package root; the disc from the
# source workspace's discs/ if present, else the package's own gt4/gt4.chd.
# Usage: ./push.sh [user@host]
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)     # package root
cd "$ROOT"
HOST="${1:-root@192.168.1.145}"
DST=/storage/roms/ports/gt4

DISC=""
for c in ../../discs/GT4-SCUS-97328-v1.01.chd gt4/gt4.chd; do
  [ -f "$c" ] && DISC="$c" && break
done
[ -n "$DISC" ] || { echo "no disc found (gt4/gt4.chd or the workspace discs/)"; exit 1; }

echo "== rsync payload (binaries + loader + cover)"
rsync -a gt4/gt4r gt4/gt4tool gt4/libopenxr_loader.so.1 cover.png "$HOST:$DST/"

echo "== rsync disc ($(du -h "$DISC" | cut -f1) CHD; -L dereferences symlinks, --partial survives a suspend)"
rsync -aL --partial "$DISC" "$HOST:$DST/gt4.chd"

echo "== launchers (ES top-level + in-port copy) + gamelist merge (idempotent)"
scp -q GT4R.sh "$HOST:$DST/GT4R.sh"
scp -q GT4R.sh "$HOST:/storage/roms/ports/GT4R.sh"
scp -q gameinfo.xml "$HOST:$DST/gameinfo.xml"
ssh "$HOST" "
  chmod +x $DST/gt4r $DST/gt4tool $DST/GT4R.sh /storage/roms/ports/GT4R.sh
  mkdir -p $DST/data
  if [ ! -f $DST/data/config.ini ]; then
    printf '[vr]\nenabled = off\n\n[video]\nfullscreen = on\naspect = 16:9\nmsaa = 2\ndepth_of_field = off\nscenery_sort = on\ncar_reflection_method = triangle\nshowroom_wheels = off\n' > $DST/data/config.ini
    echo 'config.ini seeded'
  fi
  if ! grep -q GT4R.sh /storage/roms/ports/gamelist.xml; then
    cp /storage/roms/ports/gamelist.xml /storage/roms/ports/gamelist.xml.bak-gt4
    python3 - <<'EOF'
import re
gl = open('/storage/roms/ports/gamelist.xml').read()
gi = open('$DST/gameinfo.xml').read()
m = re.search(r'<game>.*?</game>', gi, re.S)
gl = gl.replace('</gameList>', '\n\t' + m.group(0) + '\n</gameList>')
open('/storage/roms/ports/gamelist.xml','w').write(gl)
print('gamelist: merged GT4R entry')
EOF
  else
    echo 'gamelist: GT4R entry already present'
  fi
"

echo "== verify"
ssh "$HOST" "ls -la $DST; grep -c '<game>' /storage/roms/ports/gamelist.xml; df -h /storage | tail -1"
echo PUSH_DONE