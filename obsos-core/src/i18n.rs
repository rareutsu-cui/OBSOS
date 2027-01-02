//! Язык интерфейса: русский, английский или японский.
//!
//! __ja__: 日本語は `ja.tsv`(英語 → 日本語)から引く。値を差し込む文は
//! `tf!("ru", "en" => "日本語", …)` のように、その場に書く。訳がない文は英語。
//!
//! Обе версии строки стоят рядом в коде — без словарей и ключей:
//!
//! ```ignore
//! ui.button(t("Новая вкладка", "New tab"));
//! let text = tf!("Сайт {host} просит доступ к {what}.", "Site {host} wants access to {what}.");
//! ```
//!
//! Настройка `language`: `auto` (как в системе), `ru`, `en`, `ja`. Меняется на
//! ходу: оболочка рисуется заново каждый кадр, страницы `obsos://` — при
//! следующей загрузке.

/// __ja__: 日本語版の番号。インストーラーの版もここから作る。
pub const JA_BUILD: &str = "001.9.1-mac";

use std::collections::HashMap;
use std::sync::OnceLock;
use std::sync::atomic::{AtomicU8, Ordering};

const RU: u8 = 0;
const EN: u8 = 1;
const JA: u8 = 2;

static LANG: AtomicU8 = AtomicU8::new(RU);

/// 英語 → 日本語。
pub fn dictionary() -> &'static HashMap<&'static str, &'static str> {
    static DICTIONARY: OnceLock<HashMap<&'static str, &'static str>> = OnceLock::new();
    DICTIONARY.get_or_init(|| {
        let lines = include_str!("ja.tsv").lines().filter(|l| !l.starts_with('#')).filter_map(|l| l.split_once('\t'));
        // 訳は終了まで使うので、Mac向けに直した分は解放しない(数十行だけ)。
        lines.map(|(en, ja)| (en, if cfg!(target_os = "macos") && ja.contains("Ctrl") { &*keys(ja).into_owned().leak() } else { ja })).collect()
    })
}

/// __ja__: ショートカットの表記。Macでは `Ctrl+Shift+N` を `⇧⌘N` にする。
pub fn keys(text: &str) -> std::borrow::Cow<'_, str> {
    if cfg!(target_os = "macos") && text.contains("Ctrl") {
        text.replace("Ctrl+Shift+Q", "⌘Q").replace("Ctrl+Shift+", "⇧⌘").replace("Ctrl+", "⌘").replace("Ctrl", "⌘").into()
    } else {
        text.into()
    }
}

/// Сейчас японский.
pub fn ja() -> bool {
    LANG.load(Ordering::Relaxed) == JA
}

/// Не русский: английский или японский (для него английский — запасной).
pub fn en() -> bool {
    LANG.load(Ordering::Relaxed) != RU
}

/// `ru`, `en` или `ja` — для `<html lang>` и скриптов страниц настроек.
pub fn code() -> &'static str {
    match LANG.load(Ordering::Relaxed) {
        JA => "ja",
        EN => "en",
        _ => "ru",
    }
}

/// Строка на текущем языке.
pub fn t(ru: &'static str, en: &'static str) -> &'static str {
    match LANG.load(Ordering::Relaxed) {
        JA => dictionary().get(en).copied().unwrap_or(en),
        EN => en,
        _ => ru,
    }
}

