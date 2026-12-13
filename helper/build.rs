fn main() {
    embed_windows_resources();
}

/// The exe's icon, version details (product N8 Hotkeys, company n8builds.dev)
/// and manifest (runs as invoker, Windows 10 and 11), so Task Manager and
/// Explorer show the keyboard icon and "N8 Hotkeys" instead of the generic
/// program icon and the file name.
///
/// Only when the build host is Windows: the resource compiler is `rc.exe`.
/// Checking or linting for the Windows target from another host skips it.
#[cfg(windows)]
fn embed_windows_resources() {
    use std::path::PathBuf;

    let manifest_dir = PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").unwrap());
    let out_dir = PathBuf::from(std::env::var("OUT_DIR").unwrap());
    let version = std::env::var("CARGO_PKG_VERSION").unwrap();
    let mut numbers = version
        .split(['.', '-', '+'])
        .map(|part| part.parse::<u16>().unwrap_or(0));
    let (major, minor, patch) = (
        numbers.next().unwrap_or(0),
        numbers.next().unwrap_or(0),
        numbers.next().unwrap_or(0),
    );
    let path = |p: PathBuf| p.to_string_lossy().replace('\\', "/");
    // The one icon file the installer also uses for the Traybay manifest.
    let icon = path(manifest_dir.join("../config/n8hotkeys.ico"));
    let manifest = path(manifest_dir.join("assets/n8hotkeys.manifest"));
    println!("cargo:rerun-if-changed=../config/n8hotkeys.ico");
    println!("cargo:rerun-if-changed=assets/n8hotkeys.manifest");

    let rc = format!(
        r#"#include <winver.h>
1 ICON "{icon}"
1 24 "{manifest}"
VS_VERSION_INFO VERSIONINFO
FILEVERSION {major},{minor},{patch},0
PRODUCTVERSION {major},{minor},{patch},0
FILEFLAGSMASK 0x3fL
FILEFLAGS 0x0L
FILEOS VOS_NT_WINDOWS32
FILETYPE VFT_APP
FILESUBTYPE VFT2_UNKNOWN
BEGIN
  BLOCK "StringFileInfo"
  BEGIN
    BLOCK "040904b0"
    BEGIN
      VALUE "CompanyName", "n8builds.dev"
      VALUE "FileDescription", "N8 Hotkeys"
      VALUE "FileVersion", "{version}"
      VALUE "InternalName", "n8hotkeys"
      VALUE "LegalCopyright", "Copyright (c) 2026 Nathan Watkins"
      VALUE "OriginalFilename", "n8hotkeys.exe"
      VALUE "ProductName", "N8 Hotkeys"
      VALUE "ProductVersion", "{version}"
    END
  END
  BLOCK "VarFileInfo"
  BEGIN
    VALUE "Translation", 0x409, 1200
  END
END
"#
    );
    let rc_path = out_dir.join("n8hotkeys.rc");
    std::fs::write(&rc_path, rc).expect("n8hotkeys.rc is written");
    embed_resource::compile(&rc_path, embed_resource::NONE)
        .manifest_required()
        .expect("the resources compile");
}

#[cfg(not(windows))]
fn embed_windows_resources() {}
