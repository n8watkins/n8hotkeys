//! Ctrl+Alt+O: switch the default playback device between the configured
//! devices. The current device is read on every press, so a change made
//! elsewhere (the Windows sound flyout, a headset reconnecting) never makes a
//! press do nothing. Core Audio lists the devices; the default is set through
//! IPolicyConfig, the interface Windows' own Sound settings use (the same one
//! the AudioDeviceCmdlets module wraps), for the console, multimedia and
//! communications roles. No module or other dependency is needed.

// IPolicyConfig keeps the COM method names.
#![allow(non_snake_case)]

use windows::core::{GUID, HRESULT, PCWSTR};
use windows::Win32::Devices::FunctionDiscovery::PKEY_Device_FriendlyName;
use windows::Win32::Media::Audio::{
    eCommunications, eConsole, eMultimedia, eRender, ERole, IMMDevice, IMMDeviceEnumerator,
    MMDeviceEnumerator, DEVICE_STATE_ACTIVE,
};
use windows::Win32::System::Com::{CoCreateInstance, CoTaskMemFree, CLSCTX_ALL, STGM_READ};
use windows_core::{interface, IUnknown, IUnknown_Vtbl};

/// The devices Ctrl+Alt+O switches between, in order. A partial name matches
/// too ("HyperX" matches "Headset Earphone (HyperX Virtual Surround Sound)").
pub const DEVICES: [&str; 2] = [
    "Speakers (Realtek(R) Audio)",
    "Headset Earphone (HyperX Virtual Surround Sound)",
];

const CLSID_POLICY_CONFIG_CLIENT: GUID = GUID::from_u128(0x870af99c_171d_4f9e_af0d_e63df40c2bc9);

// IPolicyConfig (Windows 7 and later). Only SetDefaultEndpoint is called; the
// methods before it are declared so the vtable has the right shape.
#[interface("f8679f50-850a-41cf-9c72-430f290290c8")]
unsafe trait IPolicyConfig: IUnknown {
    fn GetMixFormat(&self, device: PCWSTR, format: *mut *mut core::ffi::c_void) -> HRESULT;
    fn GetDeviceFormat(
        &self,
        device: PCWSTR,
        default: i32,
        format: *mut *mut core::ffi::c_void,
    ) -> HRESULT;
    fn ResetDeviceFormat(&self, device: PCWSTR) -> HRESULT;
    fn SetDeviceFormat(
        &self,
        device: PCWSTR,
        endpoint: *mut core::ffi::c_void,
        mix: *mut core::ffi::c_void,
    ) -> HRESULT;
    fn GetProcessingPeriod(
        &self,
        device: PCWSTR,
        default: i32,
        default_period: *mut i64,
        minimum_period: *mut i64,
    ) -> HRESULT;
    fn SetProcessingPeriod(&self, device: PCWSTR, period: *mut i64) -> HRESULT;
    fn GetShareMode(&self, device: PCWSTR, mode: *mut core::ffi::c_void) -> HRESULT;
    fn SetShareMode(&self, device: PCWSTR, mode: *mut core::ffi::c_void) -> HRESULT;
    fn GetPropertyValue(
        &self,
        device: PCWSTR,
        store: i32,
        key: *const core::ffi::c_void,
        value: *mut core::ffi::c_void,
    ) -> HRESULT;
    fn SetPropertyValue(
        &self,
        device: PCWSTR,
        store: i32,
        key: *const core::ffi::c_void,
        value: *mut core::ffi::c_void,
    ) -> HRESULT;
    fn SetDefaultEndpoint(&self, device: PCWSTR, role: ERole) -> HRESULT;
    fn SetEndpointVisibility(&self, device: PCWSTR, visible: i32) -> HRESULT;
}

pub struct Device {
    pub id: String,
    pub name: String,
}

fn enumerator() -> windows::core::Result<IMMDeviceEnumerator> {
    unsafe { CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL) }
}

fn describe(device: &IMMDevice) -> windows::core::Result<Device> {
    unsafe {
        let raw = device.GetId()?;
        let id = raw.to_string().unwrap_or_default();
        CoTaskMemFree(Some(raw.0 as *const _));
        let store = device.OpenPropertyStore(STGM_READ)?;
        let name = store.GetValue(&PKEY_Device_FriendlyName)?.to_string();
        Ok(Device { id, name })
    }
}

/// The active playback devices.
pub fn playback_devices() -> windows::core::Result<Vec<Device>> {
    unsafe {
        let collection = enumerator()?.EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE)?;
        let mut devices = Vec::new();
        for i in 0..collection.GetCount()? {
            if let Ok(device) = collection.Item(i).and_then(|d| describe(&d)) {
                devices.push(device);
            }
        }
        Ok(devices)
    }
}

