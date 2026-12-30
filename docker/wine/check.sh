#!/bin/sh
# インストールの自動試験: 入れる → 起動 → 入れ直す → 消す
# 画面とログは /out に残す
set -u
[ "${INNER:-}" ] || exec env INNER=1 xvfb-run -a -s "-screen 0 1280x800x24" sh "$0"

C="$WINEPREFIX/drive_c"
APP="$C/users/obsos/AppData/Local/Programs/OBSOS-ja"
LNK="$C/users/obsos/AppData/Roaming/Microsoft/Windows/Start Menu/Programs/OBSOS-ja.lnk"
KEY='HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\OBSOS-ja'
SETUP=/setup/OBSOS-ja-setup.exe
CONF="$C/users/obsos/.config/obsos"
fail=0
ok()   { echo "OK   $1"; }
ng()   { echo "NG   $1"; fail=1; }
t()    { name=$1; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else ng "$name"; fi; }
tnot() { name=$1; shift; if "$@" >/dev/null 2>&1; then ng "$name"; else ok "$name"; fi; }
shot() { import -window root "/out/$1.png"; }
key()  { wine reg query "$KEY" /v DisplayVersion; }

wine --version
echo "== 1 インストーラーの画面"
wine "$SETUP" & sleep 12
shot 1-setup-welcome
wineserver -k; wait
tnot "画面を開いただけでは何も入らない" test -e "$APP/obsos.exe"

echo "== 2 インストール"
wine "$SETUP" /S; r=$?; wineserver -w
t "終了コード $r" test $r = 0
t "obsos.exe がある" test -s "$APP/obsos.exe"
t "vcruntime140.dll がある" test -s "$APP/vcruntime140.dll"
t "uninstall.exe がある" test -s "$APP/uninstall.exe"
t "スタートメニューに登録" test -s "$LNK"
t "アプリ一覧に登録" key
ls -l "$APP"
wine reg query "$KEY" 2>/dev/null | tr -d '\r'

echo "== 3 インストール先から起動"
cat > /tmp/page.html <<'H'
<!doctype html><html lang="ja"><meta charset="utf-8"><title>日本語テスト</title>
<h1>日本語の表示テスト</h1><p>ひらがな、カタカナ、漢字、English 123</p>
<p>字形の確認: 直 骨 角 誤 今 令 海</p><input value="入力欄"></html>
H
launch() {
  printf 'wait 6000\nshot Z:\\tmp\\s1.bmp\ngo file:///Z:/tmp/page.html\nwait 5000\neval document.title\nshot Z:\\tmp\\s2.bmp\ngo http://127.0.0.1:9/\nwait 3000\neval document.title\ngo obsos://settings\nwait 5000\neval document.title\nshot Z:\\tmp\\s3.bmp\ngo obsos://demo\nwait 5000\nshot Z:\\tmp\\s4.bmp\nkey f alt\nwait 1500\nshot Z:\\tmp\\s5.bmp\nquit\n' > /tmp/ctl.txt
  timeout 150 wine "$APP/obsos.exe" --control 'Z:\tmp\ctl.txt' > "/out/$1.log" 2>&1
}
launch 3-launch; r=$?
t "起動して正常に終了 (コード $r)" test $r = 0
t "ページを開けた" grep -q 'eval "日本語テスト"' /out/3-launch.log
t "日本語のWindowsでは最初から日本語" grep -q 'eval "設定"' /out/3-launch.log
t "エラー画面が日本語" grep -q 'eval "ページを開けません"' /out/3-launch.log
tnot "文字を描けないフォント不足がない" grep -q 'Could not find font' /out/3-launch.log
i=0; for s in start page settings demo menu; do i=$((i+1)); t "画面 $s" convert "/tmp/s$i.bmp" "/out/3-$s.png"; done
grep -E "gpu|renderer|panic|ERROR" /out/3-launch.log | cut -c1-200

echo "== 3a GPUの準備で止まったとき、CPU描画で開き直す"
rm -f "$CONF"/default/gpu.starting
printf 'wait 3000\neval document.title\nquit\n' > /tmp/ctl.txt
timeout 90 wine "$APP/obsos.exe" --env OBSOS_TEST_GPU_HANG=1 --control 'Z:\tmp\ctl.txt' > /out/3a-gpu.log 2>&1
timeout 60 wineserver -w
t "止まったことに気づく" grep -q 'gpu did not answer' /out/3a-gpu.log
t "CPU描画で開き直す" grep -q 'renderer Software' /out/3a-gpu.log
t "開き直した画面が動く" grep -q '^browser: closing' /out/3a-gpu.log
rm -f "$CONF"/default/gpu.starting

