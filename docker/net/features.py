"""CPU描画(swgl)で、CSSの描き方をひととおり試すページを作る。1ページずつ開くので、
落ちたときにどれが原因かわかる。使い方: features.py <出力フォルダー>"""
import os
import sys

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
modes = "multiply screen overlay darken lighten color-dodge color-burn hard-light soft-light difference exclusion hue saturation color luminosity plus-lighter".split()
grad = "linear-gradient(45deg,#f80,#08f)"
box = '<div style="display:inline-block;margin:6px;width:110px;height:70px;{}">文字Aa</div>'
pages = {}
for m in modes:
    pages["blend-" + m] = (
        f'<div style="background:{grad};padding:12px">'
        + box.format(f"mix-blend-mode:{m};background:#3a7")
        + box.format(f"mix-blend-mode:{m};background:rgba(200,40,90,.6);border-radius:20px")
        + f'<span style="mix-blend-mode:{m};font-size:30px;color:#fd0">重ねる文字</span></div>'
        + box.format(f"background:{grad},#c33;background-blend-mode:{m}")
        + f'<div style="isolation:isolate;opacity:.7;transform:rotate(4deg);width:200px;background:#eee">{box.format(f"mix-blend-mode:{m};background:#36c")}</div>'
    )
pages["filters"] = "".join(box.format(f"background:{grad};filter:{f}") for f in "blur(4px)|brightness(1.5)|contrast(2)|grayscale(1)|hue-rotate(90deg)|invert(1)|opacity(.5)|saturate(3)|sepia(1)|drop-shadow(4px 4px 3px #000)|blur(2px) sepia(1)".split("|"))
pages["backdrop"] = f'<div style="background:{grad};padding:20px">' + "".join(box.format(f"backdrop-filter:{f};border:1px solid #fff") for f in ("blur(6px)", "invert(1)", "grayscale(1)")) + "</div>"
pages["gradients"] = "".join(box.format("background:" + g) for g in (
    grad, "radial-gradient(circle,#f00,#0f0,#00f)", "conic-gradient(red,yellow,lime,red)", "repeating-linear-gradient(20deg,#000 0 5px,#fff 5px 12px)",
    "repeating-radial-gradient(#000 0 4px,#fc0 4px 9px)", "repeating-conic-gradient(#000 0 10deg,#fff 10deg 20deg)", "linear-gradient(transparent,#000)"))
pages["shapes"] = "".join(box.format(c) for c in (
    "background:#39c;clip-path:circle(40%)", "background:#39c;clip-path:polygon(50% 0,100% 100%,0 100%)", "background:#39c;clip-path:inset(10px round 12px)",
    f"background:#39c;mask-image:{grad}", "border:6px dashed #c33;border-radius:14px", "border:6px dotted #c33", "border:9px double #c33", "border:9px groove #c93", "border:9px ridge #c93;border-radius:50%",
    "box-shadow:0 0 12px 4px #000", "box-shadow:inset 0 0 12px 4px #f00;border-radius:30px", "outline:4px dashed #0a0;outline-offset:3px",
    f"border:12px solid;border-image:{grad} 20", "overflow:hidden;border-radius:30px 5px;background:#fc9"))
pages["transforms"] = "".join(box.format("background:#fc6;" + c) for c in (
    "transform:rotate(30deg)", "transform:skew(20deg)", "transform:scale(.3)", "transform:perspective(200px) rotateY(50deg)", "transform:perspective(100px) rotateX(60deg) translateZ(-40px)",
    "transform:rotate(12deg);overflow:hidden;border-radius:20px", "will-change:transform", "transform:rotate(8deg);filter:blur(1px)", "transform:perspective(200px) rotateY(180deg);backface-visibility:hidden"))
pages["text"] = "".join(f'<p style="font-size:22px;{c}">日本語 العربية Русский Abc 😀 ﬁ</p>' for c in (
    "text-shadow:2px 2px 3px #f00", "text-decoration:underline wavy #f00", "text-decoration:line-through dotted 3px", f"background:{grad};background-clip:text;color:transparent", "letter-spacing:4px;font-style:italic;font-weight:900",
    "opacity:.4", "transform:rotate(3deg)", "writing-mode:vertical-rl;height:120px", "-webkit-text-stroke:1px red", "filter:drop-shadow(1px 1px 1px #000)"))
pages["animation"] = f'<style>@keyframes a{{to{{transform:rotate(360deg) scale(.5);opacity:.2;filter:hue-rotate(180deg)}}}}</style>' + box.format(f"background:{grad};animation:a 1s infinite alternate") + box.format("background:#3a7;mix-blend-mode:multiply;animation:a .7s infinite")
pages["canvas-svg"] = """<canvas id=c width=300 height=120></canvas><svg width=300 height=120><defs><filter id=f><feGaussianBlur stdDeviation=3 /></filter><linearGradient id=g><stop stop-color=red /><stop offset=1 stop-color=blue /></linearGradient></defs>
<circle cx=60 cy=60 r=40 fill="url(#g)" filter="url(#f)" /><rect x=120 y=20 width=80 height=60 rx=12 fill="url(#g)" style="mix-blend-mode:multiply" /><text x=20 y=110>日本語</text></svg>
<script>var x=document.getElementById('c').getContext('2d');x.fillStyle='#08c';x.fillRect(10,10,80,60);x.globalCompositeOperation='multiply';x.fillStyle='#fc0';x.fillRect(50,30,90,60);x.shadowBlur=8;x.shadowColor='#000';x.beginPath();x.arc(200,60,40,0,7);x.fill();</script>"""
pages["form"] = '<input value="日本語"><input type=checkbox checked><input type=radio checked><input type=range><input type=color><progress value=.4></progress><meter value=.6></meter><select><option>一</option></select><textarea>文章</textarea><button>押す</button><details open><summary>詳細</summary>本文</details><table border=1 style="border-collapse:collapse"><tr><td>表</td><td>表</td></tr></table>'
for name, body in pages.items():
    with open(os.path.join(out, name + ".html"), "w", encoding="utf-8") as f:
        f.write(f"<!doctype html><meta charset=utf-8><title>F-{name}</title><body style='background:#fff'>{body}<div style='height:1500px'></div>{body}")
print("\n".join(pages))
