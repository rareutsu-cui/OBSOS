#!/bin/sh
# install-check の手順3→3bを、同じ待ち時間のままくり返し、止まったら内部を記録する
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"
sed -n "/<<'H'/,/^H\$/p" /check.sh | awk '/page.html/{f="/tmp/page.html";next} /ime.html/{f="/tmp/ime.html";next} /^H$/{f="";next} f{print > f}'
sed -n "/ctl.txt <<'K'/,/^K\$/p" /check.sh | sed '1d;$d' > /tmp/ctl-3b
grep "printf 'wait 6000" /check.sh | sed "s/> .*ctl.txt/> \/tmp\/ctl-3/" > /tmp/mk.sh; sh /tmp/mk.sh
wc -l /tmp/ctl-3 /tmp/ctl-3b /tmp/page.html /tmp/ime.html
one() { # 版 回 手順
  L=/tmp/run.log; cp "/tmp/ctl-$3" /tmp/ctl.txt; s=$(date +%s)
  wine "/app/$1/obsos.exe" --control 'Z:\tmp\ctl.txt' > "$L" 2>&1 & p=$!
  n=0; while kill -0 $p 2>/dev/null && [ $n -lt 70 ]; do sleep 1; n=$((n+1)); done
  if kill -0 $p 2>/dev/null; then
    echo "HANG $1 $2 $3 : $(tail -n 1 "$L" | cut -c1-110)"
    if [ "$(cat /tmp/seen 2>/dev/null | wc -l)" -lt 2 ]; then
      echo x >> /tmp/seen
      echo "--- log"; cut -c1-170 "$L" | tail -n 45; echo "--- cpu"; ps ax -o pid,stat,time,args | grep -E "obsos|wineserver" | grep -v grep | cut -c1-110
      echo "--- procs"; wine winedbg --command "info proc" 2>/dev/null | tr -d '\r' | head -30 | tee /tmp/procs
      w=$(grep obsos.exe /tmp/procs | head -1 | grep -oE '[0-9a-f]{8}' | head -1)
      echo "--- threads $w"
      timeout 120 wine winedbg --command "bt all" "0x$w" 2>/dev/null | tr -d '\r' | cut -c1-190 | grep -E '^(Backtrace|=>|  *[0-9]+ |.*thread)' | head -330
      echo "--- end"
    fi
    wineserver -k; sleep 1
  else wait $p; echo "ok   $1 $2 $3 $(( $(date +%s) - s ))s code $?"; fi
}
i=0; end=$(( $(date +%s) + 1200 ))
while [ "$(date +%s)" -lt $end ]; do
  i=$((i+1)); b=new; [ $((i % 3)) = 0 ] && b=old
  [ $((i % 4)) = 1 ] && rm -rf "$WINEPREFIX/drive_c/users/obsos/.config/obsos"
  one $b $i 3; one $b $i 3b
done
echo "TOTAL $i"
