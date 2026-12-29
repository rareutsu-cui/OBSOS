#!/bin/sh
# 新旧の版を交互に何度も起動し、止まる割合と場所を調べる
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"
cat > /tmp/p.html <<'H'
<!doctype html><meta charset="utf-8"><title>T</title><input id="a" style="position:absolute;left:20px;top:20px;width:400px;height:30px">
H
one() { # 版 回
  L=/out/$1-$2.log
  printf 'wait 4000\ngo file:///Z:/tmp/p.html\nwait 3000\nclick 100 115\npreedit あ\npreedit 亜\ncommit 亜\neval document.getElementById("a").value\nwait 500\nquit\n' > /tmp/ctl.txt
  s=$(date +%s); wine "/app/$1/obsos.exe" --control 'Z:\tmp\ctl.txt' > "$L" 2>&1 & p=$!
  n=0; while kill -0 $p 2>/dev/null && [ $n -lt 45 ]; do sleep 1; n=$((n+1)); done
  if kill -0 $p 2>/dev/null; then
    echo "HANG $1 $2 : $(tail -n 1 "$L" | cut -c1-110)"
    if [ ! -f "/tmp/seen-$1" ]; then
      touch "/tmp/seen-$1"
      tail -n 8 "$L" | cut -c1-160
      w=$(wine winedbg --command "info proc" 2>/dev/null | tr -d '\r' | grep obsos.exe | head -1 | grep -oE '[0-9a-f]{4,8}' | head -1)
      timeout 100 wine winedbg --command "bt all" "0x$w" 2>/dev/null | tr -d '\r' | grep -vE '^ *$' | cut -c1-150 | head -100
      import -window root "/out/hang-$1.png"
    fi
  else wait $p; echo "ok   $1 $2 $(( $(date +%s) - s ))s code $? $(grep -c 'eval "亜"' "$L")"; fi
  wineserver -k; sleep 1
}
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do one old $i; one new $i; done
