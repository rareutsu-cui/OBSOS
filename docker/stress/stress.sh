#!/bin/sh
# 起動して最初の「ようこそ」を開くところをくり返し、異常終了したら、落ちた部品(DLL)を特定する
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"
wine reg add 'HKLM\Software\Microsoft\Windows NT\CurrentVersion\AeDebug' /v Auto /t REG_SZ /d 0 /f >/dev/null 2>&1
wine reg add 'HKLM\Software\Microsoft\Windows NT\CurrentVersion\AeDebug' /v Debugger /t REG_SZ /d 'none' /f >/dev/null 2>&1
wineserver -w
printf 'wait 2000\ngo obsos://settings\nwait 300\ngo obsos://demo\nwait 1200\nquit\n' > /tmp/ctl.txt
i=0; seen=0; end=$(( $(date +%s) + 720 ))
while [ "$(date +%s)" -lt $end ]; do
  i=$((i+1)); b=new
  rm -rf "$WINEPREFIX/drive_c/users/obsos/.config/obsos"
  WINEDEBUG=+loaddll,+seh,+tid timeout -k 5 60 wine "/app/$b/obsos.exe" --control 'Z:\tmp\ctl.txt' > /tmp/run.log 2>&1; r=$?
  if grep -q 'Unhandled page' /tmp/run.log; then
    echo "CRASH $b $i code $r"
    seen=$((seen+1)); [ $seen -le 3 ] && {
      n=$(grep -an 'Unhandled page' /tmp/run.log | head -1 | cut -d: -f1)
      a=$(sed -n "${n}p" /tmp/run.log | sed 's/.*at address \([0-9A-Fa-f]*\).*/\1/' | tr A-F a-f | sed 's/^0*//')
      echo "address $a"
      head -$n /tmp/run.log | tr -d '\r' | tail -45 | cut -c1-220
      echo "--- modules"
      tr -d '\r' < /tmp/run.log | grep -a 'Loaded L' | sed 's/.*Loaded //' | awk -v p="$(echo "$a" | cut -c1-5)" 'index(tolower($0),p)' | sort -u | cut -c1-160
      echo "--- end"; }
  else echo "ok $b $i code $r"; fi
  wineserver -k; sleep 1
done
# 001.4で確認
