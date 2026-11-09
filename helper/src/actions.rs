//! What each hotkey does: the same behavior as the PowerShell worker 1.8.0
//! (`n8hotkeys.ps1`), port by port. Apps are launched through the shell
//! (Explorer runs the ShellExecute), so a launched Chrome or Discord is a
//! child of Explorer, as if started from the Start menu, not of N8 Hotkeys:
//! it never counts as N8 Hotkeys' memory and outlives it.

use std::collections::{HashMap, HashSet};

use windows::core::{Interface, BSTR, PCWSTR};
use windows::Win32::Foundation::{HWND, LPARAM, WPARAM};
use windows::Win32::System::Com::{
    CoCreateInstance, IDispatch, IServiceProvider, CLSCTX_LOCAL_SERVER,
};
use windows::Win32::System::Variant::VARIANT;
use windows::Win32::UI::Shell::{
    IShellBrowser, IShellDispatch2, IShellFolderViewDual, IShellView, IShellWindows,
    SID_STopLevelBrowser, ShellExecuteW, ShellWindows, SVGIO_BACKGROUND, SWC_DESKTOP,
    SWFO_NEEDDISPATCH,
};
use windows::Win32::UI::WindowsAndMessaging::{
    EnumWindows, GetForegroundWindow, GetWindowTextLengthW, GetWindowThreadProcessId, IsIconic,
    IsWindowVisible, PostMessageW, SetForegroundWindow, ShowWindow, SW_MINIMIZE, SW_RESTORE,
    SW_SHOWNORMAL, WM_CLOSE,
};

use crate::contract::{process_table, wide};
use crate::log;

pub const BATTLEFIELD: &str = "bf6.exe";

/// Process ids of every process with this executable name.
fn pids_named(name: &str) -> HashSet<u32> {
    process_table()
        .into_iter()
        .filter(|(_, (_, exe))| exe.eq_ignore_ascii_case(name))
        .map(|(pid, _)| pid)
        .collect()
}

struct Collect {
    pids: HashSet<u32>,
    visible_only: bool,
    found: Vec<isize>,
}

unsafe extern "system" fn collect(hwnd: HWND, data: LPARAM) -> windows::core::BOOL {
    let state = &mut *(data.0 as *mut Collect);
    if (state.visible_only && !IsWindowVisible(hwnd).as_bool()) || GetWindowTextLengthW(hwnd) == 0 {
        return true.into();
    }
    let mut pid = 0u32;
    GetWindowThreadProcessId(hwnd, Some(&mut pid));
    if state.pids.contains(&pid) {
        state.found.push(hwnd.0 as isize);
    }
    true.into()
}

/// Titled top-level windows of a process, by handle (visible only, unless
/// `hidden` is set: an app minimized to its tray hides its main window).
fn windows_of(exe: &str, hidden: bool) -> Vec<HWND> {
    let pids = pids_named(exe);
    if pids.is_empty() {
        return Vec::new();
    }
    let mut state = Collect {
        pids,
        visible_only: !hidden,
        found: Vec::new(),
    };
    unsafe {
        let _ = EnumWindows(Some(collect), LPARAM(&mut state as *mut Collect as isize));
    }
    state.found.sort_unstable();
    state.found.into_iter().map(|h| HWND(h as *mut _)).collect()
}

fn foreground() -> HWND {
    unsafe { GetForegroundWindow() }
}

fn focus(hwnd: HWND) {
    unsafe {
        if IsIconic(hwnd).as_bool() {
            let _ = ShowWindow(hwnd, SW_RESTORE);
        }
        let _ = SetForegroundWindow(hwnd);
    }
}

fn minimize(hwnd: HWND) {
    unsafe {
        let _ = ShowWindow(hwnd, SW_MINIMIZE);
    }
}

