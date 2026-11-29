//! Multimedia scheduling for the host capture thread.
use windows::{
    Win32::{
        Foundation::HANDLE,
        System::Threading::{AvRevertMmThreadCharacteristics, AvSetMmThreadCharacteristicsW},
    },
    core::w,
};

pub(crate) struct CapturePriority(HANDLE);

impl CapturePriority {
    pub(crate) fn enter() -> windows::core::Result<Self> {
        let mut task_index = 0;
        unsafe { AvSetMmThreadCharacteristicsW(w!("Capture"), &mut task_index).map(Self) }
    }
}

impl Drop for CapturePriority {
    fn drop(&mut self) {
        if let Err(error) = unsafe { AvRevertMmThreadCharacteristics(self.0) } {
            tracing::debug!(%error, "host capture MMCSS revert failed");
        }
    }
}
