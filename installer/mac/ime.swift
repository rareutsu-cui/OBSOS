import Carbon
// 使える入力方式の一覧と、内蔵の日本語入力(ローマ字)への切り替え
let all = TISCreateInputSourceList(nil, true).takeRetainedValue() as! [TISInputSource]
func text(_ s: TISInputSource, _ k: CFString) -> String {
    guard let p = TISGetInputSourceProperty(s, k) else { return "" }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
}
for s in all where text(s, kTISPropertyInputSourceID).contains("Kotoeri") || text(s, kTISPropertyInputSourceID).contains("Japanese") {
    let id = text(s, kTISPropertyInputSourceID)
    var r = "", want = id.hasSuffix("Kotoeri.RomajiTyping") || id.hasSuffix("RomajiTyping.Japanese")
    if want { r = " enable \(TISEnableInputSource(s))"; if id.hasSuffix(".Japanese") { r += " select \(TISSelectInputSource(s))" } }
    print(id + r)
}
let now = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
print("now " + text(now, kTISPropertyInputSourceID))
