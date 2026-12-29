#!/bin/sh
# 「ようこそ」のページをくり返し開き、異常終了したら場所を記録する
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"
wine reg add 'HKCU\Software\Wine\WineDbg' /v ShowCrashDialog /t REG_DWORD /d 0 /f >/dev/null 2>&1
wine reg add 'HKLM\Software\Microsoft\Windows NT\CurrentVersion\AeDebug' /v Debugger /t REG_SZ /d 'winedbg --auto %ld %ld' /f >/dev/null 2>&1
wineserver -w
{ echo 'wait 2500'; for k in $(seq 1 30); do printf 'go obsos://demo\nwait 900\ngo obsos://settings\nwait 500\n'; done; echo quit; } > /tmp/ctl.txt
i=0; seen=0; end=$(( $(date +%s) + 720 ))
while [ "$(date +%s)" -lt $end ]; do
  i=$((i+1)); b=new; [ $((i % 2)) = 0 ] && b=old
  rm -rf "$WINEPREFIX/drive_c/users/obsos/.config/obsos"
  timeout -k 5 140 wine "/app/$b/obsos.exe" --control 'Z:\tmp\ctl.txt' > /tmp/run.log 2>&1; r=$?
  d=$(grep -c 'go obsos://demo$' /tmp/run.log)
  if grep -q 'Unhandled' /tmp/run.log; then
    echo "CRASH $b $i loads $d code $r : $(grep -a Unhandled /tmp/run.log | head -1 | cut -c1-150)"
    seen=$((seen+1)); [ $seen -le 2 ] && { sed -n '/Unhandled/,$p' /tmp/run.log | tr -d '\r' | cut -c1-200 | grep -aE 'Unhandled|Backtrace|^=>|^ *[0-9]+ 0x|^PE|^ *(ntdll|kernel|dwrite|obsos|win32u|gdi|user32|ucrt|rpcrt)|Process|thread|goodexit' | head -150; echo "--- end"; }
  else echo "ok $b $i loads $d code $r"; fi
  wineserver -k; sleep 1
done
