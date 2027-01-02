# OBSOS 非公式日本語版

[English](#english)

Rust製のWebエンジン [Servo](https://servo.org) を使うブラウザ [OBSOS](https://github.com/anomal3/OBSOS) を、日本語の画面と日本語入力で使えるようにした版です。**原作者による公式の版ではありません。開発途中の試験版です。**

- [紹介ページ](https://obsos-ja.pages.dev)
- [ダウンロード(Windows 10・11、64ビット)](https://github.com/rareutsu-cui/OBSOS/releases)
- [テストの手順](docs/TESTING.md)
- [開発への参加](CONTRIBUTING.md)と[ビルドの手順](docs/BUILDING.md)

## テストに協力してくださる方を探しています

手元にWindows機もMacもないため、確認はLinux上のWineと、GitHubの自動試験で行っています。次の環境での結果を、とくに必要としています。プログラミングの経験は要りません。

- 本物のWindows 10・11
- Windows用の日本語入力ソフト(Microsoft IME、Google 日本語入力、ATOKなど)
- Appleシリコン搭載のMac(M1以降)
- Intel搭載のMac

Mac版は準備中で、まだ配布していません。

結果は [Issues](https://github.com/rareutsu-cui/OBSOS/issues/new/choose) で受け付けています。うまく動いたという報告も役立ちます。

## コードについて

- 日本語版の変更は `ja` ブランチ、Mac版は `ja-mac` ブランチにあります。`main` は原作のままです。
- 日本語化と機能改善のコードは、生成AI(Claude)を使って作成しています。開発方針の策定、進行の管理、実機での検証、公開の判断は、プロジェクト管理者(rareutsu-cui)が行っています。
- 原作の説明は [README-original-ru.md](docs/README-original-ru.md)(ロシア語)にあります。

## 権利

OBSOS © Roman、MITまたはApache-2.0。Servoなどの部品は、それぞれの条件に従います。詳しくは [NOTICE.md](docs/NOTICE.md) をご覧ください。日本語版の不具合を、原作者へ連絡することはお控えください。

---

## English

An **unofficial, experimental** Japanese edition of [OBSOS](https://github.com/anomal3/OBSOS), a web browser built on the [Servo](https://servo.org) engine. It adds a Japanese interface, inline Japanese input (IME), and a data-saving mode. The interface is also available in English and Russian.

**Testers wanted.** We have no Windows PC or Mac at hand: testing so far has used Wine on Linux and GitHub's hosted machines. Reports from real Windows 10/11 PCs are especially welcome, and "it works" is a useful report too. Macs with Apple silicon (M1 or later) and Intel-based Macs are needed too, but the Mac version is not available for download yet.

- [Download](https://github.com/rareutsu-cui/OBSOS/releases) (Windows 10/11, 64-bit, unsigned)
- [How to test](docs/TESTING.md#english)
- [Contributing](CONTRIBUTING.md#english) and [building](docs/BUILDING.md#english)
- [Report a result](https://github.com/rareutsu-cui/OBSOS/issues/new/choose)

The code this edition adds is written with generative AI (Claude). The project maintainer (rareutsu-cui) sets the direction, manages the schedule, tests on real hardware and decides what is released. Please do not send problems with this edition to the original author.
