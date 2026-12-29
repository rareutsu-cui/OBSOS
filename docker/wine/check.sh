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
