//! N8 Hotkeys 2: global hotkeys for N8's setup in a small native helper that
//! follows the Traybay contract 3 as a file-status app.
//!
//!   n8hotkeys.exe              run (the tray icon shows unless Traybay hosts it)
//!   n8hotkeys.exe --no-tray    run without the icon (also -NoTray)
//!   n8hotkeys.exe --stop       ask the running N8 Hotkeys to stop; exit 0 once it has
//!   n8hotkeys.exe --version
//!
//! Hotkeys (all Ctrl+Alt, registered with MOD_NOREPEAT, and all doing nothing
//! while Battlefield 6 is the foreground window): R OBS, X Chrome, Z terminals,
//! D Discord, Q ChatGPT, O audio output. Same behavior as the PowerShell worker
//! 1.8.0; it shares that worker's single-instance mutex, stop event and log.

#![windows_subsystem = "windows"]

mod actions;
mod audio;
mod contract;
mod log;

use std::cell::RefCell;
use std::collections::VecDeque;
use std::path::{Path, PathBuf};

use serde_json::{json, Value};
use windows::core::PCWSTR;
use windows::Win32::Foundation::{
    CloseHandle, GetLastError, ERROR_ALREADY_EXISTS, HANDLE, HWND, LPARAM, LRESULT, POINT,
    WAIT_OBJECT_0, WPARAM,
};
use windows::Win32::System::Com::{CoInitializeEx, COINIT_APARTMENTTHREADED};
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::Threading::{
    CreateEventW, CreateMutexW, GetCurrentProcessId, OpenEventW, OpenMutexW, ResetEvent, SetEvent,
    EVENT_MODIFY_STATE, INFINITE, SYNCHRONIZATION_SYNCHRONIZE,
};
use windows::Win32::UI::Input::KeyboardAndMouse::{
    RegisterHotKey, UnregisterHotKey, MOD_ALT, MOD_CONTROL, MOD_NOREPEAT,
};
use windows::Win32::UI::Shell::{
    Shell_NotifyIconW, NIF_ICON, NIF_MESSAGE, NIF_TIP, NIM_ADD, NIM_DELETE, NIM_MODIFY,
    NOTIFYICONDATAW,
};
use windows::Win32::UI::WindowsAndMessaging::{
    AppendMenuW, CreatePopupMenu, CreateWindowExW, DefWindowProcW, DestroyMenu, DestroyWindow,
    DispatchMessageW, GetCursorPos, GetSystemMetrics, LoadIconW, LoadImageW,
    MsgWaitForMultipleObjects, PeekMessageW, PostMessageW, PostQuitMessage, RegisterClassW,
    RegisterWindowMessageW, SetForegroundWindow, SetTimer, TrackPopupMenu, TranslateMessage, HICON,
    IDI_APPLICATION, IMAGE_ICON, LR_LOADFROMFILE, MF_GRAYED, MF_SEPARATOR, MF_STRING, MSG,
    PM_REMOVE, QS_ALLINPUT, SM_CXSMICON, SM_CYSMICON, TPM_BOTTOMALIGN, TPM_RIGHTBUTTON,
    WINDOW_EX_STYLE, WM_APP, WM_CLOSE, WM_COMMAND, WM_CONTEXTMENU, WM_DESTROY, WM_ENDSESSION,
    WM_HOTKEY, WM_LBUTTONUP, WM_NULL, WM_QUERYENDSESSION, WM_QUIT, WM_RBUTTONUP, WM_TIMER,
    WNDCLASSW, WS_EX_TOOLWINDOW, WS_OVERLAPPED,
};

use contract::{Lease, LeaseState, Sampler};

pub const VERSION: &str = env!("CARGO_PKG_VERSION");
const ID: &str = "n8hotkeys";
const MUTEX: &str = "Local\\N8Hotkeys_SingleInstance";
const STOP_EVENT: &str = "Local\\N8Hotkeys_StopRequest";

