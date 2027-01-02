# ビルドの手順

[English](#english)

この手順は、GitHub Actionsで動いている設定([windows.yml](../.github/workflows/windows.yml)、[mac.yml](https://github.com/rareutsu-cui/OBSOS/blob/ja-mac/.github/workflows/mac.yml))をもとに書いています。**手元のWindowsやMacでは確かめていません。** 足りないものがあれば、Issuesで知らせてください。

GitHubの環境では、1回のビルドに30分ほどかかります。**かかる時間は、通信の状態やパソコンの性能などの環境によって変わります。**

## Windows

必要なもの:

- Visual Studio 2022(Build Toolsでも可)の「C++によるデスクトップ開発」
- LLVM(`clang-cl`)
- Python 3
- [rustup](https://rustup.rs/)。Rustの版は `rust-toolchain.toml` の指定に合わせて、自動で入ります

PowerShellで実行します。

```powershell
git config --global core.autocrlf false
git clone -b ja https://github.com/rareutsu-cui/OBSOS.git
cd OBSOS

$env:CC = "clang-cl"
$env:CXX = "clang-cl"
$env:AWS_LC_SYS_PREBUILT_NASM = "1"
$env:PYTHON3 = (Get-Command python).Source
$env:CARGO_TARGET_DIR = "C:\t"

cargo xtask vendor
cargo build --release --locked
```

- `core.autocrlf` は、gitの全体の設定を変えます。改行が変わると、修正を当てる処理が失敗します。
- `CARGO_TARGET_DIR` を短くするのは、Windowsのパスの長さの制限を避けるためです。
- できあがりは `C:\t\release\obsos.exe` です。

## Mac

必要なもの:Xcodeのコマンドラインツール、Python 3、rustup

```sh
git clone -b ja-mac https://github.com/rareutsu-cui/OBSOS.git
cd OBSOS
cargo xtask vendor
PYTHON3="$(which python3)" cargo build --release --locked
v=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -1)
sh installer/mac/bundle.sh target/release/obsos "$v" dist
```

できあがりは `dist/OBSOS-ja.app` です。

## Servoへの修正

`cargo xtask vendor` は、Servoの部品を取り出し、修正を当てて `vendor/` に置きます。修正の内容は `xtask/src/main.rs` と `patches/` にあります。修正を変えたら、もう一度実行してください。`vendor/` の中を直接変えても、次の実行で消えます。

---

## English

These steps follow the GitHub Actions setup ([windows.yml](../.github/workflows/windows.yml), [mac.yml](https://github.com/rareutsu-cui/OBSOS/blob/ja-mac/.github/workflows/mac.yml)). **They have not been checked on a local Windows PC or Mac**, so please open an issue if something is missing. A build takes about 30 minutes on GitHub's machines. **The time varies with your connection and your computer.**

- **Windows:** install Visual Studio 2022 or its Build Tools with "Desktop development with C++", LLVM (`clang-cl`), Python 3 and rustup, then run the PowerShell commands above. `core.autocrlf` changes your global git setting; it is needed because the patches depend on line endings. The short `CARGO_TARGET_DIR` avoids Windows path length limits.
- **Mac:** install the Xcode command line tools, Python 3 and rustup, then run the shell commands above from the `ja-mac` branch.
- **Servo patches:** `cargo xtask vendor` extracts the Servo crates, patches them and places them in `vendor/`. The patches are in `xtask/src/main.rs` and `patches/`. Run it again after changing them. Direct edits to `vendor/` are overwritten.
