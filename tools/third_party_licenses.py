#!/usr/bin/env python3
"""配布物に入れる、使っている部品のライセンス全文を1つのファイルにまとめる。

使い方: third_party_licenses.py <出力先> [--target <ビルド対象>]
`cargo xtask vendor` のあと、Cargo.lock の部品がそろった状態で動かす。
"""
import json
import os
import re
import subprocess
import sys

NAME = re.compile(r"^(licen[cs]e|copying|copyright|unlicense|notice|ftl|patents)([-_. ].*)?$", re.I)
SKIP_EXT = {".rs", ".py", ".js", ".html", ".toml", ".json", ".sh", ".c", ".h", ".cpp", ".yml", ".yaml", ".cc"}
SKIP_DIR = {".git", "tests", "test", "node_modules", "target", "examples", "benches"}


def texts(root):
    for base, dirs, files in os.walk(root):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIR)
        folder = os.path.basename(base).lower() in ("licenses", "license")
        for f in sorted(files):
            if os.path.splitext(f)[1].lower() in SKIP_EXT:
                continue
            if NAME.match(f) or folder:
                path = os.path.join(base, f)
                if os.path.getsize(path) > 400_000:
                    continue
                raw = open(path, "rb").read()
                if b"\0" in raw:
                    continue
                text = raw.decode("utf-8", "replace").replace("\r\n", "\n").strip()
                if len(text) > 60:
                    yield text


def main():
    out = sys.argv[1]
    cmd = ["cargo", "metadata", "--format-version", "1", "--locked"]
    if "--target" in sys.argv:
        cmd += ["--filter-platform", sys.argv[sys.argv.index("--target") + 1]]
    meta = json.loads(subprocess.run(cmd, check=True, stdout=subprocess.PIPE).stdout)
    packages = {p["id"]: p for p in meta["packages"]}
    nodes = {n["id"]: n for n in meta["resolve"]["nodes"]}
    # 完成品に入るもの(実行時とビルド時の依存)だけをたどる
    start = next(p["id"] for p in meta["packages"] if p["name"] == "obsos-desktop")
    seen, queue = set(), [start]
    while queue:
        i = queue.pop()
        if i in seen:
            continue
        seen.add(i)
        for d in nodes[i]["deps"]:
            if any(k["kind"] != "dev" for k in d["dep_kinds"]):
                queue.append(d["pkg"])
    used = sorted((packages[i] for i in seen), key=lambda p: (p["name"], p["version"]))
    bodies, missing = {}, []
    for p in used:
        label = f"{p['name']} {p['version']}"
        found = list(dict.fromkeys(texts(os.path.dirname(p["manifest_path"]))))
        if not found and not label.startswith("obsos-"):
            missing.append(label)
        for text in found:
            bodies.setdefault(text, []).append(label)
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("OBSOS-ja が使っている部品のライセンス\n")
        f.write("OBSOS-ja: licences of third-party components\n\n")
        f.write("各部品のソースコードは https://crates.io/crates/<部品名> から、変更を加えた部品は\n")
        f.write("https://github.com/rareutsu-cui/OBSOS (ja ブランチの xtask と patches) から入手できます。\n\n")
        for p in used:
            f.write(f"{p['name']} {p['version']} : {p.get('license') or 'see text below'}\n")
        for text, owners in sorted(bodies.items(), key=lambda x: x[1][0]):
            f.write("\n" + "=" * 78 + "\n" + ", ".join(owners) + "\n" + "-" * 78 + "\n" + text + "\n")
    print(f"packages {len(used)}, texts {len(bodies)}, without text {len(missing)}, bytes {os.path.getsize(out)}")
    print("without text:", ", ".join(missing))


main()
