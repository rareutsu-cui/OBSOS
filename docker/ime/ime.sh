#!/bin/sh
# 本物のIMEで打ち、ページに入った文字を確かめる
set -u
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" dbus-run-session -- sh "$0"
APP="$WINEPREFIX/drive_c/users/obsos/AppData/Local/Programs/OBSOS-ja"
LOG=/out/obsos.log
shot() { import -window root "/out/$1.png"; }
ctl()  { printf '%s\n' "$1" >> /tmp/ctl.txt; }
val()  { ctl "eval '$1:'+document.getElementById(\"a\").value"; ctl "eval '$1 ev:'+log.join(' ')"; ctl 'eval log.length=0'; sleep 2; grep -F "control eval \"$1" "$LOG"; }
clear() { ctl 'eval document.getElementById("a").value=""'; sleep 1; }
cat > /tmp/p.html <<'H'
<!doctype html><html lang="ja"><meta charset="utf-8"><title>IME</title>
<input id="a" style="position:absolute;left:20px;top:20px;width:600px;height:30px">
<script>var log=[];['compositionstart','compositionupdate','compositionend','input','keydown'].forEach(function(n){
addEventListener(n,function(e){log.push(n.replace('composition','c-')+'='+(e.data||e.key||''))},true)})</script></html>
H
openbox & 
fcitx5 -d --verbose=default=3 > /out/fcitx.log 2>&1; sleep 4
echo "== バージョン"; wine --version; dpkg-query -W fcitx5 fcitx5-mozc meltype
wine /setup/OBSOS-ja-setup.exe /S; wineserver -w
start() {
  : > /tmp/ctl.txt; ctl 'wait 6000'; ctl 'go file:///Z:/tmp/p.html'; ctl 'wait 4000'; ctl 'click 200 115'
  wine "$APP/obsos.exe" --control 'Z:\tmp\ctl.txt' > "$LOG" 2>&1 &
  sleep 22
  xdotool search --onlyvisible --name 'OBSOS' windowactivate 2>/dev/null; sleep 1
}
start; shot 0-ready
xdotool type --delay 80 abc; sleep 1; val "英字"; clear
for im in mozc meltype; do
  echo "== $im (Linux版) → Wine → OBSOS-ja"
  fcitx5-remote -s $im; sleep 2; echo "いまのIME: $(fcitx5-remote -n)"
  xdotool type --delay 120 nihongo; sleep 2; shot "$im-1-typing"; val "$im 入力中"
  xdotool key space; sleep 2; shot "$im-2-convert"; val "$im 変換"
  xdotool key Return; sleep 1; val "$im 確定"; shot "$im-3-commit"
  xdotool type --delay 120 kyouhaiitenkidesu; sleep 2; xdotool key Return; sleep 1; val "$im 続けて確定"
  xdotool type --delay 120 kesu; sleep 1; xdotool key Escape; sleep 1; xdotool key Escape; sleep 1; val "$im 取り消し"
  clear
done
ctl quit; sleep 5; wineserver -k; fcitx5-remote -e; sleep 1

echo "== Mozkey (Windows版) をWineに入れる"
ls -l /mozkey
msi=$(ls /mozkey/*.msi 2>/dev/null | head -1); exe=$(ls /mozkey/*.exe 2>/dev/null | head -1)
if [ -n "$msi" ]; then timeout 240 wine msiexec /i "Z:$msi" /qn /l*v 'Z:\out\mozkey-msi.log'; else timeout 240 wine "$exe" /S /quiet; fi
echo "終了コード $?"; timeout 60 wineserver -w
find "$WINEPREFIX/drive_c" -ipath '*moz[kc]*' -type f 2>/dev/null | head -40
echo "-- TSFの登録"; wine reg query 'HKLM\Software\Microsoft\CTF\TIP' /s 2>/dev/null | tr -d '\r' | head -40
unset XMODIFIERS
start; shot mozkey-0
ps ax | grep -i moz | grep -v grep | head
xdotool type --delay 120 nihongo; sleep 3; shot mozkey-1; val "Mozkey 入力中"
xdotool key space; sleep 1; xdotool key Return; sleep 1; val "Mozkey 確定"
ctl quit; sleep 4; wineserver -k
