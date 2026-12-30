//! __ja__: 通信セーブモード。画像と先読みを、通信が始まる前に取り消す
//! (`WebViewDelegate::load_web_resource`、広告のブロックと同じ場所)。
//!
//! 「押した画像だけ」は、ページに入れる小さなスクリプトで実現する。止めた
//! 画像を押すと、アドレスの末尾に印(`#obsos-load`)を付けて読み直す。印の
//! ある画像は止めない。`#` から後ろはサーバーへ送られない。
//!
//! 例外のサイトは `saver-allow.txt`(1行に1つ)に置く。

use std::collections::HashSet;
use std::path::{Path, PathBuf};
use std::rc::Rc;

use servo::user_contents::UserStyleSheet;
use servo::{UserContentManager, UserScript};

/// 押した画像に付ける印。
const MARK: &str = "obsos-load";

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Images {
    /// 画像は止めない(先読みだけ止める)。
    Show,
    /// 押した画像だけ読み込む。
    Click,
    /// すべて止める。
    None,
}

impl Images {
    pub fn from_id(id: &str) -> Images {
        match id {
            "show" => Images::Show,
            "none" => Images::None,
            _ => Images::Click,
        }
    }

    pub fn id(self) -> &'static str {
        match self {
            Images::Show => "show",
            Images::Click => "click",
            Images::None => "none",
        }
    }
}

pub struct Saver {
    pub enabled: bool,
    pub images: Images,
    pub allow: HashSet<String>,
    /// 今回の起動で止めた読み込みの数。
    pub stopped: u64,
    file: PathBuf,
    /// いまページに入れているスクリプトと見た目(外すときに要る)。
    attached: Option<(Rc<UserScript>, Rc<UserStyleSheet>)>,
}

impl Saver {
    pub fn load(dir: &Path, enabled: bool, images: Images) -> Saver {
        let file = dir.join("saver-allow.txt");
        let allow = std::fs::read_to_string(&file).unwrap_or_default().lines().map(|l| l.trim().to_ascii_lowercase()).filter(|l| !l.is_empty()).collect();
        Saver { enabled, images, allow, stopped: 0, file, attached: None }
    }

    /// 例外のサイトか(サブドメインも含む)。
    pub fn allows(&self, site: &str) -> bool {
        suffixes(site).any(|d| self.allow.contains(d))
    }

    /// 例外を入れる・外す。例外になったら `true`。
    pub fn toggle_site(&mut self, site: &str) -> bool {
        let site = site.trim_start_matches("www.").to_ascii_lowercase();
        let now = if self.allows(&site) {
            self.allow.retain(|a| !suffixes(&site).any(|d| d == a));
            false
        } else {
            self.allow.insert(site);
            true
        };
        self.store();
        now
    }

    pub fn clear_sites(&mut self) {
        self.allow.clear();
        self.store();
    }

    pub fn sites(&self) -> Vec<&str> {
        let mut list: Vec<&str> = self.allow.iter().map(String::as_str).collect();
        list.sort_unstable();
        list
    }

    fn store(&self) {
        let text: String = self.sites().iter().map(|d| format!("{d}\n")).collect();
        let _ = std::fs::write(&self.file, text);
    }

    /// この読み込みを止めるか。`page` はタブで開いているページ。
    pub fn stops(&self, url: &url::Url, page: Option<&url::Url>, image: bool, prefetch: bool) -> bool {
        if !self.enabled || !matches!(url.scheme(), "http" | "https") {
            return false;
        }
        if page.and_then(|p| p.host_str()).is_some_and(|s| self.allows(s)) {
            return false;
        }
        if prefetch {
            return true;
        }
        if !image || self.images == Images::Show {
            return false;
        }
        // タブの小さなアイコンは軽く、ないとタブを見分けにくい。
        if url.path().to_ascii_lowercase().contains("favicon") {
            return false;
        }
        // 画像そのものを開いたとき(ページのアドレス = 画像のアドレス)。
        if page.is_some_and(|p| p.as_str().split('#').next() == url.as_str().split('#').next()) {
            return false;
        }
        !(self.images == Images::Click && url.fragment() == Some(MARK))
    }