/// The mutex or event name. Tests only: N8HOTKEYS_INSTANCE ([a-z0-9], up to
/// 16) gives a scratch copy its own names, so it can run beside the real one
/// (its hotkeys then fail as taken, which is a test of that too).
fn named(base: &str) -> String {
    match std::env::var("N8HOTKEYS_INSTANCE") {
        Ok(suffix)
            if !suffix.is_empty()
                && suffix.len() <= 16
                && suffix
                    .chars()
                    .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit()) =>
        {
            format!("{base}_{suffix}")
        }
        _ => base.to_string(),
    }
}
const WM_DRAIN: u32 = WM_APP + 1;
const WM_TRAY: u32 = WM_APP + 2;
const MENU_LOG: usize = 10;
const MENU_QUIT: usize = 11;
const TIMER_TICK: usize = 1;

struct Binding {
    id: i32,
    key: &'static str,
    vk: u32,
    action: &'static str,
    /// None until registration was tried; Some(Ok) or Some(Err(reason)).
    result: Option<Result<(), String>>,
}

fn bindings() -> Vec<Binding> {
    let table: [(&str, u8, &str); 6] = [
        (
            "Ctrl+Alt+R",
            b'R',
            "OBS: bring forward, minimize when focused",
        ),
        ("Ctrl+Alt+X", b'X', "Open or cycle Chrome windows"),
        ("Ctrl+Alt+Z", b'Z', "Show terminals, then hide them"),
        (
            "Ctrl+Alt+D",
            b'D',
            "Discord: bring forward, close to tray when focused",
        ),
        ("Ctrl+Alt+Q", b'Q', "Open ChatGPT"),
        ("Ctrl+Alt+O", b'O', "Switch audio output"),
    ];
    table
        .iter()
        .enumerate()
        .map(|(i, (key, vk, action))| Binding {
            id: i as i32 + 1,
            key,
            vk: u32::from(*vk),
            action,
            result: None,
        })
        .collect()
}

struct App {
    hwnd: HWND,
    bindings: Vec<Binding>,
    actions: actions::Actions,
    audio: (String, String),
    lease: Lease,
    lease_state: LeaseState,
    no_tray: bool,
    icon: HICON,
    icon_shown: bool,
    sampler: Sampler,
    status_path: PathBuf,
    stopping: bool,
    last_state: String,
    exit_reason: String,
}

thread_local! {
    static APP: RefCell<Option<App>> = const { RefCell::new(None) };
    static QUEUE: RefCell<VecDeque<i32>> = const { RefCell::new(VecDeque::new()) };
    static TASKBAR_CREATED: RefCell<u32> = const { RefCell::new(0) };
}

fn with_app<R>(f: impl FnOnce(&mut App) -> R) -> Option<R> {
    APP.with(|cell| {
        cell.try_borrow_mut()
            .ok()
            .and_then(|mut app| app.as_mut().map(f))
    })
}

fn install_dir() -> PathBuf {
    let exe = std::env::current_exe().unwrap_or_default();
    let folder = exe.parent().map(Path::to_path_buf).unwrap_or_default();
    // Installed as n8hotkeys\bin\n8hotkeys.exe; the module folder is the parent.
    if folder
        .file_name()
        .is_some_and(|n| n.eq_ignore_ascii_case("bin"))
    {
        folder.parent().map(Path::to_path_buf).unwrap_or(folder)
    } else {
        folder
    }
}

fn load_icon(dir: &Path) -> HICON {
    let path = contract::wide(&dir.join("config").join("n8hotkeys.ico").to_string_lossy());
    unsafe {
        let (cx, cy) = (GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON));
        match LoadImageW(
            None,
            PCWSTR(path.as_ptr()),
            IMAGE_ICON,
            cx,
            cy,
            LR_LOADFROMFILE,
        ) {
            Ok(handle) => HICON(handle.0),
            Err(_) => LoadIconW(None, IDI_APPLICATION).unwrap_or_default(),
        }
    }
}

