#!/bin/bash
# 人の操作に近い動き(マウスの移動、メニューから通信セーブ、画像を押す)をくり返す
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" bash "$0"
bad=0
gen() {
  echo 'wait 4000'
  for r in 1 2 3; do
    for y in 130 200 270 340 410 480 550 620; do for x in 60 240 420 600 780 960; do echo "move $x $y"; done; done
    [ $r = 1 ] && { echo 'key f alt'; echo 'wait 700'; echo 'shot Z:\tmp\m.bmp'; echo 'key f alt'; echo 'wait 300'; echo "$1"; echo 'wait 6000'; }
    echo 'wheel -700 500 400'; echo 'wait 500'; echo 'click 130 500'; echo 'wait 1500'
  done
  echo "eval 'T:'+document.title+'|'+document.querySelectorAll('img[data-obsos-saver]').length"; echo 'wait 500'; echo 'shot Z:\tmp\s.bmp'; echo 'wait 300'; echo quit
}
one() { # 名前 アドレス 開始時の通信セーブ
  c=$(ls -d "$WINEPREFIX"/drive_c/users/*/.config/obsos 2>/dev/null | head -1)
  gen "${3:-wait 1}" > /tmp/ctl.txt
  s=$(date +%s); timeout -k 5 120 wine /app/obsos.exe --swgl --control 'Z:\tmp\ctl.txt' "$2" > /tmp/run.log 2>&1; r=$?; e=$(( $(date +%s) - s ))
  if [ $r = 0 ] && grep -aq '^browser: closed' /tmp/run.log; then echo "OK   $1 (${e}s) $(grep -a 'eval "T:' /tmp/run.log | tail -1 | tr -d '\r' | cut -c1-90)"; else bad=1; echo "NG   $1 (code $r, ${e}s)"; tr -d '\r' < /tmp/run.log | grep -av 'control' | tail -12 | cut -c1-220; fi
  for n in m s; do [ -f /tmp/$n.bmp ] && { convert /tmp/$n.bmp -resize 700 -colors 64 /tmp/s.png; echo "PNG-BEGIN use-$1-$n.png"; base64 -w 2000 /tmp/s.png; echo PNG-END; rm -f /tmp/$n.bmp; }; done
  wineserver -k; sleep 1
}
W=https://ja.wikipedia.org/
one plain $W
one plain2 $W
# 通信セーブをオンにした設定で開く
j=$(ls "$WINEPREFIX"/drive_c/users/*/.config/obsos/default/*.json 2>/dev/null | xargs grep -l '"data_saver"' | head -1); echo "settings: $j"
[ -n "$j" ] && sed -i 's/"data_saver":false/"data_saver":true/; s/"data_saver": false/"data_saver": true/' "$j"
one saver $W
one saver2 $W
one saver-commons "https://commons.wikimedia.org/wiki/Main_Page"
one saver-article "https://ja.wikipedia.org/wiki/%E5%A7%AB%E8%B7%AF%E5%9F%8E"
[ $bad = 0 ] && echo "== 結果: 合格" || { echo "== 結果: 不合格"; exit 1; }
