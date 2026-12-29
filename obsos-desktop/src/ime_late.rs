//! __ja__: 変換が終わった後に届く確定文字を拾う(Windows)。
//!
//! winitは `WM_IME_ENDCOMPOSITION` の後の `WM_IME_COMPOSITION` を捨てる。
//! Wineは、変換せずにEnterを押したときなどに、この順で確定文字を送る。
//! 窓の手続きを一段かぶせ、winitが捨てる分だけを受け取る。

use std::cell::RefCell;
use std::ffi::c_void;
use std::sync::atomic::{AtomicIsize, Ordering};

type Handle = *mut c_void;

#[link(name = "user32")]
unsafe extern "system" {
    fn SetWindowLongPtrW(hwnd: Handle, index: i32, value: isize) -> isize;
    fn CallWindowProcW(previous: isize, hwnd: Handle, msg: u32, wparam: usize, lparam: isize) -> isize;
}

#[link(name = "imm32")]
unsafe extern "system" {
    fn ImmGetContext(hwnd: Handle) -> Handle;
    fn ImmReleaseContext(hwnd: Handle, himc: Handle) -> i32;
    fn ImmGetCompositionStringW(himc: Handle, index: u32, buffer: *mut c_void, size: u32) -> i32;
}

const GWLP_WNDPROC: i32 = -4;
const WM_IME_STARTCOMPOSITION: u32 = 0x010D;
const WM_IME_ENDCOMPOSITION: u32 = 0x010E;
const WM_IME_COMPOSITION: u32 = 0x010F;
const GCS_RESULTSTR: u32 = 0x0800;

/// winitの窓の手続き。どの窓も同じクラスなので1つでよい。
static WINIT: AtomicIsize = AtomicIsize::new(0);

#[derive(Default)]
struct State {
    /// 変換中の窓。
    active: Option<usize>,
    /// 終了と同時にwinitが確定した文字。同じものが後から来ても拾わない。
    at_end: Option<String>,
    texts: Vec<(usize, String)>,
}

thread_local! {
    static STATE: RefCell<State> = RefCell::new(State::default());
}

/// 窓を作った直後に、その窓のスレッドで一度だけ呼ぶ。
pub fn attach(hwnd: usize) {
    let hook: unsafe extern "system" fn(Handle, u32, usize, isize) -> isize = proc;
    // SAFETY: `hwnd` はこのスレッドが作ったばかりの窓。`proc` はずっと有効。
    let before = unsafe { SetWindowLongPtrW(hwnd as Handle, GWLP_WNDPROC, hook as usize as isize) };
    if before != 0 && before != hook as usize as isize {
        WINIT.store(before, Ordering::Relaxed);
    }
}

/// 拾った文字と、その窓。
pub fn take() -> Vec<(usize, String)> {
    STATE.with(|s| s.try_borrow_mut().map(|mut s| std::mem::take(&mut s.texts)).unwrap_or_default())
}

fn result_text(hwnd: Handle) -> Option<String> {
    // SAFETY: 大きさを先に聞き、その分だけ受け取る。文脈は必ず返す。
    unsafe {
        let himc = ImmGetContext(hwnd);
        if himc.is_null() {
            return None;
        }
        let size = ImmGetCompositionStringW(himc, GCS_RESULTSTR, std::ptr::null_mut(), 0).max(0) as usize;
        let mut buffer = vec![0u16; size / 2];
        let got = ImmGetCompositionStringW(himc, GCS_RESULTSTR, buffer.as_mut_ptr().cast(), (buffer.len() * 2) as u32);
        ImmReleaseContext(hwnd, himc);
        buffer.truncate(got.max(0) as usize / 2);
        (!buffer.is_empty()).then(|| String::from_utf16_lossy(&buffer))
    }
}

unsafe extern "system" fn proc(hwnd: Handle, msg: u32, wparam: usize, lparam: isize) -> isize {
    let id = hwnd as usize;
    match msg {
        WM_IME_STARTCOMPOSITION => STATE.with(|s| {
            if let Ok(mut s) = s.try_borrow_mut() {
                s.active = Some(id);
                s.at_end = None;
            }
        }),
        WM_IME_ENDCOMPOSITION => {
            let text = result_text(hwnd);
            STATE.with(|s| {
                if let Ok(mut s) = s.try_borrow_mut() {
                    s.active = None;
                    s.at_end = text;
                }
            });
        }
        WM_IME_COMPOSITION if lparam as u32 & GCS_RESULTSTR != 0 => {
            let text = result_text(hwnd);
            STATE.with(|s| {
                if let Ok(mut s) = s.try_borrow_mut() {
                    let known = s.at_end.take();
                    if s.active != Some(id) && text != known {
                        s.texts.extend(text.map(|t| (id, t)));
                    }
                }
            });
        }
        _ => {}
    }
    // SAFETY: `attach` が受け取った、元の手続き。
    unsafe { CallWindowProcW(WINIT.load(Ordering::Relaxed), hwnd, msg, wparam, lparam) }
}
