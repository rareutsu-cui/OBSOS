#!/bin/sh
# 起動して最初の「ようこそ」を開くところをくり返し、異常終了したら場所を記録する
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"
wine reg add 'HKCU\Software\Wine\WineDbg' /v ShowCrashDialog /t REG_DWORD /d 0 /f >/dev/null 2>&1
wine reg add 'HKLM\Software\Microsoft\Windows NT\CurrentVersion\AeDebug' /v Debugger /t REG_SZ /d 'winedbg --auto %ld %ld' /f >/dev/null 2>&1
wineserver -w
printf 'wait 2000\ngo obsos://settings\nwait 300\ngo obsos://demo\nwait 1200\nquit\n' > /tmp/ctl.txt
i=0; seen=0; end=$(( $(date +%s) + 1500 ))
while [ "$(date +%s)" -lt $end ]; do
  i=$((i+1)); b=new; [ $((i % 3)) = 0 ] && b=old
  rm -rf "$WINEPREFIX/drive_c/users/obsos/.config/obsos"
  timeout -k 5 60 wine "/app/$b/obsos.exe" --control 'Z:\tmp\ctl.txt' > /tmp/run.log 2>&1; r=$?
  if grep -q 'Unhandled' /tmp/run.log; then
    echo "CRASH $b $i code $r : $(grep -a Unhandled /tmp/run.log | head -1 | cut -c1-150)"
    seen=$((seen+1)); [ $seen -le 2 ] && { grep -an 'Unhandled' /tmp/run.log | head -1; sed -n '/Unhandled/,$p' /tmp/run.log | tr -d '\r' | cut -c1-180 | head -260; echo "--- end"; }
  else echo "ok $b $i code $r"; fi
  wineserver -k; sleep 1
done
