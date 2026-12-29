#!/bin/sh
# 新旧の版を交互に何度も起動し、止まる割合と場所を調べる
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"
cat > /tmp/p.html <<'H'
<!doctype html><meta charset="utf-8"><title>T</title><input id="a" style="position:absolute;left:20px;top:20px;width:400px;height:30px">
H
one() { # 版 回
  L=/out/$1-$2.log
  printf 'wait 700\ngo file:///Z:/tmp/p.html\nwait 1200\nclick 100 115\npreedit あ\npreedit 亜\ncommit 亜\neval document.getElementById("a").value\nwait 500\nquit\n' > /tmp/ctl.txt
  s=$(date +%s); wine "/app/$1/obsos.exe" --control 'Z:\tmp\ctl.txt' > "$L" 2>&1 & p=$!
  n=0; while kill -0 $p 2>/dev/null && [ $n -lt 30 ]; do sleep 1; n=$((n+1)); done
  if kill -0 $p 2>/dev/null; then
    echo "HANG $1 $2 : $(tail -n 1 "$L" | cut -c1-110)"
    if [ ! -f "/tmp/seen-$1" ]; then
      touch "/tmp/seen-$1"
      echo "--- log"; cut -c1-170 "$L" | tail -n 40; echo "--- threads"
      w=$(wine winedbg --command "info proc" 2>/dev/null | tr -d '\r' | grep obsos.exe | head -1 | grep -oE '[0-9a-f]{4,8}' | head -1)
      timeout 100 wine winedbg --command "bt all" "0x$w" 2>/dev/null | tr -d '\r' | grep -vE '^ *$' | cut -c1-190 | grep -vE '^Unhandled|^Register|^ *(rip|rax|r8|r12)' | head -260
      import -window root "/out/hang-$1.png"
    fi
  else wait $p; echo "ok   $1 $2 $(( $(date +%s) - s ))s code $? $(grep -c 'eval "亜"' "$L")"; fi
  wineserver -k; sleep 1
}
i=0; end=$(( $(date +%s) + ${SECONDS_MAX:-900} ))
# 設定フォルダーは引き継ぎ、10回に1回だけ初回起動にする
while [ "$(date +%s)" -lt $end ]; do
  i=$((i+1)); [ $((i % 10)) = 0 ] && rm -rf "$WINEPREFIX/drive_c/users/obsos/.config/obsos"
  one old $i; one new $i
done
echo "TOTAL $i"