fn copy_into(target: &mut [u16], text: &str) {
    let wide: Vec<u16> = text.encode_utf16().take(target.len() - 1).collect();
    target[..wide.len()].copy_from_slice(&wide);
    target[wide.len()] = 0;
}

impl App {
    fn icon_wanted(&self) -> bool {
        !self.no_tray && !self.stopping && self.lease_state == LeaseState::Own
    }

    fn notify_data(&self, tip: &str) -> NOTIFYICONDATAW {
        let mut data = NOTIFYICONDATAW {
            cbSize: std::mem::size_of::<NOTIFYICONDATAW>() as u32,
            hWnd: self.hwnd,
            uID: 1,
            uFlags: NIF_ICON | NIF_MESSAGE | NIF_TIP,
            uCallbackMessage: WM_TRAY,
            hIcon: self.icon,
            ..Default::default()
        };
        copy_into(&mut data.szTip, tip);
        data
    }

    /// Shows or hides the icon to match the lease; `force` re-adds it (after
    /// Explorer restarts).
    fn update_icon(&mut self, force: bool) {
        let want = self.icon_wanted();
        let (_, summary, _) = self.describe();
        let tip = format!("N8 Hotkeys - {summary}");
        unsafe {
            if want && (!self.icon_shown || force) {
                self.icon_shown = Shell_NotifyIconW(NIM_ADD, &self.notify_data(&tip)).as_bool()
                    || self.icon_shown;
            } else if want {
                let _ = Shell_NotifyIconW(NIM_MODIFY, &self.notify_data(&tip));
            } else if self.icon_shown {
                let _ = Shell_NotifyIconW(NIM_DELETE, &self.notify_data(""));
                self.icon_shown = false;
            }
        }
    }

    fn register(&mut self) {
        for binding in &mut self.bindings {
            let ok = unsafe {
                RegisterHotKey(
                    Some(self.hwnd),
                    binding.id,
                    MOD_CONTROL | MOD_ALT | MOD_NOREPEAT,
                    binding.vk,
                )
            };
            binding.result = Some(match ok {
                Ok(()) => {
                    log::info(&format!("Hotkey registered: {}", binding.key));
                    Ok(())
                }
                Err(e) => {
                    let code = e.code().0 as u32 & 0xFFFF;
                    let reason = if code == 1409 {
                        format!("Another app already uses {}", binding.key)
                    } else {
                        format!("Error {code}: {}", e.message())
                    };
                    log::error(&format!(
                        "Hotkey registration failed: {} ({code}: {})",
                        binding.key,
                        e.message()
                    ));
                    Err(reason)
                }
            });
        }
    }

    fn unregister(&mut self) {
        for binding in &self.bindings {
            if matches!(binding.result, Some(Ok(()))) {
                unsafe {
                    let _ = UnregisterHotKey(Some(self.hwnd), binding.id);
                }
            }
        }
    }

    fn read_audio(&mut self) {
        self.audio = match audio::current_device() {
            Ok(device) => (
                "ready".into(),
                format!(
                    "Now: {}; Ctrl+Alt+O switches to {}",
                    device.name,
                    audio::next_name(&device.name, &audio::DEVICES)
                ),
            ),
            Err(e) => (
                "failed".into(),
                format!("Could not read the playback device: {e}"),
            ),
        };
    }

