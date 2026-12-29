#!/bin/sh
# 何もしていないときのCPU負荷を、スレッドごとに測る
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"
ticks() { for t in /proc/[0-9]*/task/[0-9]*; do [ -r $t/stat ] && echo "$(echo $t | cut -d/ -f3,5) $(sed 's/.*) //' $t/stat | awk '{print $12, $13}') $(tr ' ' _ < $t/comm)"; done 2>/dev/null; }
for url in obsos://newtab file:///Z:/tmp/none.html; do
  echo '<p>a' > /tmp/none.html
  wine /app/obsos.exe --swgl $url > /tmp/run.log 2>&1 &
  sleep 30
  ticks > /tmp/a; sleep 10; ticks > /tmp/b
  echo "== $url (10秒間。単位は1コアに対する%)"
  awk 'NR==FNR{u[$1]=$2;s[$1]=$3;next}{du=$2-u[$1];ds=$3-s[$1];if(du+ds>4)printf "%6.1f%% user %.1f sys %.1f %s %s\n",(du+ds)/10,du/10,ds/10,$1,$4}' /tmp/a /tmp/b | sort -rn | head -14
  for p in $(pgrep -f 'obsos.exe' | head -3); do echo "pid $p $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-60)"; done
  wineserver -k; sleep 2
done
echo "== 呼び出しの回数(3秒間)"
( WINEDEBUG=+message,+tid wine /app/obsos.exe --swgl obsos://newtab > /tmp/m.log 2>&1 & ) ; sleep 25
a=$(wc -l < /tmp/m.log); sleep 3; b=$(wc -l < /tmp/m.log); echo "message lines $((b-a))"
tail -n +$a /tmp/m.log | sed 's/0x[0-9a-fA-F]*//g; s/[0-9A-F]\{8,\}//g' | cut -c1-110 | sort | uniq -c | sort -rn | head -25
wineserver -k
