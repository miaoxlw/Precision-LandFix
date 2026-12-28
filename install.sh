#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
s=${1:?Usage: bash install.sh /path/to/cstrike}
s=$(realpath "$s")
sha256sum --quiet -c SHA256SUMS
python3 tools/check_game.py
python3 tools/guard.py "$s/bin/server_srv.so"
sm="$s/addons/sourcemod"
test -d "$sm/plugins/disabled" && test -d "$sm/gamedata" || { echo 'Missing SourceMod tree'; exit 1; }
file=precision_landfix.smx
dst="$sm/plugins/disabled/$file"
gd="$sm/gamedata/precision_landfix.games.txt"
cfg="$s/cfg/sourcemod/precision_landfix.cfg"
src="addons/sourcemod/plugins/disabled/$file"
game=addons/sourcemod/gamedata/precision_landfix.games.txt
if [[ -e "$sm/plugins/$file" ]];then echo 'Active copy present. Unload and move it first.';exit 1;fi
for p in "$dst" "$gd" "$cfg";do
 if [[ -L "$p" || ( -e "$p" && ! -f "$p" ) ]];then echo "Unexpected target $p";exit 1;fi
done
if [[ -f "$gd" ]];then cmp "$game" "$gd" || { echo 'Different gamedata, stopping'; exit 1; };fi
if [[ -f "$dst" ]] && ! cmp -s "$src" "$dst";then
 old=$(sha256sum "$dst"|cut -d' ' -f1)
 case "$old" in
  df3983bc0991ac0d5d0319779bf0ccf81bfe3dfe3f7df3e4a0eeab11a7419b8d) version=1.0.0-private-merged ;;
  126e062a519d7585d3ce9f0b92f11a5bc74fca40d4e5480b2034dd46e439815e) version=rc4.1 ;;
  5c9c53499edc619587b450bccbe84d62f1f3d6d101b67079dc870c54924043e0) version=rc3 ;;
  39cc5aaf09de19043cfd351a8955801c205088d7f4e226b8429f364d44330c69) version=rc4 ;;
  *) echo "Unknown binary. No replacement."; exit 1 ;;
 esac
 backup="$sm/data/precision_landfix-$version.smx.bak"
 if [[ ! -e "$backup" ]];then
  (set -C; cat "$dst" > "$backup")
 fi
 cmp "$backup" "$dst"
 echo "$version backup: $backup"
fi
mkdir -p "$s/cfg/sourcemod"
if [[ ! -e "$cfg" ]];then install -m644 cfg/sourcemod/precision_landfix.cfg "$cfg";else echo 'Existing configuration preserved';fi
if [[ ! -e "$gd" ]];then install -m644 "$game" "$gd";fi
tmp=$(mktemp "$dst.XXXXXX")
trap 'rm -f "$tmp"' EXIT
install -m644 "$src" "$tmp"
mv "$tmp" "$dst"
echo 'Installed disabled. Server console: sm plugins load disabled/precision_landfix'