echo "== 3b 日本語入力の受け渡し(IMEの代わりに同じ通知を送る)"
cat > /tmp/ime.html <<'H'
<!doctype html><html lang="ja"><meta charset="utf-8"><title>入力</title>
<input id="a" style="position:absolute;left:20px;top:20px;width:400px;height:30px">
<textarea id="b" style="position:absolute;left:20px;top:80px;width:400px;height:80px"></textarea>
<input id="p" type="password" style="position:absolute;left:20px;top:180px;width:400px;height:30px">
<div id="c" contenteditable style="position:absolute;left:20px;top:230px;width:400px;height:60px;border:1px solid"></div></html>
H
cat > /tmp/ctl.txt <<'K'
wait 6000
go file:///Z:/tmp/ime.html
wait 5000
click 100 115
preedit にほん
preedit 日本
wait 300
shot Z:\tmp\i1.bmp
eval 'A1:'+document.getElementById("a").value
preedit 日本語
commit 日本語
eval 'A2:'+document.getElementById("a").value
commit 𠮷野家😊
eval 'A3:'+document.getElementById("a").value
preedit けす
preedit
eval 'A4:'+document.getElementById("a").value
preedit へんかん
commit 変換
eval 'A5:'+document.getElementById("a").value
click 100 180
preedit かくてい
click 100 115
eval 'B1:'+document.getElementById("b").value
click 100 340
wait 500
preedit ほん
preedit 本文
commit 本文
wait 300
eval 'C1:'+document.getElementById("c").textContent
click 500 58
key a ctrl
preedit あどれす
wait 500
shot Z:\tmp\i2.bmp
commit アドレス
wait 500
shot Z:\tmp\i3.bmp
quit
K
timeout 150 wine "$APP/obsos.exe" --control 'Z:\tmp\ctl.txt' > /out/3b-ime.log 2>&1; r=$?
t "正常に終了 (コード $r)" test $r = 0
has() { grep -qF "control eval \"$1\"" /out/3b-ime.log; }
t "変換中の文字が欄に出る" has "A1:日本"
t "確定した文字が二重にならない" has "A2:日本語"
t "絵文字と異体字が欠けない" has "A3:日本語𠮷野家😊"
t "取り消すと消える" has "A4:日本語𠮷野家😊"
t "変換表示と違う文字でも正しく確定する" has "A5:日本語𠮷野家😊変換"
t "別の場所を押すと確定する" has "B1:かくてい"
t "記事の編集欄(contenteditable)でも二重にならない" has "C1:本文"
grep -E "control eval \"|japanese ui font" /out/3b-ime.log
for i in 1 2 3; do t "画面 ime$i" convert "/tmp/i$i.bmp" "/out/3b-ime$i.png"; done

echo "== 3c 通信セーブモード"
mkdir -p /tmp/web; convert -size 200x100 xc:'#c03030' /tmp/web/red.png
cat > /tmp/web/srv.py <<'P'
import http.server, sys
RED = open('/tmp/web/red.png', 'rb').read()
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        n = self.path.strip('/').split('?')[0]
        print('GET', n, flush=True)
        if n.startswith('r-'):
            self.send_response(302); self.send_header('Location', '/to-' + n[2:]); self.end_headers(); return
        if n.endswith('.png'): t, b = 'image/png', RED
        elif n.endswith('.css'): t, b = 'text/css', b'body{background:#eef}'
        elif n.startswith('p'):
            t, b = 'text/html; charset=utf-8', ('''<!doctype html><title>PAGE</title><link rel="stylesheet" href="/s-X.css"><link rel="prefetch" href="/next-X">
<img id="a" src="/a-X.png" width="200" height="100" style="position:absolute;left:20px;top:20px">
<a href="/moved-X"><picture><source srcset="/bs-X.png 1x"><img id="b" src="/b-X.png" width="200" height="100" style="position:absolute;left:20px;top:140px"></picture></a>
<img id="c" src="/r-c-X.png" width="200" height="100" style="position:absolute;left:20px;top:260px">
<img id="d" src="/d-X.png" alt="大きさの指定なし" style="position:absolute;left:260px;top:20px">''').replace('X', n).replace('PAGE', n).encode()
        else: t, b = 'text/html', b'<title>other</title>'
        self.send_response(200); self.send_header('Content-Type', t); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(('127.0.0.1', 8099), H).serve_forever()