    fn handle(&mut self, id: i32) {
        let Some(key) = self.bindings.iter().find(|b| b.id == id).map(|b| b.key) else {
            return;
        };
        log::info(&format!("Hotkey pressed: {key}"));
        if actions::battlefield_in_front() {
            log::info(&format!("Hotkey blocked because BF6 is foreground: {key}"));
            return;
        }
        match key {
            "Ctrl+Alt+R" => self.actions.obs(),
            "Ctrl+Alt+X" => self.actions.chrome(),
            "Ctrl+Alt+Z" => self.actions.terminals(),
            "Ctrl+Alt+D" => self.actions.discord(),
            "Ctrl+Alt+Q" => self.actions.chatgpt(),
            "Ctrl+Alt+O" => {
                match audio::toggle() {
                    Ok((from, to)) => log::info(&format!("Audio toggle: {from} -> {to}")),
                    Err(reason) => log::error(&format!("Audio output toggle failed: {reason}")),
                }
                self.read_audio();
                self.write_status();
            }
            _ => {}
        }
    }

    /// The contract state, the hub row's line and why.
    fn describe(&self) -> (&'static str, String, Option<String>) {
        if self.stopping {
            return ("busy", "Stopping".into(), None);
        }
        if self.bindings.iter().any(|b| b.result.is_none()) {
            return ("starting", "Registering hotkeys".into(), None);
        }
        let failed: Vec<&Binding> = self
            .bindings
            .iter()
            .filter(|b| matches!(b.result, Some(Err(_))))
            .collect();
        let audio_bad = self.audio.0 == "failed";
        let total = self.bindings.len();
        let mut parts = Vec::new();
        parts.push(match failed.len() {
            0 => format!("{total} of {total} hotkeys registered"),
            1 => format!("{} not registered", failed[0].key),
            n => format!("{n} of {total} hotkeys not registered"),
        });
        if audio_bad {
            parts.push("audio switching unavailable".into());
        }
        let mut reasons: Vec<String> = failed
            .iter()
            .map(|b| {
                format!(
                    "{}: {}",
                    b.key,
                    b.result
                        .as_ref()
                        .and_then(|r| r.as_ref().err())
                        .cloned()
                        .unwrap_or_default()
                )
            })
            .collect();
        if audio_bad {
            reasons.push(self.audio.1.clone());
        }
        let state = if failed.is_empty() && !audio_bad {
            "ready"
        } else {
            "degraded"
        };
        (
            state,
            parts.join("; "),
            if reasons.is_empty() {
                None
            } else {
                Some(reasons.join("; "))
            },
        )
    }

    fn status_document(&mut self) -> Value {
        let (state, summary, detail) = self.describe();
        let mut components: Vec<Value> = self
            .bindings
            .iter()
            .map(|b| {
                let (state, detail) = match &b.result {
                    None => ("starting", b.action.to_string()),
                    Some(Ok(())) => ("ready", b.action.to_string()),
                    Some(Err(reason)) => ("failed", reason.clone()),
                };
                json!({ "id": b.key.to_ascii_lowercase().replace('+', "-"), "name": b.key, "state": state, "detail": clip(&detail, 300) })
            })
            .collect();
        components.push(json!({ "id": "audio-output", "name": "Audio output", "state": self.audio.0, "detail": clip(&self.audio.1, 300) }));
        let me = contract::process_facts(unsafe { GetCurrentProcessId() });
        let mut document = json!({
            "contract": 3,
            "id": ID,
            "version": VERSION,
            "updatedAt": log::timestamp(log::now_ms()),
            "pid": unsafe { GetCurrentProcessId() },
            "pidStartedAt": log::timestamp(me.map(|f| f.started_ms).unwrap_or(0)),
            "state": state,
            "summary": clip(&summary, 120),
            "components": components,
            "resources": self.sampler.sample(),
        });
        if let Some(detail) = detail {
            document["detail"] = json!(clip(&detail, 300));
        }
        // Every stop is on purpose (its own --stop, Quit, the end of the
        // session): the last status says so, so Traybay records a stop, not a
        // crash to restart (Traybay contract 3, section 5.5). A crash never
        // gets here.
        if self.stopping {
            document["exiting"] = json!(true);
        }
        document
    }

