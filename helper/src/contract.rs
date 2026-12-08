//! Traybay contract 3 (spec/contract-v3.md in github.com/n8watkins/traybay):
//! the runtime folder, atomic status writes, the resources of this process
//! tree and the host lease.

use std::collections::HashMap;
use std::ffi::OsString;
use std::fs;
use std::os::windows::ffi::{OsStrExt, OsStringExt};
use std::path::{Path, PathBuf};

use serde_json::{json, Value};
use windows::core::{PCWSTR, PWSTR};
use windows::Win32::Foundation::{CloseHandle, LocalFree, FILETIME, HANDLE, HLOCAL};
use windows::Win32::Security::Authorization::{
    ConvertSidToStringSidW, ConvertStringSecurityDescriptorToSecurityDescriptorW, SDDL_REVISION_1,
};
use windows::Win32::Security::{
    GetTokenInformation, TokenUser, PSECURITY_DESCRIPTOR, SECURITY_ATTRIBUTES, TOKEN_QUERY,
    TOKEN_USER,
};
use windows::Win32::Storage::FileSystem::{
    CreateDirectoryW, MoveFileExW, MOVEFILE_REPLACE_EXISTING, MOVEFILE_WRITE_THROUGH,
};
use windows::Win32::System::Diagnostics::ToolHelp::{
    CreateToolhelp32Snapshot, Process32FirstW, Process32NextW, PROCESSENTRY32W, TH32CS_SNAPPROCESS,
};
use windows::Win32::System::ProcessStatus::{
    GetProcessMemoryInfo, PROCESS_MEMORY_COUNTERS, PROCESS_MEMORY_COUNTERS_EX,
};
use windows::Win32::System::SystemInformation::{GetSystemInfo, SYSTEM_INFO};
use windows::Win32::System::Threading::{
    GetCurrentProcess, GetCurrentProcessId, GetProcessTimes, OpenProcess, OpenProcessToken,
    PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_VM_READ,
};

use crate::log;

pub fn wide(text: &str) -> Vec<u16> {
    std::ffi::OsStr::new(text)
        .encode_wide()
        .chain(Some(0))
        .collect()
}

fn wide_path(path: &Path) -> Vec<u16> {
    path.as_os_str().encode_wide().chain(Some(0)).collect()
}

/// `TRAYBAY_RUN_DIR`, else `%LOCALAPPDATA%\Traybay\run` (spec section 2).
pub fn run_directory() -> PathBuf {
    if let Some(dir) = std::env::var_os("TRAYBAY_RUN_DIR").filter(|v| !v.is_empty()) {
        return PathBuf::from(dir);
    }
    let local = std::env::var_os("LOCALAPPDATA")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("."));
    local.join("Traybay").join("run")
}

fn current_user_sid() -> Option<String> {
    unsafe {
        let mut token = HANDLE::default();
        OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &mut token).ok()?;
        let mut needed = 0u32;
        let _ = GetTokenInformation(token, TokenUser, None, 0, &mut needed);
        let mut buffer = vec![0u8; needed as usize];
        let ok = GetTokenInformation(
            token,
            TokenUser,
            Some(buffer.as_mut_ptr().cast()),
            needed,
            &mut needed,
        );
        let _ = CloseHandle(token);
        ok.ok()?;
        let user = &*(buffer.as_ptr() as *const TOKEN_USER);
        let mut text = PWSTR::null();
        ConvertSidToStringSidW(user.User.Sid, &mut text).ok()?;
        let sid = text.to_string().ok();
        let _ = LocalFree(Some(HLOCAL(text.0.cast())));
        sid
    }
}

/// Whoever creates the runtime folder first, host or app, makes it readable
/// by this user and SYSTEM only.
pub fn ensure_run_directory(path: &Path) {
    if path.is_dir() {
        return;
    }
    if let Some(parent) = path.parent() {
        let _ = fs::create_dir_all(parent);
    }
    let created = current_user_sid().and_then(|sid| unsafe {
        let sddl = wide(&format!("D:P(A;OICI;FA;;;{sid})(A;OICI;FA;;;SY)"));
        let mut descriptor = PSECURITY_DESCRIPTOR::default();
        ConvertStringSecurityDescriptorToSecurityDescriptorW(
            PCWSTR(sddl.as_ptr()),
            SDDL_REVISION_1,
            &mut descriptor,
            None,
        )
        .ok()?;
        let attributes = SECURITY_ATTRIBUTES {
            nLength: std::mem::size_of::<SECURITY_ATTRIBUTES>() as u32,
            lpSecurityDescriptor: descriptor.0,
            bInheritHandle: false.into(),
        };
        let target = wide_path(path);
        let result = CreateDirectoryW(PCWSTR(target.as_ptr()), Some(&attributes));
        let _ = LocalFree(Some(HLOCAL(descriptor.0)));
        result.ok()
    });
    if created.is_none() && !path.is_dir() {
        if let Err(e) = fs::create_dir_all(path) {
            log::warn(&format!(
                "Could not create Traybay's runtime folder {}: {e}",
                path.display()
            ));
        }
    }
}

