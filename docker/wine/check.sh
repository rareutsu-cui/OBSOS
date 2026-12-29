#!/bin/sh
# /app の obsos.exe をWineで起動し、画面とログを /out に残す
set -u
cat > /tmp/page.html <<'H'
<!doctype html><meta charset="utf-8"><title>日本語テスト</title>
<h1>日本語の表示テスト</h1><p>ひらがな、カタカナ、漢字、English 123</p>
<input id="t" value="入力欄">
H
: > /tmp/ctl.txt
run() {
  name=$1; shift
  echo "== $name"
  : > /tmp/ctl.txt
  printf 'wait 8000\nshot Z:\\tmp\\start.bmp\ngo file:///Z:/tmp/page.html\nwait 8000\neval document.title\nshot Z:\\tmp\\page.bmp\nquit\n' > /tmp/ctl.txt
  timeout 150 xvfb-run -a -s "-screen 0 1280x800x24" \
    wine /app/obsos.exe "$@" --control 'Z:\tmp\ctl.txt' > "/out/$name.log" 2>&1
  echo "exit code: $?"
  for s in start page; do
    [ -f "/tmp/$s.bmp" ] && convert "/tmp/$s.bmp" "/out/$name-$s.png" && rm "/tmp/$s.bmp"
  done
  wineserver -k 2>/dev/null
  tail -n 60 "/out/$name.log"
}
wine --version
run cpu --swgl
run gpu
ls -l /out
# 1枚でも画面が撮れていれば合格
ls /out/*.png >/dev/null 2>&1
