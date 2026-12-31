#!/bin/bash
# 調査: Mac内蔵の日本語入力が、手本のアプリ(TextEdit)とOBSOSで効くかを比べる
app=$1; out=/tmp/out; mkdir -p $out; here=$(dirname "$0")
key() { osascript -e "tell application \"System Events\" to $1" 2>&1 | head -2; }
# n i h o n g o
type() { for k in 45 34 4 31 45 5 31; do key "key code $k"; sleep 0.25; done; }
defaults write -g AppleLanguages -array ja-JP en-US
swiftc -o /tmp/ime $here/ime.swift 2>&1 | tail -3
echo "== TextEdit"
open -a TextEdit; sleep 4; key 'keystroke "n" using command down'; sleep 2
/tmp/ime | grep -E "enable|select|now"; sleep 3
key 'get name of first process whose frontmost is true'
type; sleep 2; screencapture -x $out/1-textedit.png
key 'key code 49'; sleep 2; key 'key code 36'; sleep 1; screencapture -x $out/2-textedit.png
osascript -e 'tell application "TextEdit" to get text of document 1' 2>&1
osascript -e 'tell application "TextEdit" to quit saving no' 2>&1; sleep 2
for how in open bare; do
  echo "== OBSOS ($how)"
  cat > /tmp/ctl.txt <<'K'
wait 6000
go data:text/html,<title>I</title><input id=a style="position:absolute;left:20px;top:20px;width:300px;height:30px">
wait 1500
click 60 115
wait 26000
eval "M4:"+document.getElementById("a").value
wait 9000
quit
K
  if [ $how = open ]; then open -n "$app" --stdout $out/$how.log --stderr $out/$how.log --args --control /tmp/ctl.txt
  else "$app/Contents/MacOS/obsos" --control /tmp/ctl.txt > $out/$how.log 2>&1 & fi
  sleep 10; key 'set frontmost of process "obsos" to true'; sleep 1
  /tmp/ime | grep now; sleep 2
  key 'get name of first process whose frontmost is true'
  type; sleep 1; screencapture -x $out/3-$how.png
  key 'key code 49'; sleep 2; screencapture -x $out/4-$how.png; key 'key code 36'
  sleep 22; grep -E '"M4:|ime|IME' $out/$how.log | head; sleep 6
done