    fn write_status(&mut self) {
        let document = self.status_document();
        let state = document["state"].as_str().unwrap_or_default().to_string();
        if state != self.last_state {
            log::info(&format!(
                "Status: {state} ({})",
                document["summary"].as_str().unwrap_or_default()
            ));
            self.last_state = state;
        }
        if !contract::write_atomic(&self.status_path, &document.to_string()) {
            log::warn("Could not write the Traybay status file");
        }
    }

    fn tick(&mut self) {
        let next = self.lease.check();
        if next != self.lease_state {
            log::info(&format!("Host lease: {}", lease_name(next)));
            self.lease_state = next;
        }
        self.update_icon(false);
        self.write_status();
    }

    fn show_menu(&mut self) {
        let (_, summary, _) = self.describe();
        unsafe {
            let Ok(menu) = CreatePopupMenu() else { return };
            let status = contract::wide(&clip(&summary, 60));
            let _ = AppendMenuW(menu, MF_STRING | MF_GRAYED, 0, PCWSTR(status.as_ptr()));
            let _ = AppendMenuW(menu, MF_SEPARATOR, 0, PCWSTR::null());
            let open = contract::wide("Open log");
            let _ = AppendMenuW(menu, MF_STRING, MENU_LOG, PCWSTR(open.as_ptr()));
            let quit = contract::wide("Quit N8 Hotkeys");
            let _ = AppendMenuW(menu, MF_STRING, MENU_QUIT, PCWSTR(quit.as_ptr()));
            let mut point = POINT::default();
            let _ = GetCursorPos(&mut point);
            // The menu closes when the user clicks elsewhere only if our window is in front.
            let _ = SetForegroundWindow(self.hwnd);
            let _ = TrackPopupMenu(
                menu,
                TPM_RIGHTBUTTON | TPM_BOTTOMALIGN,
                point.x,
                point.y,
                Some(0),
                self.hwnd,
                None,
            );
            let _ = PostMessageW(Some(self.hwnd), WM_NULL, WPARAM(0), LPARAM(0));
            let _ = DestroyMenu(menu);
        }
    }

    fn stop(&mut self, reason: &str) {
        if self.stopping {
            return;
        }
        self.stopping = true;
        self.exit_reason = reason.to_string();
        unsafe { PostQuitMessage(0) };
    }
}

fn lease_name(state: LeaseState) -> &'static str {
    match state {
        LeaseState::Hosted => "hosted",
        LeaseState::Own => "own",
        LeaseState::Waiting => "waiting",
    }
}

fn clip(text: &str, max: usize) -> String {
    if text.chars().count() <= max {
        return text.to_string();
    }
    let mut out: String = text.chars().take(max - 3).collect();
    out.push_str("...");
    out
}

fn drain() {
    loop {
        let Some(id) = QUEUE.with(|q| q.borrow_mut().pop_front()) else {
            return;
        };
        // Busy (a handler pumping messages): it drains the rest when it returns.
        if with_app(|app| app.handle(id)).is_none() {
            QUEUE.with(|q| q.borrow_mut().push_front(id));
            return;
        }
    }
}

