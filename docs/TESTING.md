# テストの手順

[English](#english)

全部で10分ほどです。途中まででも、できたところだけ知らせてください。

**始める前に**:開発途中の試験版です。銀行などの重要な手続きや、大切な文章には使わないでください。パスワードも入れないでください。

## Windows

1. [配布ページ](https://github.com/rareutsu-cui/OBSOS/releases)から `windows-x64.zip` をダウンロードし、展開して `obsos.exe` を開きます。インストールは要りません。署名をしていないため、「WindowsによってPCが保護されました」と出ることがあります。
2. 画面が出るまでの時間を見ます。20秒ほどかかることがあります。
3. https://ja.wikipedia.org/ を開き、上下に動かして、文字と画像の表示を見ます。
4. 検索欄に「にほんご」と打ちます。変換途中の文字が見えるか、変換して確定できるか、変換せずにEnterを押しても文字が残るかを見ます。
5. 窓の大きさを変え、タブを増やし、閉じます。

## Mac

Mac版は準備中です。協力してくださる方は、Issuesの「協力したい」から、機種とmacOSの版を知らせてください。

## 知らせてほしいこと

[Issues](https://github.com/rareutsu-cui/OBSOS/issues/new/choose) の記入欄に沿って書いてください。うまく動いた場合も、機種と日本語入力ソフトの名前がわかると助かります。

うまく動かないときは、次の記録が手がかりになります。

```
%USERPROFILE%\.config\obsos\obsos.log
```

**この記録には、開いたページのアドレスが残ります。** Issuesは誰でも読めるので、貼る前に中を見て、見せたくない行を消してください。

---

## English

It takes about ten minutes. Partial results are welcome. This is an experimental build: do not enter passwords or use it for banking or important writing.

1. Download `windows-x64.zip` from [Releases](https://github.com/rareutsu-cui/OBSOS/releases), extract it and run `obsos.exe`. It is unsigned, so Windows may show a SmartScreen warning.
2. Note how long the window takes to appear. It can take about 20 seconds.
3. Open a few sites you know, scroll, and look at the text and images.
4. If you type Japanese, check that the text being composed is visible, that conversion works, and that text stays when you press Enter without converting.
5. Resize the window, open and close tabs, and quit.

The Mac version is not available yet. To help with it, choose "Join in" when opening an issue and tell us your Mac model and macOS version.

If something goes wrong, `%USERPROFILE%\.config\obsos\obsos.log` may show why. **It contains the addresses of pages you opened.** Issues are public, so remove anything private before posting it.