/// The current default playback device (console role, as Windows shows it).
pub fn current_device() -> windows::core::Result<Device> {
    unsafe { describe(&enumerator()?.GetDefaultAudioEndpoint(eRender, eConsole)?) }
}

pub fn matches(name: &str, configured: &str) -> bool {
    !name.is_empty() && !configured.is_empty() && (name == configured || name.contains(configured))
}

/// The configured device after the current one, or the first one when the
/// current device is not in the list.
pub fn next_name<'a>(current: &str, configured: &[&'a str]) -> &'a str {
    for (i, name) in configured.iter().enumerate() {
        if matches(current, name) {
            return configured[(i + 1) % configured.len()];
        }
    }
    configured[0]
}

/// The device for a configured name: an exact match first, then a partial one.
pub fn resolve<'a>(devices: &'a [Device], configured: &str) -> Option<&'a Device> {
    devices
        .iter()
        .find(|d| d.name == configured)
        .or_else(|| devices.iter().find(|d| matches(&d.name, configured)))
}

fn set_default(device: &Device) -> windows::core::Result<()> {
    unsafe {
        let policy: IPolicyConfig =
            CoCreateInstance(&CLSID_POLICY_CONFIG_CLIENT, None, CLSCTX_ALL)?;
        let id = crate::contract::wide(&device.id);
        for role in [eConsole, eMultimedia, eCommunications] {
            policy.SetDefaultEndpoint(PCWSTR(id.as_ptr()), role).ok()?;
        }
        Ok(())
    }
}

/// One press: (from, to) names on success, the reason otherwise.
pub fn toggle() -> Result<(String, String), String> {
    let current = current_device().map(|d| d.name).unwrap_or_default();
    let target = next_name(&current, &DEVICES);
    let devices =
        playback_devices().map_err(|e| format!("Could not list the playback devices: {e}"))?;
    let device = resolve(&devices, target).ok_or_else(|| {
        let names: Vec<&str> = devices.iter().map(|d| d.name.as_str()).collect();
        format!("No playback device matches '{target}' (active: {}). Update DEVICES in n8hotkeys\\helper\\src\\audio.rs.", names.join(", "))
    })?;
    set_default(device).map_err(|e| format!("Could not switch to '{}': {e}", device.name))?;
    Ok((
        if current.is_empty() {
            "unknown".to_string()
        } else {
            current
        },
        device.name.clone(),
    ))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn next_device_follows_the_list_and_wraps() {
        let list = ["Speakers (Realtek(R) Audio)", "HyperX"];
        assert_eq!(next_name("Speakers (Realtek(R) Audio)", &list), "HyperX");
        assert_eq!(
            next_name("Headset Earphone (HyperX Virtual Surround Sound)", &list),
            "Speakers (Realtek(R) Audio)"
        );
        assert_eq!(
            next_name("Some USB DAC", &list),
            "Speakers (Realtek(R) Audio)"
        );
        assert_eq!(next_name("", &list), "Speakers (Realtek(R) Audio)");
    }

    /// IPolicyConfig's vtable is right: set the current default console
    /// device again (no change). Needs audio devices: `cargo test -- --ignored`.
    #[test]
    #[ignore]
    fn policy_config_sets_the_current_device_again() {
        unsafe {
            let _ = windows::Win32::System::Com::CoInitializeEx(
                None,
                windows::Win32::System::Com::COINIT_APARTMENTTHREADED,
            );
            let current = current_device().expect("a default playback device");
            let policy: IPolicyConfig =
                CoCreateInstance(&CLSID_POLICY_CONFIG_CLIENT, None, CLSCTX_ALL)
                    .expect("PolicyConfigClient");
            let id = crate::contract::wide(&current.id);
            policy
                .SetDefaultEndpoint(PCWSTR(id.as_ptr()), eConsole)
                .ok()
                .expect("SetDefaultEndpoint");
            assert_eq!(current_device().expect("still a default").id, current.id);
            assert!(playback_devices()
                .expect("devices")
                .iter()
                .any(|d| d.id == current.id));
        }
    }

    #[test]
    fn resolve_prefers_an_exact_name() {
        let devices = vec![
            Device {
                id: "a".into(),
                name: "Headset Earphone (HyperX Virtual Surround Sound) 2".into(),
            },
            Device {
                id: "b".into(),
                name: "Headset Earphone (HyperX Virtual Surround Sound)".into(),
            },
        ];
        assert_eq!(
            resolve(&devices, "Headset Earphone (HyperX Virtual Surround Sound)")
                .unwrap()
                .id,
            "b"
        );
        assert_eq!(resolve(&devices, "HyperX").unwrap().id, "a");
        assert!(resolve(&devices, "Realtek").is_none());
    }
}
