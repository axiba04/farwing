//! Initial layout policy, before capabilities are probed or media tracks start.
use super::*;
use crate::features::stream_control::publisher::ConnectOptions;
use crate::i18n::t;

impl Session {
    pub(crate) async fn prepare(&self, options: ConnectOptions) -> Result<capture::Screen> {
        ensure!(
            options.kind == 1,
            "{}",
            t().features.screen_connection_type_unsupported
        );
        // Only the first preparation may change the layout; later
        // participants view the screens as they are.
        let previous = lock(&self.prepared).clone();
        if let Some(previous) = previous {
            return self.select(&previous).await;
        }
        tokio::task::spawn_blocking(recovery::recover_abandoned).await??;
        let screen = self
            .run(move |state, lease| state.prepare(options, lease))
            .await?;
        *lock(&self.prepared) = Some(screen.clone());
        Ok(screen)
    }

    /// A screen of the current layout for a later participant: the first
    /// participant's, else the primary.
    async fn select(&self, previous: &capture::Screen) -> Result<capture::Screen> {
        let screens = tokio::task::spawn_blocking(capture::screens)
            .await
            .context(t().features.screen_read_interrupted)??;
        screens
            .iter()
            .find(|s| s.identity.is_some() && s.identity == previous.identity)
            .or_else(|| screens.iter().find(|s| s.primary))
            .or(screens.first())
            .cloned()
            .context(t().features.screen_none_available)
    }
    /// The mode of `screen` before this session first changed the layout;
    /// `None` while it has not.
    pub(crate) fn initial_size(&self, screen: &capture::Screen) -> Option<(u32, u32)> {
        let state = lock(&self.state);
        state
            .journal
            .baseline
            .targets
            .iter()
            .find(|t| screen.identity.as_deref() == Some(t.identity.as_str()))
            .map(|saved| (saved.width, saved.height))
    }
}

impl State {
    fn prepare(&mut self, options: ConnectOptions, lease: &Lease) -> Result<capture::Screen> {
        let mut screens = capture::screens()?;
        tracing::info!(screens = screens.len(), "host initial display selection");
        if remote_session() {
            // RDP owns this desktop. Neither saved super/manual preferences
            // nor headless fallback can attach local IDD outputs to it.
            return existing_screen(&screens);
        }
        if self.fallback_pin.is_none() {
            self.fallback_pin = fallback::pin().unwrap_or_else(|error| {
                tracing::warn!(error=%format!("{error:#}"), "optional display driver unavailable");
                None
            });
        }
        // A screen the host creates (fallback, super screen) takes the
        // controller's display size.
        let virtual_size = options
            .display
            .filter(|d| d.width > 0 && d.height > 0)
            .map_or((1920, 1080), |d| (d.width, d.height));
        let mut automatic = None;
        let targets = Topology::query(true)?.metadata()?;
        if !self.preferences.super_enabled
            && !targets.iter().any(|t| t.available && !t.foreign())
        {
            match self.fallback_driver() {
                Ok(driver) => {
                    automatic = fallback::ensure(
                        driver,
                        virtual_size.0,
                        virtual_size.1,
                        &[],
                        true,
                    )?;
                    screens = capture::screens()?;
                }
                Err(error) if !screens.is_empty() => {
                    tracing::warn!(
                        %error,
                        "using an existing display because the Farwing fallback driver is unavailable"
                    );
                }
                Err(error) => return Err(error),
            }
        }
        if self.preferences.super_enabled {
            let dpi = self.preferences.super_dpi;
            return match self.enter_super(virtual_size.0, virtual_size.1, dpi, lease) {
                Err(error) if can_use_existing(&error, &screens) => {
                    // Cleanup must succeed before we stream; otherwise the
                    // durable journal remains available for later recovery.
                    self.cleanup()?;
                    let existing: Vec<_> = capture::screens()?
                        .into_iter()
                        .filter(|current| {
                            screens.iter().any(|before| match &before.identity {
                                Some(identity) => current.identity.as_ref() == Some(identity),
                                None => current.device_name == before.device_name,
                            })
                        })
                        .collect();
                    let screen = existing_screen(&existing)?;
                    tracing::info!(%error, "super screen deferred; using the existing desktop");
                    // Keep super_enabled so a later unlocked connection retries.
                    Ok(screen)
                }
                result => result,
            };
        }
        let saved = self.preferences.manual.clone();
        ensure!(
            saved.len() <= 3 && saved.len() + screens.len() <= 5,
            "{}",
            t().features.screen_saved_layout_too_many
        );
        self.restoring = true;
        let restore = (|| -> Result<()> {
            for mut spec in saved {
                validate_modes(&[(spec.width, spec.height)])?;
                spec.identity = None;
                self.create(spec, lease, false)?;
            }
            // Physical modes belong to the current desktop owner. Previous
            // connections may remember virtual resources, but must not replay
            // a physical resolution/DPI over a game or a local user's choice.
            Ok(())
        })();
        self.restoring = false;
        restore?;
        let mut screens = capture::screens()?;
        for screen in &mut screens {
            if let Some(owned) =
                self.journal.owned.iter().find(|o| {
                    o.identity.is_some() && o.identity.as_ref() == screen.identity.as_ref()
                })
            {
                screen.id = display::source_id(&format!("farwing-virtual/{}", owned.guid))?;
                screen.render_adapter = self.render_adapter;
            }
        }
        // The host's screens are viewed as they are; the primary one first.
        let selected = if let Some(automatic) = automatic.as_ref() {
            screens.iter().find(|s| s.identity == automatic.identity)
        } else {
            screens.iter().find(|s| s.primary).or(screens.first())
        }
        .cloned()
        .context(t().features.screen_requested_unavailable)?;
        Ok(selected)
    }
}

