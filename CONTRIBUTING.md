# 開発への参加

[English](#english)

テスト、翻訳、コードのどれでも歓迎します。日本語でも英語でもかまいません。

## テスト

[テストの手順](docs/TESTING.md)に沿って試し、[Issues](https://github.com/rareutsu-cui/OBSOS/issues/new/choose) で知らせてください。

## コード

1. 大きな変更は、先にIssueで相談してください。
2. Windows版は `ja`、Mac版は `ja-mac` ブランチから枝を作り、同じブランチへプルリクエストを送ってください。
3. 何を、どの環境で確かめたかを書いてください。確かめていないことも、そう書いてもらえれば大丈夫です。

ビルドの手順です。Servoに修正を当ててから、ビルドします。

```
cargo xtask vendor
cargo build --release --locked
```

必要な道具は [windows.yml](.github/workflows/windows.yml) に書いてあります。

とくに力を借りたい分野は、Windowsの日本語入力(TSF)、winit、WebRender、Macアプリの作成と署名です。

## AIの利用

日本語版のコードは、AI(Claude)を使って書いています。AIを使った変更も受け付けますが、使ったことを明記し、自分で内容を確かめてください。

Servoには、AIで作った変更についての独自の決まりがあります。このリポジトリのコードを、そのままServoへ送らないでください。

## ライセンス

送られた変更は、原作と同じ「MITまたはApache-2.0」で公開します。

---

## English

Testing, translation and code are all welcome, in Japanese or English.

- **Testing:** follow [How to test](docs/TESTING.md#english) and [open an issue](https://github.com/rareutsu-cui/OBSOS/issues/new/choose).
- **Code:** please discuss large changes in an issue first. Branch from `ja` (Windows) or `ja-mac` (Mac) and send the pull request to the same branch. Say what you tested and where, and what you did not test.
- **Build:** `cargo xtask vendor`, then `cargo build --release --locked`. The required tools are listed in [windows.yml](.github/workflows/windows.yml).
- **Where help is needed most:** Windows text input (TSF), winit, WebRender, and packaging and signing for macOS.
- **AI:** the code in this edition is written with AI (Claude). AI-assisted changes are accepted if you say so and have checked them yourself. Servo has its own policy on AI-generated contributions, so please do not submit code from this repository to Servo as is.
- **Licence:** contributions are published under MIT or Apache-2.0, the same as the original.