/// A temporary file in the same folder, then a rename over the old file, so
/// a reader never sees half a document. Retried briefly while a reader holds it.
pub fn write_atomic(path: &Path, text: &str) -> bool {
    let temporary = path.with_extension(format!("json.{}.tmp", unsafe { GetCurrentProcessId() }));
    if fs::write(&temporary, text).is_err() {
        return false;
    }
    let from = wide_path(&temporary);
    let to = wide_path(path);
    for _ in 0..5 {
        if unsafe {
            MoveFileExW(
                PCWSTR(from.as_ptr()),
                PCWSTR(to.as_ptr()),
                MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH,
            )
        }
        .is_ok()
        {
            return true;
        }
        std::thread::sleep(std::time::Duration::from_millis(20));
    }
    let _ = fs::remove_file(&temporary);
    false
}

fn filetime_100ns(time: FILETIME) -> u64 {
    (u64::from(time.dwHighDateTime) << 32) | u64::from(time.dwLowDateTime)
}

/// FILETIME (100 ns since 1601) to milliseconds since 1970.
fn filetime_ms(time: FILETIME) -> i64 {
    (filetime_100ns(time) / 10_000) as i64 - 11_644_473_600_000
}

pub struct ProcessFacts {
    pub started_ms: i64,
    pub cpu_100ns: u64,
    pub working_set: u64,
    pub private_bytes: u64,
}

/// Start time, CPU time and memory of a process, or None when it is gone or
/// not ours to read.
pub fn process_facts(pid: u32) -> Option<ProcessFacts> {
    unsafe {
        let handle = OpenProcess(
            PROCESS_QUERY_LIMITED_INFORMATION | PROCESS_VM_READ,
            false,
            pid,
        )
        .or_else(|_| OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid))
        .ok()?;
        let (mut created, mut exited, mut kernel, mut user) = (
            FILETIME::default(),
            FILETIME::default(),
            FILETIME::default(),
            FILETIME::default(),
        );
        let times = GetProcessTimes(handle, &mut created, &mut exited, &mut kernel, &mut user);
        let mut counters = PROCESS_MEMORY_COUNTERS_EX {
            cb: std::mem::size_of::<PROCESS_MEMORY_COUNTERS_EX>() as u32,
            ..Default::default()
        };
        let memory = GetProcessMemoryInfo(
            handle,
            &mut counters as *mut _ as *mut PROCESS_MEMORY_COUNTERS,
            counters.cb,
        );
        let _ = CloseHandle(handle);
        times.ok()?;
        let (working_set, private_bytes) = if memory.is_ok() {
            (counters.WorkingSetSize as u64, counters.PrivateUsage as u64)
        } else {
            (0, 0)
        };
        Some(ProcessFacts {
            started_ms: filetime_ms(created),
            cpu_100ns: filetime_100ns(kernel) + filetime_100ns(user),
            working_set,
            private_bytes,
        })
    }
}

/// pid -> (parent pid, executable name) for every process, from one snapshot.
pub fn process_table() -> HashMap<u32, (u32, String)> {
    let mut table = HashMap::new();
    unsafe {
        let Ok(snapshot) = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0) else {
            return table;
        };
        let mut entry = PROCESSENTRY32W {
            dwSize: std::mem::size_of::<PROCESSENTRY32W>() as u32,
            ..Default::default()
        };
        if Process32FirstW(snapshot, &mut entry).is_ok() {
            loop {
                let end = entry
                    .szExeFile
                    .iter()
                    .position(|&c| c == 0)
                    .unwrap_or(entry.szExeFile.len());
                let name = OsString::from_wide(&entry.szExeFile[..end])
                    .to_string_lossy()
                    .into_owned();
                table.insert(entry.th32ProcessID, (entry.th32ParentProcessID, name));
                if Process32NextW(snapshot, &mut entry).is_err() {
                    break;
                }
            }
        }
        let _ = CloseHandle(snapshot);
    }
    table
}

fn logical_processors() -> u32 {
    let mut info = SYSTEM_INFO::default();
    unsafe { GetSystemInfo(&mut info) };
    info.dwNumberOfProcessors.max(1)
}

/// The resources of this process and its descendants (spec 4.1). A child
/// counts only when it started after its parent, which rules out reused pids.
pub struct Sampler {
    root: u32,
    pub interval_seconds: u32,
    previous: HashMap<u32, (i64, u64)>,
    previous_ms: i64,
    cpus: u32,
}

impl Sampler {
    pub fn new(root: u32, interval_seconds: u32) -> Self {
        Sampler {
            root,
            interval_seconds,
            previous: HashMap::new(),
            previous_ms: 0,
            cpus: logical_processors(),
        }
    }