/// True while Battlefield 6 is the foreground window (not minimized): every
/// hotkey does nothing then.
pub fn battlefield_in_front() -> bool {
    let fg = foreground();
    windows_of(BATTLEFIELD, false)
        .into_iter()
        .any(|w| w == fg && !unsafe { IsIconic(w) }.as_bool())
}

/// ShellExecute run by Explorer (the desktop's shell view), so the program
/// starts as Explorer's child; plain ShellExecute when that is not available.
pub fn launch(file: &str, args: &str) {
    if let Err(e) = launch_through_explorer(file, args, 1) {
        log::warn(&format!(
            "Launching {file} through Explorer failed ({e}); launching it directly"
        ));
        let (file_w, args_w) = (wide(file), wide(args));
        let result = unsafe {
            ShellExecuteW(
                None,
                PCWSTR::null(),
                PCWSTR(file_w.as_ptr()),
                if args.is_empty() {
                    PCWSTR::null()
                } else {
                    PCWSTR(args_w.as_ptr())
                },
                PCWSTR::null(),
                SW_SHOWNORMAL,
            )
        };
        if result.0 as isize <= 32 {
            log::error(&format!(
                "Could not launch {file} (ShellExecute {})",
                result.0 as isize
            ));
        }
    }
}

fn launch_through_explorer(file: &str, args: &str, show: i32) -> windows::core::Result<()> {
    unsafe {
        let shell_windows: IShellWindows =
            CoCreateInstance(&ShellWindows, None, CLSCTX_LOCAL_SERVER)?;
        let desktop = VARIANT::from(0i32); // CSIDL_DESKTOP
        let mut hwnd = 0i32;
        let dispatch: IDispatch = shell_windows.FindWindowSW(
            &desktop,
            &VARIANT::default(),
            SWC_DESKTOP,
            &mut hwnd,
            SWFO_NEEDDISPATCH,
        )?;
        let provider: IServiceProvider = dispatch.cast()?;
        let browser: IShellBrowser = provider.QueryService(&SID_STopLevelBrowser)?;
        let view: IShellView = browser.QueryActiveShellView()?;
        let background: IDispatch = view.GetItemObject(SVGIO_BACKGROUND)?;
        let folder_view: IShellFolderViewDual = background.cast()?;
        let shell: IShellDispatch2 = folder_view.Application()?.cast()?;
        shell.ShellExecute(
            &BSTR::from(file),
            &VARIANT::from(BSTR::from(args)),
            &VARIANT::from(BSTR::new()),
            &VARIANT::from(BSTR::from("open")),
            &VARIANT::from(show), // 1 is SW_SHOWNORMAL
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use windows::Win32::System::Com::{CoInitializeEx, COINIT_APARTMENTTHREADED};

    /// Explorer runs a hidden `cmd /c exit` (needs a desktop session: run
    /// with `cargo test -- --ignored` on a signed-in Windows desktop).
    #[test]
    #[ignore]
    fn explorer_runs_a_hidden_command() {
        unsafe {
            let _ = CoInitializeEx(None, COINIT_APARTMENTTHREADED);
        }
        launch_through_explorer("cmd.exe", "/c exit 0", 0).expect("Explorer's ShellExecute");
    }
}

/// The state the window cycles keep between presses.
#[derive(Default)]
pub struct Actions {
    cycles: HashMap<&'static str, isize>,
    terminal_hiding: bool,
    terminal_index: i64,
    terminal_last: isize,
}

impl Actions {
    /// Ctrl+Alt+R. Window management only: OBS is never launched here, so a
    /// press cannot race N8 Commentary into a second OBS.
    pub fn obs(&mut self) {
        if pids_named("obs64.exe").is_empty() {
            log::info("Ctrl+Alt+R: OBS is not running; nothing to do");
            return;
        }
        if let Some(&hwnd) = windows_of("obs64.exe", false).first() {
            if foreground() == hwnd {
                minimize(hwnd); // OBS goes to its tray
            } else {
                focus(hwnd);
            }
            return;
        }
        // No visible window: OBS is in its tray; restore it directly.
        if let Some(&hwnd) = windows_of("obs64.exe", true).first() {
            unsafe {
                let _ = ShowWindow(hwnd, SW_RESTORE);
                let _ = SetForegroundWindow(hwnd);
            }
        }
    }

    /// Ctrl+Alt+X: open Chrome, or cycle through its windows.
    pub fn chrome(&mut self) {
        let windows = windows_of("chrome.exe", false);
        if windows.is_empty() {
            launch("chrome", "");
            self.cycles.remove("chrome");
            return;
        }
        let fg = foreground();
        let next = match windows.iter().position(|&w| w == fg) {
            Some(current) => (current + 1) % windows.len(),
            None => match self
                .cycles
                .get("chrome")
                .and_then(|last| windows.iter().position(|w| w.0 as isize == *last))
            {
                Some(last) => (last + 1) % windows.len(),
                None => 0,
            },
        };
        self.cycles.insert("chrome", windows[next].0 as isize);
        focus(windows[next]);
    }

    /// Ctrl+Alt+Z: show terminals forward, then hide them backward
    /// (show 1, show 2, show 3, hide 3, hide 2, hide 1, repeat).
    pub fn terminals(&mut self) {
        let windows = windows_of("WindowsTerminal.exe", false);
        let count = windows.len() as i64;
        if windows.is_empty() {
            launch("wt.exe", "-p Ubuntu");
            self.terminal_hiding = false;
            self.terminal_index = 0;
            self.terminal_last = 0;
            log::info("Terminal cycle reset: launched new terminal");
            return;
        }
        let at = |i: i64| windows[i as usize];
        let fg = foreground();
        let focused = windows.iter().position(|&w| w == fg);
        if focused.is_none() && self.terminal_hiding {
            if self.terminal_index < 0 || self.terminal_index >= count {
                self.terminal_index = count - 1;
            }
            focus(at(self.terminal_index));
            self.terminal_last = at(self.terminal_index).0 as isize;
            log::info("Terminal cycle focused hide target because foreground was not Terminal");
            return;
        }
        if !self.terminal_hiding {
            if self.terminal_index < 0 || self.terminal_index >= count {
                self.terminal_index = 0;
            }
            focus(at(self.terminal_index));
            self.terminal_last = at(self.terminal_index).0 as isize;
            if self.terminal_index >= count - 1 {
                self.terminal_hiding = true;
                self.terminal_index = count - 1;
            } else {
                self.terminal_index += 1;
            }
            return;
        }
        if self.terminal_index < 0 {
            self.terminal_hiding = false;
            self.terminal_index = 0;
            focus(at(0));
            self.terminal_last = at(0).0 as isize;
            if count > 1 {
                self.terminal_index = 1;
            }
            return;
        }
        if self.terminal_index >= count {
            self.terminal_index = count - 1;
        }
        minimize(at(self.terminal_index));
        if self.terminal_index <= 0 {
            self.terminal_hiding = false;
            self.terminal_index = 0;
        } else {
            self.terminal_index -= 1;
        }
    }

    /// Ctrl+Alt+D: open or bring forward Discord; close the focused window to
    /// its tray.
    pub fn discord(&mut self) {
        if let Some(&hwnd) = windows_of("Discord.exe", false).first() {
            if foreground() == hwnd {
                if unsafe { PostMessageW(Some(hwnd), WM_CLOSE, WPARAM(0), LPARAM(0)) }.is_err() {
                    minimize(hwnd);
                }
            } else {
                focus(hwnd);
            }
            return;
        }
        let local = std::env::var("LOCALAPPDATA").unwrap_or_default();
        launch(
            &format!("{local}\\Discord\\Update.exe"),
            "--processStart Discord.exe",
        );
    }

    /// Ctrl+Alt+Q: open ChatGPT in the default browser.
    pub fn chatgpt(&mut self) {
        launch("https://chatgpt.com", "");
    }
}
