#!/bin/sh
# Macで窓が開き、日本語の画面が動くかを確かめる
app=$1/Contents/MacOS/obsos; out=/tmp/out; mkdir -p $out; bad=0
t() { n=$1; shift; if "$@"; then echo "OK   $n"; else echo "NG   $n"; bad=1; fi; }
defaults write -g AppleLanguages -array ja-JP en-US
cat > /tmp/ctl.txt <<'K'
wait 8000
eval 'M1:'+document.title
shot /tmp/out/1-welcome.bmp
go data:text/html,<meta charset=utf-8><title>T</title><input id=a style="position:absolute;left:20px;top:20px;width:300px">
wait 2000
eval document.getElementById('a').focus()
wait 500
preedit にほんご
wait 500
commit 日本語
wait 500
eval 'M2:'+document.getElementById('a').value
go obsos://settings
wait 3000
shot /tmp/out/2-settings.bmp
key f alt
wait 1500
shot /tmp/out/4-menu.bmp
key esc
wait 9000
quit
K
"$app" --control /tmp/ctl.txt > $out/run.log 2>&1 & pid=$!
sleep 14; screencapture -x $out/3-screen.png
( sleep 60; kill -9 $pid 2>/dev/null ) & k=$!
sleep 9
a=$(ps -o cputime= -p $pid); sleep 5; b=$(ps -o cputime= -p $pid); echo "idle cpu time: $a -> $b (5 s)"
wait $pid; code=$?; kill $k 2>/dev/null
tail -80 $out/run.log | cut -c1-240
for f in $out/*.bmp; do [ -f "$f" ] && sips -s format png "$f" --out "${f%.bmp}.png" >/dev/null; done
t "自分で終了できる(終了コード $code)" [ $code = 0 ]
t "最初の画面が描かれる" grep -q 'frame 1 presented' $out/run.log
t "画面が日本語になる" grep -q 'M1:OBSOSへようこそ' $out/run.log
t "日本語フォントが見つかる" grep -q 'japanese ui font' $out/run.log
t "変換を確定できる(模擬)" grep -q 'M2:日本語"' $out/run.log
# ここから先は調査用(合否に入れない)。本物の日本語入力を打てるかを見る
echo "== 調査: Macの日本語入力"
sqlite3 "$HOME/Library/Application Support/com.apple.TCC/TCC.db" "select service,client,auth_value from access" 2>&1 | head -20
printf 'wait 6000\ngo data:text/html,<title>I</title><input id=a style="position:absolute;left:20px;top:20px;width:300px" autofocus>\nwait 1500\nclick 60 118\nwait 12000\neval "M3:"+document.getElementById("a").value\nwait 500\nshot /tmp/out/5-ime.bmp\nwait 20000\nquit\n' > /tmp/ctl.txt
"$app" --control /tmp/ctl.txt > $out/ime.log 2>&1 & pid=$!
sleep 11
osascript -e 'tell application "System Events" to keystroke "abc"' 2>&1 | head -3
sleep 11
grep 'M3:' $out/ime.log | tail -1
echo "== 調査: 標準メニューの終了"
osascript -e 'tell application "OBSOS-ja" to quit' 2>&1 | head -3; sleep 4
kill -0 $pid 2>/dev/null && { echo "まだ動いている"; kill -9 $pid; } || echo "終了した"
tail -4 $out/ime.log | cut -c1-200
[ -f $out/5-ime.bmp ] && sips -s format png $out/5-ime.bmp --out $out/5-ime.png >/dev/null

[ $bad = 0 ] && echo "== 結果: 合格" || { echo "== 結果: 不合格"; exit 1; }