P
python3 -I /tmp/web/srv.py > /out/3c-server.log 2>&1 & SRV=$!
cat > /tmp/ctl.txt <<'K'
wait 5000
go http://127.0.0.1:8099/p1
wait 4000
eval 'S1:'+document.getElementById("a").naturalWidth
go obsos://settings
wait 4000
eval [...document.querySelectorAll('.nav a')].find(e=>e.textContent==='プライバシー').click()
wait 500
eval [...document.querySelectorAll('.row')].find(e=>e.textContent.includes('通信量を節約する')).querySelector('.sw').click()
wait 800
go http://127.0.0.1:8099/p2
wait 4000
eval 'S2:'+document.getElementById("a").naturalWidth+document.getElementById("a").hasAttribute("data-obsos-saver")
shot Z:\tmp\d1.bmp
click 120 150
wait 1500
eval 'S3:'+document.getElementById("a").naturalWidth+document.getElementById("a").hasAttribute("data-obsos-saver")
click 120 270
wait 1500
eval 'S4:'+document.getElementById("b").naturalWidth+document.title
click 120 390
wait 1500
eval 'S5:'+document.getElementById("c").naturalWidth
shot Z:\tmp\d2.bmp
key f alt
wait 1200
shot Z:\tmp\d3.bmp
key f alt
wait 500
go obsos://settings
wait 4000
eval [...document.querySelectorAll('.nav a')].find(e=>e.textContent==='プライバシー').click()
wait 500
eval 'S6:'+[...document.querySelectorAll('.row')].find(e=>e.textContent.includes('通信量を節約する')).querySelector('.sw').classList.contains('on')+[...document.querySelectorAll('.row')].find(e=>e.textContent.includes('今回の起動で止めた')).textContent.replace(/\D/g,'').replace(/^[1-9]\d*$/,'+')
shot Z:\tmp\d4.bmp
eval [...document.querySelectorAll('.seg button')].find(e=>e.textContent==='すべて止める').click()
wait 800
go http://127.0.0.1:8099/p3
wait 4000
click 120 150
wait 1200
eval 'S7:'+document.getElementById("a").naturalWidth
wait 800
quit
K
timeout 150 wine "$APP/obsos.exe" --control 'Z:\tmp\ctl.txt' > /out/3c-saver.log 2>&1
echo 127.0.0.1 > "$CONF/default/saver-allow.txt"
printf 'wait 5000\ngo http://127.0.0.1:8099/p4\nwait 4000\neval "S8:"+document.getElementById("a").naturalWidth\nwait 800\nquit\n' > /tmp/ctl.txt
timeout 90 wine "$APP/obsos.exe" --control 'Z:\tmp\ctl.txt' > /out/3c-allow.log 2>&1
sed -i 's/"data_saver":true/"data_saver":false/' "$CONF"/default/*.json
rm -f "$CONF/default/saver-allow.txt"; kill $SRV
sv() { cat /out/3c-saver.log /out/3c-allow.log | grep -qF "control eval \"$1\""; }
got() { grep -qx "GET $1" /out/3c-server.log; }
no() { ! got "$1"; }
t "オフなら画像も先読みも今までどおり" sv S1:200
t "オフのとき先読みが届く" got next-p1
t "オンで画像が止まり、押せる印が付く" sv S2:0true
t "画像の要求がサーバーに届かない" no d-p2.png
t "先読みの要求がサーバーに届かない" no next-p2
t "「すべて止める」では画像の要求がサーバーに1度も届かない" sh -c 'sed -n "/^GET p3$/,/^GET p3$/p" /out/3c-server.log | sed "1d" | sed "/^GET p3$/q" | grep -q png && exit 1 || exit 0'
t "見た目(CSS)は読み込む" got s-p2.css
t "押した画像だけ読み込む" sv S3:200false
t "リンクの中の画像も、移動せずに読み込む" sv S4:200p2
t "転送される画像も読み込む" sv S5:200
t "設定と止めた数が残る" sv S6:true+
t "「すべて止める」では押しても読み込まない" sv S7:0
t "例外のサイトでは画像を止めない" sv S8:200
for i in 1 2 3 4; do convert "/tmp/d$i.bmp" "/out/3c-$i.png"; done
grep -E 'control eval ("S|error)|setting data|saver' /out/3c-*.log; tr '\n' ' ' < /out/3c-server.log; echo

echo "== 4 上書きインストール"
echo keep > "$CONF/keep-test.txt"
wine "$SETUP" /S; r=$?; wineserver -w
t "終了コード $r" test $r = 0
t "obsos.exe がある" test -s "$APP/obsos.exe"
t "設定フォルダーが残る" test -s "$CONF/keep-test.txt"
launch 4-relaunch; r=$?
t "入れ直した後も起動 (コード $r)" test $r = 0

echo "== 5 起動中の上書き"
: > /tmp/ctl.txt
wine "$APP/obsos.exe" --control 'Z:\tmp\ctl.txt' > /dev/null 2>&1 & sleep 8
wine "$SETUP" /S; r=$?
t "起動中は中止する (コード $r)" test $r = 3
t "obsos.exe は壊れない" test -s "$APP/obsos.exe"
echo quit > /tmp/ctl.txt; wait; wineserver -w

echo "== 6 アンインストール"
wine "$APP/uninstall.exe" /S; r=$?; wineserver -w
t "終了コード $r" test $r = 0
tnot "プログラムのフォルダーが消える" test -e "$APP"
tnot "スタートメニューから消える" test -e "$LNK"
tnot "アプリ一覧から消える" key
t "設定フォルダーは残る" test -s "$CONF/keep-test.txt"

echo "== 結果: $([ $fail = 0 ] && echo 合格 || echo 不合格)"
exit $fail
