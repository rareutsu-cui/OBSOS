# 開発への参加

[English](#english)

テスト、翻訳、コードのどれでも歓迎します。日本語でも英語でもかまいません。

## テスト

[テストの手順](docs/TESTING.md)に沿って試し、[Issues](https://github.com/rareutsu-cui/OBSOS/issues/new/choose) で知らせてください。

## コード

1. **変更は、大小を問わず、必ず先にIssueで相談してください。** 相談のない変更は受け付けません。
2. 合意した内容だけを変更してください。途中で内容を変えたり、別の変更を足したりする場合も、先に相談してください。
3. Windows版は `ja`、Mac版は `ja-mac` ブランチから枝を作り、同じブランチへプルリクエストを送ってください。
4. 何を、どの環境で確かめたかを書いてください。確かめていないことも、そう書いてもらえれば大丈夫です。

開発環境の作り方は、[ビルドの手順](docs/BUILDING.md)にあります。

とくに力を借りたい分野は、Windowsの日本語入力(TSF)、winit、WebRender、Macアプリの作成と署名です。

## AIの利用

日本語化と機能改善のコードは、生成AI(Claude)を使って作成しています。開発方針の策定、進行の管理、実機での検証、公開の判断は、プロジェクト管理者(rareutsu-cui)が行っています。AIを使った変更も受け付けますが、使ったことを明記し、自分で内容を確かめてください。

Servoには、AIで作った変更についての独自の決まりがあります。このリポジトリのコードを、そのままServoへ送らないでください。

## ライセンス

送られた変更は、原作と同じ「MITまたはApache-2.0」で公開します。

---

## English

Testing, translation and code are all welcome, in Japanese or English.

- **Testing:** follow [How to test](docs/TESTING.md#english) and [open an issue](https://github.com/rareutsu-cui/OBSOS/issues/new/choose).
- **Code:** **discuss every change, large or small, in an issue before you start.** Changes sent without prior agreement are not accepted. Keep to what was agreed, and ask again before changing the plan or adding anything else. Branch from `ja` (Windows) or `ja-mac` (Mac) and send the pull request to the same branch. Say what you tested and where, and what you did not test.
- **Build:** see [Building](docs/BUILDING.md#english).
- **Where help is needed most:** Windows text input (TSF), winit, WebRender, and packaging and signing for macOS.
- **AI:** the code this edition adds is written with generative AI (Claude). The project maintainer (rareutsu-cui) sets the direction, manages the schedule, tests on real hardware and decides what is released. AI-assisted changes are accepted if you say so and have checked them yourself. Servo has its own policy on AI-generated contributions, so please do not submit code from this repository to Servo as is.
- **Licence:** contributions are published under MIT or Apache-2.0, the same as the original.
