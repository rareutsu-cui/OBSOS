//! Службы Windows и Linux для оболочки: буфер обмена (arboard), окна выбора
//! файла и папки (rfd, в своём потоке — цикл браузера не ждёт), «Показать
//! в папке» (Проводник / xdg-open), внешний браузер (браузер системы по
//! умолчанию), новое окно OBSOS (та же программа с ключами).

use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::mpsc::{self, Receiver, TryRecvError};
use std::sync::Mutex;

use obsos_core::window::{DialogAnswer, FileDialog, PendingDialog, Platform, Window};

pub struct Desktop {
    clipboard: Mutex<Option<arboard::Clipboard>>,
}

impl Desktop {
    pub fn new() -> Desktop {
        let clipboard = arboard::Clipboard::new().map_err(|e| println!("browser: clipboard: {e}")).ok();
        Desktop { clipboard: Mutex::new(clipboard) }
    }
}

/// Окно выбора, открытое в своём потоке.
struct ThreadDialog(Receiver<Option<PathBuf>>);

impl PendingDialog for ThreadDialog {
    fn poll(&mut self) -> Option<DialogAnswer> {
        match self.0.try_recv() {
            Ok(Some(path)) => Some(DialogAnswer::Chosen(path.display().to_string())),
            Ok(None) | Err(TryRecvError::Disconnected) => Some(DialogAnswer::Cancelled),
            Err(TryRecvError::Empty) => None,
        }
    }
}

fn dialog(run: impl FnOnce() -> Option<PathBuf> + Send + 'static) -> Result<FileDialog, String> {
    let (tx, rx) = mpsc::channel();
    std::thread::Builder::new()
        .name(String::from("obsos-filedlg"))
        .spawn(move || {
            let _ = tx.send(run());
        })
        .map_err(|e| e.to_string())?;
    Ok(Box::new(ThreadDialog(rx)))
}

fn run_detached(command: &mut Command) -> Result<i64, String> {
    command.spawn().map(|c| c.id() as i64).map_err(|e| e.to_string())
}

impl Platform for Desktop {
    fn clipboard_set(&self, text: &str) {
        if let Some(c) = self.clipboard.lock().ok().as_mut().and_then(|c| c.as_mut()) {
            let _ = c.set_text(text.to_string());
        }
    }

    fn clipboard_get(&self) -> Option<String> {
        self.clipboard.lock().ok()?.as_mut()?.get_text().ok()
    }

    fn ui_font(&self) -> Option<Vec<u8>> {
        if !cfg!(windows) {
            return None;
        }
        let windows = std::env::var_os("SystemRoot").unwrap_or_else(|| "C:\\Windows".into());
        std::fs::read(Path::new(&windows).join("Fonts").join("segoeui.ttf")).ok()
    }

    fn ui_font_ja(&self) -> Option<(Vec<u8>, u32)> {
        // 上から順に、最初に見つかったもの。番号はTTC内の「UI」用の書体。
        let candidates: Vec<(PathBuf, u32)> = if cfg!(windows) {
            let windows = std::env::var_os("SystemRoot").unwrap_or_else(|| "C:\\Windows".into());
            let fonts = Path::new(&windows).join("Fonts");
            [("YuGothR.ttc", 1), ("YuGothM.ttc", 1), ("meiryo.ttc", 2), ("msgothic.ttc", 1)]
                .map(|(file, index)| (fonts.join(file), index))
                .to_vec()
        } else if cfg!(target_os = "macos") {
            ["/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc", "/System/Library/Fonts/Hiragino Sans W3.ttc"]
                .map(|file| (PathBuf::from(file), 0))
                .to_vec()
        } else {
            ["/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", "/usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc"]
                .map(|file| (PathBuf::from(file), 0))
                .to_vec()
        };
        candidates.into_iter().find_map(|(path, index)| {
            let data = std::fs::read(&path).ok()?;
            // 書体の数より大きい番号を渡すと描画側が止まるので、先に確かめる。
            let count = match data.get(..12)? {
                [b't', b't', b'c', b'f', _, _, _, _, n @ ..] => u32::from_be_bytes(n.try_into().ok()?),
                _ => 1,
            };
            let index = if index < count { index } else { 0 };
            println!("browser: japanese ui font {} #{index}", path.display());
            Some((data, index))
        })
    }