/// То же для длинных текстов: японский стоит рядом, а не в `ja.tsv`.
pub fn t3(ru: &'static str, en: &'static str, ja: &'static str) -> &'static str {
    if self::ja() { ja } else { t(ru, en) }
}

/// Применить настройку `language` (`auto`, `ru`, `en`, `ja`).
pub fn apply(setting: &str) {
    let lang = match setting {
        "ru" => RU,
        "en" => EN,
        "ja" => JA,
        _ if system_is_japanese() => JA,
        _ if system_is_russian() => RU,
        _ => EN,
    };
    LANG.store(lang, Ordering::Relaxed);
}

/// __ja__: Macの表示言語(`ja-JP` など)。Finderから開いたアプリには
/// `LANG` がないので、システムの設定から読む。
#[cfg(target_os = "macos")]
fn mac_language() -> Option<&'static str> {
    static FOUND: std::sync::OnceLock<Option<String>> = std::sync::OnceLock::new();
    FOUND
        .get_or_init(|| {
            let out = std::process::Command::new("/usr/bin/defaults").args(["read", "-g", "AppleLanguages"]).output().ok()?;
            let text = String::from_utf8(out.stdout).ok()?;
            // `(\n    "ja-JP",\n    "en-JP"\n)` の先頭。1語だけなら引用符がない。
            let first = text.split([',', '(', ')', '"', '\n', ' ']).find(|w| !w.is_empty())?;
            Some(first.to_string())
        })
        .as_deref()
}

/// 言語を表す文字列。Macは表示言語、ほかは環境変数。
#[cfg(not(windows))]
fn system_language() -> Option<String> {
    #[cfg(target_os = "macos")]
    if let Some(lang) = mac_language() {
        return Some(lang.to_string());
    }
    ["LC_ALL", "LC_MESSAGES", "LANG"].iter().find_map(|v| std::env::var(v).ok().filter(|s| !s.is_empty()))
}

/// システムの言語が日本語。
fn system_is_japanese() -> bool {
    #[cfg(windows)]
    {
        #[link(name = "kernel32")]
        unsafe extern "system" {
            fn GetUserDefaultUILanguage() -> u16;
        }
        // SAFETY: 引数のない読み取りだけの関数。0x11 は日本語。
        (unsafe { GetUserDefaultUILanguage() } & 0x3ff) == 0x11
    }
    #[cfg(not(windows))]
    {
        system_language()
            .is_some_and(|lang| lang.starts_with("ja"))
    }
}

/// Язык системы — русский (или близкий, где русский понятнее английского).
fn system_is_russian() -> bool {
    #[cfg(windows)]
    {
        #[link(name = "kernel32")]
        unsafe extern "system" {
            fn GetUserDefaultUILanguage() -> u16;
        }
        // Основной язык — младшие 10 бит LANGID: 0x19 русский, 0x23
        // белорусский, 0x3f казахский.
        let primary = unsafe { GetUserDefaultUILanguage() } & 0x3ff;
        matches!(primary, 0x19 | 0x23 | 0x3f)
    }
    #[cfg(not(windows))]
    {
        // На freeos окружения нет — русский, как было всегда.
        if cfg!(target_os = "freeos") {
            return true;
        }
        system_language()
            .is_none_or(|lang| ["ru", "be", "kk"].iter().any(|p| lang.starts_with(p)))
    }
}

/// Строка с подстановками на текущем языке: обе версии — литералы `format!`.
#[macro_export]
macro_rules! tf {
    ($ru:literal, $en:literal => $ja:literal $(, $($arg:tt)*)?) => {
        if $crate::i18n::ja() { format!($ja $(, $($arg)*)?) } else { $crate::tf!($ru, $en $(, $($arg)*)?) }
    };
    ($ru:literal, $en:literal $(, $($arg:tt)*)?) => {
        if $crate::i18n::en() { format!($en $(, $($arg)*)?) } else { format!($ru $(, $($arg)*)?) }
    };
}

#[cfg(test)]
mod tests {
    use super::*;

    // Язык не переключается: настройка общая на процесс, а другие тесты
    // (размеры в загрузках) ждут русский.
    #[test]
    fn japanese_dictionary_is_clean() {
        let lines: Vec<&str> = include_str!("ja.tsv").lines().filter(|l| !l.starts_with('#')).collect();
        assert_eq!(dictionary().len(), lines.len(), "同じ英語が2回あるか、タブのない行がある");
        assert_eq!(dictionary().get("New tab"), Some(&"新しいタブ"));
    }

    #[test]
    fn russian_by_default() {
        assert_eq!(t("Да", "Yes"), "Да");
        let n = 3;
        assert_eq!(crate::tf!("{n} вкладки", "{n} tabs"), "3 вкладки");
        assert_eq!(code(), "ru");
    }
}
