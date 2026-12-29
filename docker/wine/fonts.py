# WineにはWindowsの標準フォントがないので、無料フォントに標準の名前を付けて置く。
# 試験用イメージの中だけで使い、配布物には入れない。
import sys
from fontTools.ttLib import TTFont, TTCollection
out = sys.argv[1]
lib = "/usr/share/fonts/truetype/liberation/"
cjk = TTCollection("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc")
def pick(col, name):
    return next(f for f in col.fonts if f["name"].getDebugName(1) == name)
src = [
    (TTFont(lib + "LiberationSans-Regular.ttf"), "Arial", "arial.ttf"),
    (TTFont(lib + "LiberationSans-Regular.ttf"), "Segoe UI", "segoeui.ttf"),
    (TTFont(lib + "LiberationSerif-Regular.ttf"), "Times New Roman", "times.ttf"),
    (TTFont(lib + "LiberationMono-Regular.ttf"), "Courier New", "cour.ttf"),
    (pick(cjk, "Noto Sans CJK JP"), "MS UI Gothic", "msuigoth.otf"),
]
reg = ["REGEDIT4", "", r"[HKEY_LOCAL_MACHINE\Software\Microsoft\Windows NT\CurrentVersion\Fonts]"]
def rename(font, name):
    t = font["name"]
    for r in list(t.names):
        if r.nameID in (1, 2, 3, 4, 6, 16, 17, 21, 22):
            t.removeNames(r.nameID)
    for i, v in ((1, name), (2, "Regular"), (3, name), (4, name), (6, name.replace(" ", ""))):
        t.setName(v, i, 3, 1, 0x409)

for font, name, file in src:
    rename(font, name)
    font.save(f"{out}/{file}")
    reg.append(f'"{name} (TrueType)"="{file}"')
# 游ゴシックは本物と同じく、1ファイルに2書体を入れる
yu = TTCollection("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc")
pair = [pick(yu, "Noto Sans CJK JP"), pick(TTCollection("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"), "Noto Sans CJK JP")]
rename(pair[0], "Yu Gothic"); rename(pair[1], "Yu Gothic UI")
yu.fonts = pair
yu.save(f"{out}/YuGothR.ttc", shareTables=True)
reg.append('"Yu Gothic Regular & Yu Gothic UI Regular (TrueType)"="YuGothR.ttc"')
# 中国語フォントもある環境で、日本語が先に選ばれるかを見る
sc = pick(TTCollection("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"), "Noto Sans CJK SC")
rename(sc, "Microsoft YaHei"); sc.save(f"{out}/msyh.otf")
reg.append('"Microsoft YaHei (TrueType)"="msyh.otf"')
open("/tmp/fonts.reg", "w").write("\r\n".join(reg) + "\r\n")
