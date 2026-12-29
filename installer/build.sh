#!/bin/sh
# 使い方: installer/build.sh <obsos.exeのあるフォルダー> <版番号> <出力するexe>
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
app=$(cd "$1" && pwd)
out=$(realpath -m "$3"); mkdir -p "$(dirname "$out")"
ico=$(mktemp -d)/obsos.ico
convert "$here/assets/icons/obsos-16.png" "$here/assets/icons/obsos-32.png" \
  "$here/assets/icons/obsos-64.png" "$here/assets/icons/obsos-256.png" "$ico"
makensis -V2 -INPUTCHARSET UTF8 -DAPPDIR="$app" -DVERSION="$2" -DICON="$ico" -DOUT="$out" "$here/installer/obsos-ja.nsi"
ls -l "$out"