unsafe extern "system" fn window_proc(
    hwnd: HWND,
    message: u32,
    wparam: WPARAM,
    lparam: LPARAM,
) -> LRESULT {
    let taskbar_created = TASKBAR_CREATED.with(|t| *t.borrow());
    match message {
        WM_HOTKEY => {
            QUEUE.with(|q| q.borrow_mut().push_back(wparam.0 as i32));
            let _ = PostMessageW(Some(hwnd), WM_DRAIN, WPARAM(0), LPARAM(0));
            LRESULT(0)
        }
        WM_DRAIN => {
            drain();
            LRESULT(0)
        }
        WM_TIMER if wparam.0 == TIMER_TICK => {
            with_app(App::tick);
            LRESULT(0)
        }
        WM_TRAY => {
            let event = (lparam.0 & 0xFFFF) as u32;
            if event == WM_RBUTTONUP || event == WM_LBUTTONUP || event == WM_CONTEXTMENU {
                with_app(App::show_menu);
            }
            LRESULT(0)
        }
        WM_COMMAND => {
            match wparam.0 & 0xFFFF {
                MENU_LOG => {
                    if let Some(path) = log::path() {
                        actions::launch("notepad.exe", &format!("\"{}\"", path.display()));
                    }
                }
                MENU_QUIT => {
                    with_app(|app| app.stop("quit from the tray icon"));
                }
                _ => {}
            }
            LRESULT(0)
        }
        WM_QUERYENDSESSION => LRESULT(1),
        WM_ENDSESSION => {
            if wparam.0 != 0 {
                with_app(|app| app.stop("closed: session ending"));
            }
            LRESULT(0)
        }
        WM_CLOSE => {
            with_app(|app| app.stop("closed"));
            LRESULT(0)
        }
        WM_DESTROY => LRESULT(0),
        _ if taskbar_created != 0 && message == taskbar_created => {
            with_app(|app| app.update_icon(true));
            LRESULT(0)
        }
        _ => DefWindowProcW(hwnd, message, wparam, lparam),
    }
}

/// --stop: set the stop event and wait for the running instance to let go
/// of its mutex. 0 once it has stopped (or was not running), 1 otherwise.
fn request_stop() -> i32 {
    let (mutex_name, event_name) = (
        contract::wide(&named(MUTEX)),
        contract::wide(&named(STOP_EVENT)),
    );
    let running = || unsafe {
        match OpenMutexW(
            SYNCHRONIZATION_SYNCHRONIZE,
            false,
            PCWSTR(mutex_name.as_ptr()),
        ) {
            Ok(handle) => {
                let _ = CloseHandle(handle);
                true
            }
            Err(_) => false,
        }
    };
    if !running() {
        return 0;
    }
    match unsafe { OpenEventW(EVENT_MODIFY_STATE, false, PCWSTR(event_name.as_ptr())) } {
        Ok(event) => unsafe {
            let _ = SetEvent(event);
            let _ = CloseHandle(event);
        },
        Err(_) => return 1,
    }
    for _ in 0..50 {
        if !running() {
            return 0;
        }
        std::thread::sleep(std::time::Duration::from_millis(100));
    }
    1
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let has = |names: &[&str]| {
        args.iter()
            .any(|a| names.iter().any(|n| a.eq_ignore_ascii_case(n)))
    };
    if has(&["--version", "-Version"]) {
        println!("n8hotkeys {VERSION}");
        return;
    }
    let dir = install_dir();
    log::init(&dir.join("logs").join("n8hotkeys.log"));
    std::panic::set_hook(Box::new(|info| {
        log::error(&format!("N8 Hotkeys crashed: {info}"))
    }));
    if has(&["--stop", "-Stop"]) {
        std::process::exit(request_stop());
    }
    let no_tray = has(&["--no-tray", "-NoTray"]);
    std::process::exit(run(&dir, no_tray));
}

