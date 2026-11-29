//! Per-user tray startup as registered with Windows.
use super::*;
use crate::platform::windows::host_service::{
    resident,
    startup::{self, State},
};

const REFRESH: Duration = Duration::from_secs(2);

#[derive(Default)]
pub(super) struct ViewState {
    checked: Option<Instant>,
    startup: Option<Result<State, String>>,
    managed: bool,
}

impl ViewState {
    fn refresh(&mut self) {
        self.startup = Some(startup::state().map_err(|error| format!("{error:#}")));
        self.managed = resident::managed();
        self.checked = Some(Instant::now());
    }
}

impl DeviceCenterApp {
    pub(super) fn startup_settings(&mut self, ui: &mut egui::Ui) {
        let state = &mut self.center_ui.startup;
        if state.checked.is_none_or(|at| at.elapsed() >= REFRESH) {
            state.refresh();
        }
        ui.ctx().request_repaint_after(REFRESH);
        let text = &t().settings;
        let busy = self.center_ui.components.busy();
        let can_toggle =
            !busy && matches!(state.startup, Some(Ok(State::Disabled | State::Enabled)));
        let mut enabled = matches!(state.startup, Some(Ok(State::Enabled)));
        let mut changed = false;
        section(ui, text.startup_section);
        form_row(
            ui,
            text.startup_switch,
            if state.managed {
                text.startup_managed_hint
            } else {
                text.startup_hint
            },
            |ui| {
                changed = ui
                    .add_enabled_ui(can_toggle, |ui| crate::ui::controls::switch(ui, &mut enabled))
                    .inner
                    .changed();
            },
        );
        if changed {
            if let Err(error) = startup::configure(enabled) {
                self.status = StatusMessage::error((text.startup_save_failed)(&format!("{error:#}")));
            }
            state.refresh();
        }
        let wol_enabled = self
            .host
            .as_ref()
            .filter(|host| !host.is_guest())
            .is_some_and(|host| host.status().wol_setup.enabled == Some(true));
        match &state.startup {
            Some(Err(error)) => {
                ui.colored_label(AMBER, (text.startup_read_failed)(error));
            }
            Some(Ok(State::DisabledByWindows)) => {
                ui.colored_label(AMBER, text.startup_disabled_by_windows);
                if ui
                    .add_enabled(!busy, egui::Button::new(text.startup_open_windows_settings))
                    .clicked()
                {
                    ui.ctx().open_url(egui::OpenUrl::new_tab("ms-settings:startupapps"));
                }
            }
            Some(Ok(State::Disabled)) if wol_enabled && !state.managed => {
                ui.colored_label(AMBER, text.startup_wake_hint);
            }
            _ => {}
        }
    }
}
