#!/bin/bash
# 通信ありで実際のサイトを開き、落ちないかを見る
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" bash "$0"
wine reg add 'HKCU\Software\Wine\WineDbg' /v ShowCrashDialog /t REG_DWORD /d 0 /f >/dev/null 2>&1; wineserver -w
n=0
for u in https://ja.wikipedia.org/ https://example.com/ https://ja.wikipedia.org/ https://servo.org/ https://github.com/rareutsu-cui/OBSOS https://duckduckgo.com/?q=test; do
  n=$((n+1)); echo "== $n $u"
  rm -rf "$WINEPREFIX/drive_c/users/$(id -un)/.config/obsos"
  printf 'wait 20000\neval "T:"+document.title+"|"+document.images.length\nwait 500\nshot Z:\\tmp\\s.bmp\nwait 500\nquit\n' > /tmp/ctl.txt
  s=$(date +%s)
  WINEDEBUG=+loaddll timeout -k 5 70 wine /app/obsos.exe --swgl --control 'Z:\tmp\ctl.txt' "$u" > /tmp/run.log 2>&1; r=$?
  echo "code $r after $(( $(date +%s) - s )) s"
  grep -av 'loaddll' /tmp/run.log | tr -d '\r' | cut -c1-240 | tail -25
  if grep -aq Unhandled /tmp/run.log; then
    echo "-- crash"; sed -n '/Unhandled/,$p' /tmp/run.log | tr -d '\r' | grep -av loaddll | head -60 | cut -c1-200
    a=$(grep -a -m1 Unhandled /tmp/run.log | sed 's/.*at address \([0-9A-Fa-f]*\).*/\1/' | tr A-F a-f | sed 's/^0*//'); grep -ai "loaded L" /tmp/run.log | grep -i "$(echo $a | cut -c1-6)" | cut -c1-150
  fi
  [ $n = 1 ] && [ -f /tmp/s.bmp ] && convert /tmp/s.bmp -resize 900 -colors 64 /tmp/s.png && { echo "PNG-BEGIN net.png"; base64 -w 2000 /tmp/s.png; echo PNG-END; }
  rm -f /tmp/s.bmp; wineserver -k; sleep 1
done