fn run(dir: &Path, no_tray: bool) -> i32 {
    unsafe {
        // One instance, shared with the PowerShell worker: the second one exits.
        let mutex_name = contract::wide(&named(MUTEX));
        let mutex = CreateMutexW(None, true, PCWSTR(mutex_name.as_ptr()));
        if mutex.is_err() || GetLastError() == ERROR_ALREADY_EXISTS {
            log::warn("Another N8 Hotkeys instance is already running; exiting this one.");
            return 0;
        }
        let _ = CoInitializeEx(None, COINIT_APARTMENTTHREADED);
        log::info(&format!(
            "Hotkeys started (version {VERSION}, pid {}, native helper)",
            GetCurrentProcessId()
        ));

        let event_name = contract::wide(&named(STOP_EVENT));
        let stop_event: HANDLE = match CreateEventW(None, true, false, PCWSTR(event_name.as_ptr()))
        {
            Ok(event) => {
                let _ = ResetEvent(event);
                event
            }
            Err(e) => {
                log::warn(&format!(
                    "Stop event unavailable ({e}); Traybay will have to force-stop this worker"
                ));
                HANDLE::default()
            }
        };

        let instance = GetModuleHandleW(None).unwrap_or_default();
        let class_name = contract::wide("N8HotkeysHelper");
        let class = WNDCLASSW {
            lpfnWndProc: Some(window_proc),
            hInstance: instance.into(),
            lpszClassName: PCWSTR(class_name.as_ptr()),
            ..Default::default()
        };
        RegisterClassW(&class);
        let title = contract::wide("N8 Hotkeys");
        let hwnd = match CreateWindowExW(
            WINDOW_EX_STYLE(WS_EX_TOOLWINDOW.0),
            PCWSTR(class_name.as_ptr()),
            PCWSTR(title.as_ptr()),
            WS_OVERLAPPED,
            0,
            0,
            0,
            0,
            None,
            None,
            Some(instance.into()),
            None,
        ) {
            Ok(hwnd) => hwnd,
            Err(e) => {
                log::error(&format!("Could not create the hotkey window: {e}"));
                return 1;
            }
        };
        let taskbar = contract::wide("TaskbarCreated");
        TASKBAR_CREATED
            .with(|t| *t.borrow_mut() = RegisterWindowMessageW(PCWSTR(taskbar.as_ptr())));

        let run_dir = contract::run_directory();
        contract::ensure_run_directory(&run_dir);
        let mut lease = Lease::new(ID, &run_dir);
        let lease_state = lease.check();
        log::info(&format!("Host lease: {}", lease_name(lease_state)));
        let mut app = App {
            hwnd,
            bindings: bindings(),
            actions: actions::Actions::default(),
            audio: ("starting".into(), "Reading the playback device".into()),
            lease,
            lease_state,
            no_tray,
            icon: load_icon(dir),
            icon_shown: false,
            sampler: Sampler::new(GetCurrentProcessId(), 5),
            status_path: run_dir.join(format!("{ID}.status.json")),
            stopping: false,
            last_state: String::new(),
            exit_reason: String::new(),
        };
        app.write_status();
        app.register();
        app.read_audio();
        app.update_icon(false);
        app.write_status();
        APP.with(|cell| *cell.borrow_mut() = Some(app));
        let _ = SetTimer(Some(hwnd), TIMER_TICK, 5000, None);

        // The message loop, also waiting on the stop event.
        let handles = [stop_event];
        let mut message = MSG::default();
        'outer: loop {
            let wait = if stop_event.is_invalid() {
                MsgWaitForMultipleObjects(None, false, INFINITE, QS_ALLINPUT)
            } else {
                MsgWaitForMultipleObjects(Some(&handles), false, INFINITE, QS_ALLINPUT)
            };
            if !stop_event.is_invalid() && wait == WAIT_OBJECT_0 {
                with_app(|app| app.stop("stop requested"));
            }
            while PeekMessageW(&mut message, None, 0, 0, PM_REMOVE).as_bool() {
                if message.message == WM_QUIT {
                    break 'outer;
                }
                let _ = TranslateMessage(&message);
                DispatchMessageW(&message);
            }
        }

        let reason = APP.with(|cell| {
            let mut slot = cell.borrow_mut();
            let app = slot.as_mut().expect("app");
            app.unregister();
            app.update_icon(false);
            app.write_status();
            app.exit_reason.clone()
        });
        let _ = DestroyWindow(hwnd);
        log::info(&format!("Hotkeys exited ({reason})"));
        if !stop_event.is_invalid() {
            let _ = CloseHandle(stop_event);
        }
        if let Ok(mutex) = mutex {
            let _ = CloseHandle(mutex);
        }
        0
    }
}
