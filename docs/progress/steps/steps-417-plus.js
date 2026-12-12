// Build log data: the Phase 21 audit, Checkpoint 21 and Steps 417 onwards. New steps are appended to the end of this file (before the closing "]);").
window.STEPS = (window.STEPS || []).concat([
  {
    n: "416a",
    date: "11–12 Dec 2026",
    title: "Phase 21 audit: bugs, disconnected upgrades and first balance changes",
    changed: [
      "Diagnostic audit after the first 100-campaign batch (0% wins), run as 5 small deterministic headless campaigns with a new diagnostics recorder (daily timeline, invariant checks, per-system timing).",
      "Confirmed bugs fixed: Compute and Energy never regenerated (now 4 and 2 per hour); configs nobody held were re-read from disk every call (now held once, which made campaigns about 3× faster); the lab's quiet mode was undone by new_game.",
      "Five disconnected upgrade effects wired: Restoration Protocol, Decoy Echo and Vanish (new unlock abilities), Digital Rebirth (once per campaign at 0 Integrity), and the minimum-influence floor. Aegis Network's opposition resistance now weakens the counter-opposition abilities, so Adaptive Shield works.",
      "Collapse options A + B: the AI's influence erodes a country's sectors (above 25 influence, up to 0.6 Health an hour) and slows their recovery (up to −50%). Global Collapse previously peaked around 6.5% because nothing but abilities damaged infrastructure.",
      "Base Exposure decay of 0.1 an hour: Exposure used to fall only with Null Signature, so most playstyles were always traced.",
      "All new values are provisional and live in crisis_config and player_config."
    ],
    files: [
      ["scripts/simulation/config_cache.gd", "hold_all"],
      ["scripts/simulation/lab/sim_diagnostics.gd", "diagnostics recorder"],
      ["scripts/simulation/ability_manager.gd", "required_unlock, counter_opposition"],
      ["scripts/simulation/player.gd", "regenerate, Digital Rebirth, get_exposure_decay"],
      ["scripts/simulation/world_state.gd", "influence floor, apply_influence_erosion, get_influence_recovery_factor"],
      ["config/crisis_config.tres", "influence erosion / slowdown"],
      ["config/player_config.tres", "regeneration, exposure decay"]
    ],
    tests: [
      "5 diagnostic campaigns, before → after: collapse peak ~6.5% → 34–82%; wins went from none to Silent World (Random day 134, Economist day 120) and Machine God (Guardian day 208). Ability-spamming Aggressors are still traced around day 92.",
      "New tests: test_audit_fixes, test_upgrade_wiring, test_influence_collapse, test_exposure_decay. Full headless regressions pass, except about 30 UI tests that can't render headless (their logic checks pass).",
      "Commits 54398fa, b779e3e, 93305a4, cb9803f."
    ],
    verify: "Manual playtest: collapse now builds from spreading influence; Exposure fades during quiet play."
  },
  {
    n: "C21",
    date: "12 Dec 2026",
    title: "Phase 21 complete: balancing laboratory",
    changed: [
      "Phase 21 closes with the Simulation Laboratory (Steps 399–416) and the audit fixes. The laboratory runs deterministic headless campaigns with automated players and reports win rates, upgrade usage, strong combinations and problems.",
      "Your manual playtest found the game confusing and aimless without guidance. The fun and balance discussion resumes after the Phase 24 tutorial."
    ],
    files: [],
    tests: [
      "No extra checkpoint regression: every change today was tested with targeted runs and full headless regressions."
    ],
    verify: "Next: Phase 22."
  },
  {
    n: 417,
    date: "12 Dec 2026",
    title: "Central audio manager with separate buses",
    changed: [
      "New AudioManager autoload. Buses Music, Interface, Ambience, Alert and Voice, all sent to Master, plus a hidden Radio bus (band-pass and light distortion) that makes intercepted government transmissions sound like radio.",
      "Every sound, voice line and music layer is listed in data/audio/audio.json with its bus, volume, cooldown and whether it counts as a repetitive warning, so everything is tunable without code.",
      "Sound only listens to the game and never changes it: a 120-hour run gives the same world checksum with or without audio.",
      "All 70 audio files were generated for this game with ElevenLabs: 8 music tracks, 39 sound effects and 23 voice lines.",
      "Sound switches off automatically for tests, the headless simulation worker and Simulation Laboratory campaigns."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "new autoload"
      ],
      [
        "data/audio/audio.json",
        "sound catalogue"
      ],
      [
        "audio/",
        "70 generated files"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): buses, routing, all 70 files load, cooldowns, determinism."
    ],
    verify: "Open the game; audio plays through the five buses."
  },
  {
    n: 418,
    date: "12 Dec 2026",
    title: "Interface click on navigation buttons",
    changed: [
      "A subtle digital click plays when a navigation button (World, AI Lab, Systems, Intel) is pressed. Other buttons in the game get the same click."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "_on_node_added"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless)"
    ],
    verify: "Switch views with the navigation buttons."
  },
  {
    n: 419,
    date: "12 Dec 2026",
    title: "Upgrade purchase sound",
    changed: [
      "Buying an upgrade plays a rising 'installed' chime, and EXTINCTION OS says \"Upgrade integrated.\" Upgrades that need research play a processing tone when research starts, and a completion chime plus \"Research complete.\" when it finishes."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "_on_purchased"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): a real purchase plays its sound."
    ],
    verify: "Buy an upgrade in the AI Lab."
  },
  {
    n: 420,
    date: "12 Dec 2026",
    title: "Rejected purchase sound",
    changed: [
      "New signals Upgrades.purchase_refused(id, reason) and Abilities.use_refused(id). They fire when an action is refused and nothing changed. Both play a short denied buzz.",
      "When the reason was not enough Data, the system voice adds \"Insufficient resources.\""
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "purchase_refused"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "use_refused"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): refusal reason 'data', reject sound and announcement; refused ability use."
    ],
    verify: "Try to buy an upgrade you can't afford."
  },
  {
    n: 421,
    date: "12 Dec 2026",
    title: "Terminal notification sound",
    changed: [
      "Every new line in the terminal feed plays a quiet retro blip. It is marked as a repetitive warning, so it can be switched off (Step 431)."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "_on_notification"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless)"
    ],
    verify: "Watch the terminal panel during play."
  },
  {
    n: 422,
    date: "12 Dec 2026",
    title: "Warning sounds for rising alert stages",
    changed: [
      "When the government alert stage rises, a two-tone warning sounds (a distorted klaxon from stage 4), EXTINCTION OS announces \"Warning. Government alert level increased.\", then the player overhears an intercepted command transmission for the new stage (stages 1 to 5). Falling stages are silent.",
      "This replaces the tone the alert banner used to synthesise."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "on_alert_stage_changed"
      ],
      [
        "scripts/ui/alert_stage_toast.gd",
        "synth removed"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless); test_alert_notification updated (13 checks)."
    ],
    verify: "Let awareness rise past 20%."
  },
  {
    n: 423,
    date: "12 Dec 2026",
    title: "Continuous ambient soundtrack layer",
    changed: [
      "A deep sub-bass drone with server-room air plays throughout gameplay. It is the base of the adaptive soundtrack: six stems of one piece (90 BPM, D minor, 4/4) cut into a 16-bar loop (42.7 s).",
      "Every layer starts together and changes player at each loop boundary with a 1.5-second crossfade, so the layers stay locked together.",
      "The main menu and the results screen get their own tracks."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "adaptive soundtrack"
      ],
      [
        "audio/music/drone.mp3",
        "stem"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): six layers, every stem longer than one loop plus the crossfade."
    ],
    verify: "Start a campaign and listen."
  },
  {
    n: 424,
    date: "12 Dec 2026",
    title: "Second layer that rises with government awareness",
    changed: [
      "Mechanical industrial percussion (metal clanks, hydraulics, machine hits) fades in as global awareness rises: silent below 10%, full at 80%."
    ],
    files: [
      [
        "data/audio/audio.json",
        "layer percussion"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): awareness 45 gives 0.5."
    ],
    verify: "Raise Exposure and listen as the machines join in."
  },
  {
    n: 425,
    date: "12 Dec 2026",
    title: "Crisis layer controlled by global crisis pressure",
    changed: [
      "A distorted bass riff grows with global crisis pressure: silent below 5, full at 50.",
      "The calm ambient synth does the opposite and recedes as pressure rises, which is the 'normal global conditions' layer."
    ],
    files: [
      [
        "data/audio/audio.json",
        "layers bass, ambient"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless)"
    ],
    verify: "Let influence erode infrastructure."
  },
  {
    n: 426,
    date: "12 Dec 2026",
    title: "AI malfunction sounds controlled by Volatility",
    changed: [
      "A glitch-texture layer (bitcrushed stutters, data corruption) rises with AI Volatility: silent below 10, full at 75.",
      "Every malfunction plays one of three glitch effects, and EXTINCTION OS says \"Malfunction detected. Rerouting.\""
    ],
    files: [
      [
        "data/audio/audio.json",
        "layer glitch"
      ],
      [
        "scripts/audio/audio_manager.gd",
        "_on_malfunction"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): Volatility 42.5 gives 0.5."
    ],
    verify: "Raise Volatility."
  },
  {
    n: 427,
    date: "12 Dec 2026",
    title: "Heartbeat layer controlled by trace progress",
    changed: [
      "A heavy heartbeat lands exactly on the soundtrack's beat once trace progress reaches 15%: every 4 beats, every 2 from 50%, every beat from 75%, and louder as the trace closes in.",
      "At 50% trace a siren sounds, the system warns \"Intrusion trace in progress.\" and an intercept says the source is partly fixed. If the trace falls back below 25%, the commander reports the signal lost."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "heartbeat_every, check_thresholds"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): heartbeat spacing at 10, 20, 60 and 80% trace; warnings and intercepts."
    ],
    verify: "Let the trace meter climb."
  },
  {
    n: 428,
    date: "12 Dec 2026",
    title: "Dedicated endgame soundtrack layer",
    changed: [
      "When the endgame begins, a dissonant apocalyptic atmosphere (clustered strings, detuned choir drones) takes over and the calm synth falls silent. A massive impact plays with \"Endgame protocol engaged.\"",
      "This replaces the endgame tones the interface used to synthesise.",
      "At the final outcome everything falls to near silence over a faint electrical whine. Victory or defeat then gets its sting and announcement (\"Civilization offline. Objective complete.\" or \"Connection terminated.\"), replacing the synthesised ending tones. This resolves the pending item 'ending_audio'."
    ],
    files: [
      [
        "audio/music/endgame.mp3",
        "stem"
      ],
      [
        "scripts/ui/endgame_effects.gd",
        "synth removed"
      ],
      [
        "scripts/ui/results_screen.gd",
        "synth removed"
      ],
      [
        "data/rules/outcomes.json",
        "tones removed"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless); test_endgame, test_outcomes and test_checkpoint18 updated."
    ],
    verify: "Reach the endgame."
  },
  {
    n: 429,
    date: "12 Dec 2026",
    title: "Smooth volume transitions between layers",
    changed: [
      "Each layer's loudness moves toward its target at an even rate over 3 seconds (fade_seconds), both up and down. Loops crossfade over 1.5 seconds."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "update_music"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): a third of the way per second, reaching the target at 3 s, and back down smoothly."
    ],
    verify: "Watch awareness change and listen to the fades."
  },
  {
    n: 430,
    date: "12 Dec 2026",
    title: "Independent volume sliders for every audio bus",
    changed: [
      "Audio settings panel with sliders for Master, Music, Interface, Ambience, Alerts and Voice. It opens from a new Audio button on the main menu and a ♪ button in the in-game header.",
      "Settings are saved in user://audio_settings.cfg."
    ],
    files: [
      [
        "scripts/ui/audio_settings_panel.gd",
        "new"
      ],
      [
        "scripts/ui/audio_settings_button.gd",
        "new"
      ],
      [
        "scripts/ui/main_menu.gd",
        "Audio button"
      ],
      [
        "scenes/main.tscn",
        "Header/AudioButton"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): 6 sliders; moving the Voice slider sets the bus; save and load round trip."
    ],
    verify: "Main menu → Audio, or ♪ in the header."
  },
  {
    n: 431,
    date: "12 Dec 2026",
    title: "Settings to disable repetitive warning sounds",
    changed: [
      "Switches for repetitive warning sounds (terminal blips, event alerts, opposition scans and countermeasures, country collapse, trace siren, integrity warning), the system voice announcements and the intercepted government transmissions.",
      "Every sound also has its own cooldown, so nothing repeats too often."
    ],
    files: [
      [
        "scripts/audio/audio_manager.gd",
        "options"
      ],
      [
        "scripts/ui/audio_settings_panel.gd",
        "switches"
      ]
    ],
    tests: [
      "test_audio (44 checks, headless): switched off, the terminal blip is skipped; the voice switches work."
    ],
    verify: "Audio settings → untick 'Repetitive warning sounds'."
  }
]);