    /// 設定に合わせて、ページに入れるスクリプトを付け外しする。
    /// 効くのは次に開いた(読み直した)ページから。
    pub fn attach(&mut self, manager: &UserContentManager) {
        if let Some((script, style)) = self.attached.take() {
            manager.remove_script(script);
            manager.remove_stylesheet(style);
        }
        if !self.enabled || self.images != Images::Click {
            return;
        }
        let Ok(url) = url::Url::parse("obsos://style/saver.css") else { return };
        // ドメイン名だけなので、引用符で囲めばそのままJavaScriptの文字列になる。
        let skip: Vec<String> = self.sites().iter().map(|d| format!("{d:?}")).collect();
        let source = SCRIPT.replace("%SKIP%", &skip.join(",")).replace("%MARK%", MARK).replace("%TIP%", crate::i18n::t("Нажмите, чтобы загрузить картинку", "Click to load the image"));
        let script = Rc::new(UserScript::new(source, None));
        let style = Rc::new(UserStyleSheet::new(String::from(STYLE), url));
        manager.add_script(script.clone());
        manager.add_stylesheet(style.clone());
        self.attached = Some((script, style));
    }
}

/// `a.b.c` → `a.b.c`、`b.c`、`c`。
fn suffixes(host: &str) -> impl Iterator<Item = &str> {
    std::iter::successors(Some(host), |h| h.split_once('.').map(|(_, rest)| rest))
}

const STYLE: &str = "img[data-obsos-saver] { outline: 1px dashed #8a8a8a !important; outline-offset: -1px !important; \
background-color: rgba(128, 128, 128, 0.22) !important; cursor: pointer !important; min-width: 24px; min-height: 24px; }";

const SCRIPT: &str = r#"(function(){
if (window.__obsosSaver) return; window.__obsosSaver = 1;
var host = location.hostname, A = 'data-obsos-saver', M = '#%MARK%';
if ([%SKIP%].some(function(d){ return host === d || host.slice(-d.length - 1) === '.' + d; })) return;
function address(im){ return String(im.currentSrc || im.src || '').split('#')[0]; }
function stopped(im){ return !!(im && im.hasAttribute && im.hasAttribute(A)); }
addEventListener('error', function(e){
  var im = e.target;
  if (!(im instanceof HTMLImageElement) || !/^https?:/.test(address(im))) return;
  if (String(im.src).slice(-M.length) === M) return;
  im.setAttribute(A, '');
  if (!im.title) im.title = '%TIP%';
}, true);
addEventListener('load', function(e){ if (stopped(e.target)) e.target.removeAttribute(A); }, true);
function load(im){
  var to = address(im), box = im.closest('picture');
  if (box) box.querySelectorAll('source').forEach(function(s){ s.remove(); });
  im.removeAttribute('srcset'); im.removeAttribute('loading'); im.removeAttribute(A);
  if (im.title === '%TIP%') im.removeAttribute('title');
  im.src = to + M;
}
addEventListener('click', function(e){
  if (e.button) return;
  var im = stopped(e.target) ? e.target : null;
  if (!im && document.elementsFromPoint) im = document.elementsFromPoint(e.clientX, e.clientY).filter(stopped)[0];
  if (!im) return;
  e.preventDefault(); e.stopImmediatePropagation();
  load(im);
}, true);
})();"#;

#[cfg(test)]
mod tests {
    use super::*;

    fn saver(images: Images, allow: &[&str]) -> Saver {
        Saver { enabled: true, images, allow: allow.iter().map(|s| s.to_string()).collect(), stopped: 0, file: PathBuf::new(), attached: None }
    }

    fn stops(s: &Saver, url: &str, image: bool, prefetch: bool) -> bool {
        let page = url::Url::parse("https://www.site.example/list").unwrap();
        s.stops(&url::Url::parse(url).unwrap(), Some(&page), image, prefetch)
    }

    #[test]
    fn images_and_prefetch() {
        let click = saver(Images::Click, &[]);
        assert!(stops(&click, "https://cdn.example/a.jpg", true, false));
        assert!(!stops(&click, "https://cdn.example/a.jpg#obsos-load", true, false));
        assert!(stops(&click, "https://site.example/next", false, true));
        assert!(!stops(&click, "https://cdn.example/app.js", false, false));
        assert!(!stops(&click, "data:image/png;base64,AA", true, false));
        assert!(!stops(&click, "https://site.example/favicon.ico", true, false));
        assert!(!stops(&click, "https://www.site.example/list", true, false));
        let none = saver(Images::None, &[]);
        assert!(stops(&none, "https://cdn.example/a.jpg#obsos-load", true, false));
        let show = saver(Images::Show, &[]);
        assert!(!stops(&show, "https://cdn.example/a.jpg", true, false));
        assert!(stops(&show, "https://site.example/next", false, true));
    }

    #[test]
    fn exceptions() {
        assert!(!stops(&saver(Images::None, &["site.example"]), "https://cdn.example/a.jpg", true, false));
        assert!(stops(&saver(Images::None, &["te.example"]), "https://cdn.example/a.jpg", true, false));
        let mut off = saver(Images::None, &[]);
        off.enabled = false;
        assert!(!stops(&off, "https://cdn.example/a.jpg", true, true));
    }
}