fn can_use_existing(error: &anyhow::Error, screens: &[capture::Screen]) -> bool {
    !screens.is_empty() && layout_access_denied(error)
}

fn existing_screen(screens: &[capture::Screen]) -> Result<capture::Screen> {
    screens
        .iter()
        .find(|screen| screen.primary)
        .or(screens.first())
        .cloned()
        .context(t().features.screen_none_available)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::platform::display::topology::LayoutError;

    fn screen(id: i32, primary: bool) -> capture::Screen {
        capture::Screen {
            id,
            primary,
            device_name: format!("DISPLAY{id}"),
            display_name: "RDP".into(),
            width: 1920,
            height: 1080,
            left: 0,
            top: 0,
            fps: 60,
            dpi_scale: Some(100),
            hdr: false,
            adapter: 1,
            render_adapter: None,
            identity: Some(id.to_string()),
        }
    }

    #[test]
    fn initial_super_fallback_requires_layout_denial_and_an_existing_screen() {
        let screens = [screen(1, true)];
        assert!(can_use_existing(&LayoutError::Validate(5).into(), &screens));
        assert!(can_use_existing(&LayoutError::Apply(5).into(), &screens));
        assert!(!can_use_existing(&LayoutError::Validate(5).into(), &[]));
        assert!(!can_use_existing(&LayoutError::Validate(87).into(), &screens));
        assert!(!can_use_existing(
            &anyhow::anyhow!("driver unavailable"),
            &screens
        ));
    }

    #[test]
    fn existing_desktop_selects_primary_then_first_and_rejects_headless() {
        let screens = [screen(1, false), screen(2, true)];
        assert_eq!(existing_screen(&screens).unwrap().id, 2);
        assert_eq!(existing_screen(&screens[..1]).unwrap().id, 1);
        assert!(existing_screen(&[]).is_err());
    }

    #[test]
    fn rejected_creation_only_forgets_intent_after_original_layout_is_restored() {
        let original = saved_target();
        let before = SavedTopology {
            targets: vec![original.clone()],
        };
        let mut current = before.clone();
        // Native source IDs can change while modes remain identical.
        current.targets[0].source_group = "new".into();
        let mut added = original;
        added.identity = "temporary".into();
        current.targets.push(added);
        assert!(creation_rollback_unchanged(
            &before, &current, Some("temporary")
        ));
        assert!(!creation_rollback_unchanged(&before, &current, None));
        current.targets[0].width = 1280;
        assert!(!creation_rollback_unchanged(
            &before, &current, Some("temporary")
        ));
        assert!(!creation_rollback_unchanged(
            &before, &SavedTopology::default(), None
        ));
        assert!(creation_rollback_unchanged(&before, &before, None));
    }

    fn saved_target() -> SavedTarget {
        SavedTarget {
            identity: "physical".into(),
            source_group: "old".into(),
            left: 0,
            top: 0,
            width: 1920,
            height: 1080,
            rotation: 1,
            refresh_numerator: 60,
            refresh_denominator: 1,
            scan_line_ordering: 1,
        }
    }

    #[test]
    fn failed_first_creation_retains_begin_baseline_and_later_rollbacks_keep_prior_changes() {
        let original = SavedTopology {
            targets: vec![saved_target()],
        };
        let dpi = vec![("physical".to_owned(), 125)];
        let empty = Journal {
            mode_changes: Vec::new(),
            owner_pid: 1,
            owner_birth: 1,
            retired: false,
            token: "test".into(),
            baseline: SavedTopology::default(),
            dpi: Vec::new(),
            owned: Vec::new(),
            super_baseline: None,
            super_dpi: Vec::new(),
            applied: None,
            desired: None,
            applied_dpi: Vec::new(),
            desired_dpi: Vec::new(),
        };
        for was_dirty in [false, true] {
            let mut saved = empty.clone();
            if was_dirty {
                saved.baseline = original.clone();
                saved.dpi = dpi.clone();
                let mut prior = original.clone();
                prior.targets[0].width = 1600;
                saved.applied = Some(prior);
                saved.applied_dpi = vec![("physical".to_owned(), 150)];
            }
            let mut current = saved.clone();
            // begin() runs only inside create_inner for the first creation.
            current.baseline = original.clone();
            current.dpi = dpi.clone();
            let mut failed = original.clone();
            failed.targets[0].width = 1280;
            current.desired = Some(failed.clone());
            current.applied = Some(failed);
            current.applied_dpi = vec![("physical".to_owned(), 200)];
            current.desired_dpi = current.applied_dpi.clone();
            let restored = creation_rollback_journal(saved.clone(), &current, was_dirty);
            assert_eq!(restored.baseline, original);
            assert_eq!(restored.dpi, dpi);
            assert_eq!(
                restored.applied,
                if was_dirty { saved.applied } else { Some(original.clone()) }
            );
            assert_eq!(
                restored.applied_dpi,
                if was_dirty { saved.applied_dpi } else { dpi.clone() }
            );
            assert!(restored.desired.is_none());
            assert!(restored.desired_dpi.is_empty());
        }
    }

    #[test]
    fn denied_rollback_waits_for_monitor_departure_to_restore_the_layout() {
        let before = SavedTopology {
            targets: vec![saved_target()],
        };
        let mut pending = before.clone();
        pending.targets[0].width = 1280;
        let mut reads = 0;
        assert!(wait_for_creation_rollback(&before, None, Duration::from_secs(1), || {
            reads += 1;
            match reads {
                1 => anyhow::bail!("topology changing"),
                2 => Ok(pending.clone()),
                _ => Ok(before.clone()),
            }
        }).unwrap());
        assert_eq!(reads, 3);
        // A persistent change exhausts the window and requires native restore.
        assert!(!wait_for_creation_rollback(&before, None, Duration::ZERO, || {
            Ok(pending.clone())
        }).unwrap());
        assert!(wait_for_creation_rollback(&before, None, Duration::ZERO, || {
            anyhow::bail!("query failed")
        }).is_err());
    }
}
