#!/bin/bash
# CPU描画で、いろいろな描き方のページと、実際のサイトを開いて落ちないかを見る
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" bash "$0"
bad=0
one() { # one <名前> <アドレス> <待ち時間>
  printf "wait $3\nwheel -900 400 400\nwait 700\nwheel 900 400 400\nwait 700\neval 'T:'+document.title\nwait 400\nshot Z:\\\\tmp\\\\s.bmp\nwait 300\nquit\n" > /tmp/ctl.txt
  timeout -k 5 70 wine /app/obsos.exe --swgl --control 'Z:\tmp\ctl.txt' "$2" > /tmp/run.log 2>&1; r=$?
  if [ $r = 0 ] && grep -aq '^browser: closed' /tmp/run.log; then echo "OK   $1"; else
    bad=1; echo "NG   $1 (code $r)"; tr -d '\r' < /tmp/run.log | grep -aE 'Assertion|blendfunc|panic|Unhandled|unhandled|unknown' | head -4 | cut -c1-200; tr -d '\r' < /tmp/run.log | tail -2 | cut -c1-200; fi
  [ -f /tmp/s.bmp ] && case "$1" in blend-multiply|filters|shapes|text|ja.wikipedia) convert /tmp/s.bmp -resize 700 -colors 64 /tmp/s.png; echo "PNG-BEGIN net-$1.png"; base64 -w 2000 /tmp/s.png; echo PNG-END;; esac
  rm -f /tmp/s.bmp; wineserver -k; sleep 1
}
[ -d /pages ] && for p in /pages/*.html; do one "$(basename "$p" .html)" "file:///Z:$p" 5000; done
one ja.wikipedia https://ja.wikipedia.org/ 15000
one wikipedia-article "https://ja.wikipedia.org/wiki/%E6%97%A5%E6%9C%AC" 18000
one servo https://servo.org/ 12000
one github https://github.com/rareutsu-cui/OBSOS 15000
one mdn https://developer.mozilla.org/ja/docs/Web/CSS/mix-blend-mode 15000
[ $bad = 0 ] && echo "== 結果: 合格" || { echo "== 結果: 不合格"; exit 1; }