    pub fn sample(&mut self) -> Value {
        let now = log::now_ms();
        let elapsed = if self.previous_ms == 0 {
            0.0
        } else {
            (now - self.previous_ms) as f64 / 1000.0
        };
        let table = process_table();
        let mut tree: Vec<(u32, ProcessFacts)> = Vec::new();
        if let Some(facts) = process_facts(self.root) {
            tree.push((self.root, facts));
        }
        let mut i = 0;
        while i < tree.len() {
            let (parent, parent_start) = (tree[i].0, tree[i].1.started_ms);
            for (&pid, (ppid, _)) in &table {
                if *ppid != parent || pid == parent || tree.iter().any(|(p, _)| *p == pid) {
                    continue;
                }
                if let Some(facts) = process_facts(pid) {
                    if facts.started_ms + 1000 >= parent_start {
                        tree.push((pid, facts));
                    }
                }
            }
            i += 1;
        }
        let mut next = HashMap::new();
        let processes: Vec<Value> = tree
            .iter()
            .map(|(pid, facts)| {
                let cpu = match self.previous.get(pid) {
                    Some((started, cpu)) if *started == facts.started_ms && elapsed > 0.0 => {
                        let seconds = facts.cpu_100ns.saturating_sub(*cpu) as f64 / 10_000_000.0;
                        json!(round1(
                            (seconds / elapsed / f64::from(self.cpus) * 100.0).clamp(0.0, 100.0)
                        ))
                    }
                    _ => Value::Null,
                };
                next.insert(*pid, (facts.started_ms, facts.cpu_100ns));
                let (parent, name) = table.get(pid).cloned().unwrap_or((0, String::new()));
                let mut entry = json!({
                    "pid": pid,
                    "startedAt": log::timestamp(facts.started_ms),
                    "parentPid": parent,
                    "role": if *pid == self.root { "main" } else { "helper" },
                    "component": Value::Null,
                    "rssMb": round1(facts.working_set as f64 / 1_048_576.0),
                    "privateMb": round1(facts.private_bytes as f64 / 1_048_576.0),
                    "cpuPercent": cpu,
                });
                if !name.is_empty() {
                    entry["exe"] = json!(if *pid == self.root {
                        "bin/n8hotkeys.exe".to_string()
                    } else {
                        name
                    });
                }
                entry
            })
            .collect();
        self.previous = next;
        self.previous_ms = now;
        json!({ "sampledAt": log::timestamp(now), "intervalSeconds": self.interval_seconds, "processes": processes })
    }
}

fn round1(value: f64) -> f64 {
    (value * 10.0).round() / 10.0
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum LeaseState {
    Hosted,
    Own,
    Waiting,
}

/// The host lease (spec 8.2): hosted while host.json lists this app, its
/// heartbeat is under 15 s from now in either direction and its process is
/// alive with the start time it names. At start, a stale lease that lists the
/// app makes it wait up to 30 s before showing its icon, once.
pub struct Lease {
    id: String,
    path: PathBuf,
    started_ms: i64,
    settled: bool,
}

impl Lease {
    pub fn new(id: &str, run_directory: &Path) -> Self {
        Lease {
            id: id.to_string(),
            path: run_directory.join("host.json"),
            started_ms: log::now_ms(),
            settled: false,
        }
    }

    pub fn check(&mut self) -> LeaseState {
        let now = log::now_ms();
        let (fresh, listed) = read_lease(&self.path, &self.id, now);
        if fresh && listed {
            self.settled = true;
            return LeaseState::Hosted;
        }
        if !self.settled && listed && now - self.started_ms < 30_000 {
            return LeaseState::Waiting;
        }
        self.settled = true;
        LeaseState::Own
    }
}

/// (fresh, lists the id). A missing, unreadable, half-written or non-object
/// lease is no lease; a UTF-8 byte order mark is accepted.
pub fn read_lease(path: &Path, id: &str, now_ms: i64) -> (bool, bool) {
    let Ok(bytes) = fs::read(path) else {
        return (false, false);
    };
    let text = String::from_utf8_lossy(&bytes);
    let Ok(Value::Object(lease)) =
        serde_json::from_str::<Value>(text.trim_start_matches('\u{feff}'))
    else {
        return (false, false);
    };
    let listed = lease
        .get("hosting")
        .and_then(Value::as_array)
        .is_some_and(|ids| ids.iter().any(|v| v.as_str() == Some(id)));
    let Some(heartbeat) = lease
        .get("heartbeat")
        .and_then(Value::as_str)
        .and_then(log::parse_timestamp)
    else {
        return (false, listed);
    };
    if (now_ms - heartbeat).abs() >= 15_000 {
        return (false, listed);
    }
    let Some(pid) = lease
        .get("pid")
        .and_then(Value::as_u64)
        .and_then(|p| u32::try_from(p).ok())
    else {
        return (false, listed);
    };
    let Some(host) = process_facts(pid) else {
        return (false, listed);
    };
    if let Some(claimed) = lease
        .get("pidStartedAt")
        .and_then(Value::as_str)
        .and_then(log::parse_timestamp)
    {
        if (host.started_ms - claimed).abs() > 1000 {
            return (false, listed);
        }
    }
    (true, listed)
}
