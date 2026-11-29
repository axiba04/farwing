//! Installing user's ordinary-permission tray startup; no Windows password.
use crate::i18n::t;
use anyhow::{Context, Result, ensure};
use windows::{
    Win32::{Foundation::ERROR_FILE_NOT_FOUND, System::Registry::*},
    core::{PCWSTR, w},
};

const RUN: PCWSTR = w!(r"Software\Microsoft\Windows\CurrentVersion\Run");
const STARTUP_APPROVED: PCWSTR =
    w!(r"Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run");
const VALUE: PCWSTR = w!("Farwing");

#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum State {
    Disabled,
    Enabled,
    DisabledByWindows,
}

fn registered() -> Result<bool> {
    let mut size = 0;
    let result = unsafe {
        RegGetValueW(
            HKEY_CURRENT_USER,
            RUN,
            VALUE,
            RRF_RT_REG_SZ,
            None,
            None,
            Some(&mut size),
        )
    };
    if result == ERROR_FILE_NOT_FOUND {
        return Ok(false);
    }
    result.ok()?;
    Ok(true)
}

pub(crate) fn state() -> Result<State> {
    if !registered()? {
        return Ok(State::Disabled);
    }
    let mut approval = [0u8; 12];
    let mut size = approval.len() as u32;
    let result = unsafe {
        RegGetValueW(
            HKEY_CURRENT_USER,
            STARTUP_APPROVED,
            VALUE,
            RRF_RT_REG_BINARY,
            None,
            Some(approval.as_mut_ptr().cast()),
            Some(&mut size),
        )
    };
    if result == ERROR_FILE_NOT_FOUND {
        return Ok(State::Enabled);
    }
    result.ok().context(t().settings.startup_approval_read_failed)?;
    ensure!(
        size == 12,
        "{}",
        (t().settings.startup_approval_size_invalid)(size)
    );
    match u32::from_le_bytes(approval[..4].try_into().unwrap()) {
        2 | 6 => Ok(State::Enabled),
        3 | 7 => Ok(State::DisabledByWindows),
        value => anyhow::bail!("{}", (t().settings.startup_approval_unknown)(value)),
    }
}

/// Apply the first-install default or retarget an existing Run entry. Windows
/// keeps its Startup Apps decision in the separate StartupApproved value.
pub(crate) fn configure_installation(first_install: bool) -> Result<()> {
    if first_install || registered()? {
        set(true)?;
    }
    Ok(())
}

pub(crate) fn configure(enabled: bool) -> Result<()> {
    if !enabled || super::resident::managed() {
        set(enabled)?;
    } else {
        set_image(true, &std::env::current_exe()?)?;
    }
    Ok(())
}

pub(crate) fn set(enabled: bool) -> Result<()> {
    if !enabled {
        return set_image(false, std::path::Path::new(""));
    }
    set_image(
        true,
        &crate::platform::windows::components::application::image()?,
    )
}
pub(crate) fn set_image(enabled: bool, path: &std::path::Path) -> Result<()> {
    let mut key = HKEY::default();
    unsafe {
        RegCreateKeyExW(
            HKEY_CURRENT_USER,
            RUN,
            None,
            None,
            REG_OPTION_NON_VOLATILE,
            KEY_QUERY_VALUE | KEY_SET_VALUE,
            None,
            &mut key,
            None,
        )
        .ok()?;
    }
    let result = (|| -> Result<()> {
        if enabled {
            ensure!(
                path.is_file(),
                "{}",
                t().system.service_autostart_not_deployed
            );
            let command: Vec<u16> = format!("\"{}\" gui --background", path.display())
                .encode_utf16()
                .chain(Some(0))
                .collect();
            unsafe {
                RegSetValueExW(
                    key,
                    VALUE,
                    None,
                    REG_SZ,
                    Some(std::slice::from_raw_parts(
                        command.as_ptr().cast(),
                        command.len() * 2,
                    )),
                )
                .ok()?;
            }
        } else {
            let result = unsafe { RegDeleteValueW(key, VALUE) };
            ensure!(
                result.is_ok() || result == ERROR_FILE_NOT_FOUND,
                "{}",
                t().system.service_autostart_remove_failed
            );
        }
        Ok(())
    })();
    unsafe {
        let _ = RegCloseKey(key);
    }
    result
}
