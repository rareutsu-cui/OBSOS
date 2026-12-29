#!/bin/sh
# 本物のIMEで打ち、ページに入った文字を確かめる
set -u
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" dbus-run-session -- sh "$0"
APP="$WINEPREFIX/drive_c/users/obsos/AppData/Local/Programs/OBSOS-ja"
LOG=/out/obsos.log
shot() { import -window root "/out/$1.png"; }
ctl()  { printf '%s\n' "$1" >> /tmp/ctl.txt; }
fail=0
want() { # 説明 記録の名前 期待する文字(正規表現)
  got=$(grep -F "control eval \"$2:" "$LOG" | tail -1 | sed 's/^[^:]*: control eval "[^:]*://; s/"$//')
  if printf '%s' "$got" | grep -qE "^($3)\$"; then echo "OK   $1: $got"; else echo "NG   $1: 「$got」 期待: $3"; fail=1; fi
}
val()  { ctl "eval '$1:'+document.getElementById(\"a\").value"; ctl "eval '$1 ev:'+log.join(' ')"; ctl 'eval log.length=0'; sleep 2; grep -F "control eval \"$1" "$LOG"; }
clear() { ctl 'eval document.getElementById("a").value=""'; sleep 1; }
cat > /tmp/p.html <<'H'
<!doctype html><html lang="ja"><meta charset="utf-8"><title>IME</title>
<input id="a" style="position:absolute;left:20px;top:20px;width:600px;height:30px">
<script>var log=[];['compositionstart','compositionupdate','compositionend','input','keydown'].forEach(function(n){
addEventListener(n,function(e){log.push(n.replace('composition','c-')+'='+(e.data||e.key||''))},true)})</script></html>
H
openbox &
echo "== バージョン"; wine --version; dpkg-query -W ibus ibus-mozc meltype
wine /setup/OBSOS-ja-setup.exe /S; wineserver -w
start() { # 名前
  LOG=/out/$1.log
  : > /tmp/ctl.txt; ctl 'wait 6000'; ctl 'go file:///Z:/tmp/p.html'; ctl 'wait 4000'; ctl 'click 200 115'
  wine "$APP/obsos.exe" --control 'Z:\tmp\ctl.txt' > "$LOG" 2>&1 &
  sleep 22
  xdotool search --onlyvisible --name 'OBSOS' windowactivate 2>/dev/null; sleep 1
  shot "$1"
  echo "-- $1 の記録"; tail -n 12 "$LOG" | cut -c1-200
}
stop() { ctl quit; sleep 5; wineserver -k; sleep 2; }
stacks() {
  echo "-- 止まっている場所"
  pid=$(wine winedbg --command "info proc" 2>/dev/null | tr -d '\r' | awk "/obsos.exe/{print \$1; exit}" | tr -d '>=')
  echo "pid $pid"
  timeout 90 wine winedbg --command "bt all" "0x$pid" 2>/dev/null | tr -d '\r' | grep -vE '^$' | cut -c1-170 | head -90
}

echo "== A IMEなし(初回起動)"
(unset XMODIFIERS; start A-noime; xdotool type --delay 80 abc; sleep 1; val "A")
stop

echo "== B IBusあり"
ibus-daemon -drx > /out/ibus.log 2>&1; sleep 5
ps ax | grep -i ibus | grep -v grep | cut -c1-120
ibus list-engine 2>/dev/null | grep -iE "mozc|meltype"
ibus engine xkb:us::eng; echo "engine: $(ibus engine)"
start B-ibus
grep -q 'click' "$LOG" || stacks
xdotool type --delay 80 abc; sleep 1; val "B"; clear
for im in $(ibus list-engine 2>/dev/null | sed -n 's/^ *\([^ ]*\) - .*/\1/p' | grep -iE '^(mozc-jp|.*meltype.*)$'); do
  echo "== $im → IBus → Wine → OBSOS-ja"
  ibus engine "$im"; sleep 4
  # Meltypeは初回に案内と設定の画面を開くので、閉じてOBSOSへ戻る
  for w in $(xdotool search --onlyvisible --name '^Meltype'); do xdotool windowclose "$w"; done
  sleep 1; xdotool search --onlyvisible --name 'OBSOS' windowactivate; sleep 1
  ibus engine "$im"; sleep 1; echo "いまのIME: $(ibus engine)"
  xdotool type --delay 120 nihongo; sleep 2; shot "$im-1-typing"; val "$im 入力中"
  xdotool key space; sleep 2; shot "$im-2-convert"; val "$im 変換"
  xdotool key Return; sleep 1; val "$im 確定"; shot "$im-3-commit"
  xdotool type --delay 120 kyouhaiitenkidesu; sleep 2; xdotool key Return; sleep 1; val "$im 続けて確定"
  xdotool type --delay 120 kesu; sleep 1; xdotool key Escape; sleep 1; xdotool key Escape; sleep 1; val "$im 取り消し"
  case $im in mozc-jp) next='日本語きょうはいいてんきです';; *) next='日本語.*(今日|きょう).*';; esac
  want "$im 変換して確定" "$im 確定" '日本語'
  want "$im 変換せずに続けて確定" "$im 続けて確定" "$next"
  want "$im Escで取り消し" "$im 取り消し" "$next"
  clear
done
stop

echo "== D 初回起動 + IBus"
rm -rf "$WINEPREFIX/drive_c/users/obsos/.config/obsos"
ibus engine mozc-jp
start D-first
grep -q 'click at' "$LOG" || stacks
xdotool type --delay 150 kyou; sleep 1; 
xdotool key Return; sleep 2; val "D 変換せず確定"
want "初回起動でも確定できる" "D 変換せず確定" "きょう"
stop

echo "== C 比較: Wine付属のメモ帳にIBusで打つ"
ibus engine mozc-jp; wine notepad & sleep 6
xdotool search --onlyvisible --class notepad windowactivate; sleep 1
xdotool type --delay 120 nihongo; sleep 2; shot C-notepad; wineserver -k; sleep 1

echo "== E Mozkey (Windows版) の登録"
WINEDEBUG=+msctf,+msi timeout 240 wine msiexec /i "Z:$(ls /mozkey/*.msi)" /qn > /out/mozkey.log 2>&1
grep -av MSI_ParseSQL /out/mozkey.log | grep -aE "msctf|RegisterTIP|EnableTip|InputProcessor|InstallLayout|Custom action.*(return|fail)|returned" | cut -c1-200 | head -40
wine reg query 'HKLM\Software\Microsoft\CTF\TIP' /s 2>/dev/null | tr -d '\r' | head -20

echo "== 結果: $([ $fail = 0 ] && echo 合格 || echo 不合格)"
exit $fail