    fn utc_offset_minutes(&self) -> i32 {
        chrono::Local::now().offset().local_minus_utc() / 60
    }

    fn new_window(&self, args: &[&str]) -> Result<(), String> {
        let exe = std::env::current_exe().map_err(|e| e.to_string())?;
        run_detached(Command::new(exe).args(args)).map(|_| ())
    }

    fn show_in_folder(&self, path: &Path) -> Result<(), String> {
        if cfg!(windows) {
            let mut c = Command::new("explorer");
            if path.is_file() {
                c.arg(format!("/select,{}", path.display()));
            } else {
                c.arg(path);
            }
            run_detached(&mut c).map(|_| ())
        } else if cfg!(target_os = "macos") {
            let mut c = Command::new("/usr/bin/open");
            if path.is_file() {
                c.arg("-R");
            }
            run_detached(c.arg(path)).map(|_| ())
        } else {
            let dir = if path.is_file() { path.parent().unwrap_or(path) } else { path };
            run_detached(Command::new("xdg-open").arg(dir)).map(|_| ())
        }
    }

    fn chromium_installed(&self) -> bool {
        // «Открыть в Chromium» — браузер системы по умолчанию.
        true
    }

    fn open_in_chromium(&self, url: &str) -> Result<i64, String> {
        // Только веб: `rundll32 …FileProtocolHandler` по `file:` запустил бы
        // программу.
        if !url.starts_with("http://") && !url.starts_with("https://") {
            return Err(obsos_core::i18n::t("только веб-адреса", "web addresses only").to_string());
        }
        if cfg!(windows) {
            // Без cmd: знаки `&` в адресе не разбираются как команды.
            run_detached(Command::new("rundll32").arg("url.dll,FileProtocolHandler").arg(url)).map(|_| 0)
        } else {
            let opener = if cfg!(target_os = "macos") { "/usr/bin/open" } else { "xdg-open" };
            run_detached(Command::new(opener).arg(url)).map(|_| 0)
        }
    }

    fn save_dialog(&self, _owner: &Window, title: &str, dir: &str, name: &str) -> Result<FileDialog, String> {
        let (title, dir, name) = (title.to_string(), dir.to_string(), name.to_string());
        dialog(move || rfd::FileDialog::new().set_title(title).set_directory(dir).set_file_name(name).save_file())
    }

    fn folder_dialog(&self, _owner: &Window, title: &str, dir: &str) -> Result<FileDialog, String> {
        let (title, dir) = (title.to_string(), dir.to_string());
        dialog(move || rfd::FileDialog::new().set_title(title).set_directory(dir).pick_folder())
    }

    fn webrtc_available(&self) -> bool {
        cfg!(feature = "video")
    }

    #[cfg(feature = "native-media")]
    fn media_devices(&self) -> Option<std::sync::Arc<dyn obsos_core::media::MediaDevices>> {
        Some(std::sync::Arc::new(crate::media::DesktopMedia))
    }

    fn notice_path(&self) -> String {
        // Рядом с программой (раздача), иначе — из исходников.
        // __ja__: Macの.appでは `Contents/Resources` に置く。
        let near = std::env::current_exe().ok().and_then(|e| {
            let dir = e.parent()?;
            [dir.join("NOTICE.md"), dir.join("../Resources/NOTICE.md")].into_iter().find(|p| p.is_file())
        });
        match near {
            Some(p) => p.display().to_string(),
            None => String::from(concat!(env!("CARGO_MANIFEST_DIR"), "/../docs/NOTICE.md")),
        }
    }
}
