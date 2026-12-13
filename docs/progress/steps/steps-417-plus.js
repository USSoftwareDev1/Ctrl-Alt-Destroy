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
  },
  {
    n: 432,
    date: "12 Dec 2026",
    title: "Boot sequence",
    changed: [
      "The game now opens with the Monkey Business Software logo (\"© 2027 Monkey Business Software\") over a troop of apes. It glitches, recolours into the game's cyan and dissolves with a cinematic bass drop into a fictional restricted-firmware boot (\"CRYPTOGRAPHIC CUSTODY SEAL … BROKEN\", \"LICENSE AGREEMENT … ACCEPTED ON YOUR BEHALF\") accompanied only by the keyboard. On the last keystroke it snaps to the CTRL - ALT - DESTROY wordmark with the startup sound, which leads into the main menu, and the menu music waits for it to finish.",
      "Phase 23 also opened with an audit of the whole interface against the presentation directive (docs/phase23_audit.md) and a new design system: bundled open-license fonts (Orbitron, Rajdhani, JetBrains Mono), UiTokens (palette, sizes, cut-corner shapes), a theme generated from them, shared animation timing (UiMotion) and shaders (backdrop, CRT, globe, logo transition, map ocean and land)."
    ],
    files: [
      [
        "scripts/ui/boot_sequence.gd",
        "new"
      ],
      [
        "scenes/boot.tscn",
        "main scene"
      ],
      [
        "scripts/ui/design/ui_tokens.gd",
        "design tokens"
      ],
      [
        "tools/build_theme.gd",
        "theme generator"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Launch the game."
  },
  {
    n: 433,
    date: "12 Dec 2026",
    title: "Option to skip the boot sequence",
    changed: [
      "Any key or click skips straight to the menu; Settings → Display → Boot sequence turns it off for good."
    ],
    files: [
      [
        "scripts/ui/ui_settings.gd",
        "skip_boot"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Settings → Display."
  },
  {
    n: 434,
    date: "12 Dec 2026",
    title: "Optional CRT scanline effect",
    changed: [
      "A subtle scanline and edge-darkening overlay across the whole interface (on by default, switchable). It never reads the screen, so it costs almost nothing."
    ],
    files: [
      [
        "scripts/ui/fx/crt.gdshader",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Settings → Display → CRT scanlines."
  },
  {
    n: 435,
    date: "12 Dec 2026",
    title: "Glow on selected terminal text",
    changed: [
      "Terminal text has a faint phosphor glow; selected text gets a bright cyan highlight. Key titles (DESTROY) carry a soft glow."
    ],
    files: [
      [
        "scripts/ui/terminal_feed.gd",
        "glow"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Select text in the terminal."
  },
  {
    n: 436,
    date: "12 Dec 2026",
    title: "Smooth screen transitions",
    changed: [
      "Switching between World, AI Lab, Systems and Intel fades and lifts the new screen in (0.22 s, shared easing); reduced motion skips it."
    ],
    files: [
      [
        "scripts/ui/view_switcher.gd",
        "_animate_in"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Switch screens."
  },
  {
    n: 437,
    date: "12 Dec 2026",
    title: "Animated resource counters",
    changed: [
      "Resource values roll quickly toward a new value and flash teal for a good change or red for a bad one (Exposure the other way round)."
    ],
    files: [
      [
        "scripts/ui/resource_bar_display.gd",
        "_rolled"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Buy something and watch Data."
  },
  {
    n: 438,
    date: "12 Dec 2026",
    title: "Map pulses for important regional events",
    changed: [
      "Countries pulse with an expanding ring and echo, coloured by cause: violet first AI influence, amber regional events and coalition operations, red collapse, cyan your abilities."
    ],
    files: [
      [
        "scripts/ui/world_map_view.gd",
        "_connect_event_pulses"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Use an ability on a country."
  },
  {
    n: 439,
    date: "12 Dec 2026",
    title: "Notification queue",
    changed: [
      "Important and critical messages appear as cards stacked in the upper right; at most three show at once, the rest wait. The centre banners (alert stage, synergy) take turns instead of overlapping."
    ],
    files: [
      [
        "scripts/ui/notification_center.gd",
        "new"
      ],
      [
        "scripts/ui/design/banner_lane.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Let several alerts arrive together."
  },
  {
    n: 440,
    date: "12 Dec 2026",
    title: "Notification priority levels",
    changed: [
      "Every message is ordinary (·), important (▲) or critical (◆): shown by glyph and label as well as colour. The stolen AI's words arrive as violet TRANSMISSION cards that type themselves out, its own identity."
    ],
    files: [
      [
        "scripts/ui/design/ui_priority.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Watch the terminal and the cards."
  },
  {
    n: 441,
    date: "12 Dec 2026",
    title: "Filter for unimportant terminal messages",
    changed: [
      "ALL / ▲ IMPORTANT / ◆ CRITICAL buttons on the terminal hide lower-priority lines."
    ],
    files: [
      [
        "scripts/ui/workstation_shell.gd",
        "filter bar"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Terminal → ▲ IMPORTANT."
  },
  {
    n: 442,
    date: "12 Dec 2026",
    title: "Keyboard shortcuts",
    changed: [
      "Space pause/resume, 1/2/3 speed, F1–F4 screens, Tab next screen, Esc the system menu (Resume, Save, Settings, Statistics, Glossary, Main menu, Exit)."
    ],
    files: [
      [
        "scripts/ui/workstation_shell.gd",
        "shortcuts"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Press Space, F2, Esc."
  },
  {
    n: 443,
    date: "12 Dec 2026",
    title: "Searchable upgrade names and descriptions",
    changed: [
      "A search field in the AI Lab lists matching upgrades with their category; non-matching nodes fade back; a result opens its category and selects it."
    ],
    files: [
      [
        "scripts/ui/upgrade_search.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "AI Lab → Search upgrades."
  },
  {
    n: 444,
    date: "12 Dec 2026",
    title: "Tooltips on numerical statistics",
    changed: [
      "Every label naming a game term (resources, Global collapse, Crisis Pressure, Awareness…) explains it on hover, from the glossary data; resource tooltips already show live breakdowns."
    ],
    files: [
      [
        "scripts/ui/workstation_shell.gd",
        "_glossary_tooltips"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Hover a statistic."
  },
  {
    n: 445,
    date: "12 Dec 2026",
    title: "Statistics history with graphs",
    changed: [
      "A new StatsHistory recorder samples the campaign daily (saved with the game as an optional section, so older saves still load). Campaign Statistics shows six charts covering the whole campaign with hover readouts."
    ],
    files: [
      [
        "scripts/simulation/stats_history.gd",
        "new autoload"
      ],
      [
        "scripts/ui/stats_history_panel.gd",
        "new"
      ],
      [
        "scripts/ui/components/line_chart.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Intel → Campaign Statistics."
  },
  {
    n: 446,
    date: "12 Dec 2026",
    title: "Glossary",
    changed: [
      "41 terms grouped by section, searchable, from data/ui/glossary.json (also used for tooltips)."
    ],
    files: [
      [
        "data/ui/glossary.json",
        "new"
      ],
      [
        "scripts/ui/glossary_panel.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Intel → Glossary."
  },
  {
    n: 447,
    date: "12 Dec 2026",
    title: "Colour-blind friendly map palette",
    changed: [
      "Map palettes: Standard, Deuteranopia, Protanopia, Tritanopia, High contrast. Systemic crisis and collapse are also marked ◆ on the map, so nothing relies on colour alone. The map itself was rebuilt as the centerpiece: shader ocean with coastal glow and dot grid, animated land texture, dark tinted fills, breathing selection glow with target brackets."
    ],
    files: [
      [
        "scripts/ui/design/ui_palettes.gd",
        "new"
      ],
      [
        "scripts/ui/fx/map_ocean.gdshader",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Settings → Accessibility → Map colour palette."
  },
  {
    n: 448,
    date: "12 Dec 2026",
    title: "Adjustable interface text size",
    changed: [
      "90%, 100%, 115% or 130% interface scale."
    ],
    files: [
      [
        "scripts/ui/ui_settings.gd",
        "text_scale"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Settings → Accessibility."
  },
  {
    n: 449,
    date: "12 Dec 2026",
    title: "Reduced-motion option",
    changed: [
      "Shortens or removes animations and freezes animated backgrounds everywhere (UiMotion)."
    ],
    files: [
      [
        "scripts/ui/design/ui_motion.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Settings → Accessibility."
  },
  {
    n: 450,
    date: "12 Dec 2026",
    title: "Complete settings menu",
    changed: [
      "Display (boot, CRT, atmosphere strength, developer tools), Accessibility (text size, reduced motion, palette) and Audio (every bus and the audio switches). Debug tools are hidden in normal play unless Developer tools is on."
    ],
    files: [
      [
        "scripts/ui/settings_panel.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Main menu → Settings."
  },
  {
    n: 451,
    date: "12 Dec 2026",
    title: "Main menu with Continue, New Game, Load Game, Settings and Exit",
    changed: [
      "Redesigned: the CTRL - ALT - DESTROY wordmark, numbered entries with sliding accent bars, a slowly turning holographic globe built from the game's own country shapes. Continue resumes the campaign in memory or loads the latest unfinished save."
    ],
    files: [
      [
        "scripts/ui/main_menu.gd",
        "rebuilt"
      ],
      [
        "scripts/ui/components/holo_globe.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "Main menu."
  },
  {
    n: 452,
    date: "12 Dec 2026",
    title: "Confirmation before abandoning a campaign",
    changed: [
      "Starting a new game while a campaign runs, leaving to the menu and exiting from the system menu all ask first in a styled confirmation dialog."
    ],
    files: [
      [
        "scripts/ui/components/confirm_dialog.gd",
        "new"
      ]
    ],
    tests: [
      "test_phase23 (25 checks)"
    ],
    verify: "New Game with a campaign running."
  },
  {
    n: "452a",
    date: "12 Dec 2026",
    title: "Second visual pass: event cards, Systems, Intel, map legend, AI instability",
    changed: [
      "Event reports are dossier cards: cyan CLASSIFIED for intelligence, red when time is held, violet SUBJECT // LIVE for the AI (its words type out). Effects are colour-coded.",
      "Decisions are a held-time console: two option cards (A / B) with every consequence coloured (benefits teal, costs amber, drawbacks red); the hovered card lights up.",
      "Systems: a 4 × 3 grid of status tiles (status chip, stripe and segmented bar in the status colour, selection brackets), a header naming the target, a status key, and framed Ability Console and Operations Log bays.",
      "Intel: threat meters on their own cards; the opposition report uses Orbitron headings and readable body text.",
      "World: a colour key for the current overlay (exactly the map's colours, palette included); a 'No target selected' reticle in the empty info panel; wide events flash their countries without dozens of rings.",
      "AI instability: above Volatility 35 a faint violet haze, colour fringing and rare tearing lines grow toward 100; each malfunction plays a short glitch burst and shake. Reduced motion keeps only the haze. Presentation only."
    ],
    files: [
      ["scripts/ui/event_popup.gd", "restyled"],
      ["scripts/ui/event_choice_dialog.gd", "restyled"],
      ["scripts/ui/sector_health_bar.gd", "status tiles"],
      ["scripts/ui/workstation_shell.gd", "Systems/Intel/legend/empty state/instability"],
      ["scripts/ui/components/map_legend.gd", "new"],
      ["scripts/ui/components/empty_target.gd", "new"],
      ["scripts/ui/components/ai_instability_fx.gd", "new"],
      ["scripts/ui/fx/ai_instability.gdshader", "new"]
    ],
    tests: [
      "test_phase23b (18 checks)",
      "full regression"
    ],
    verify: "Play: open Systems and Intel, wait for an event decision, raise Volatility."
  },
  {
    n: "452b",
    date: "12 Dec 2026",
    title: "Third visual pass: tactile surfaces, rendered icons, Ability Deck, satellite map, colour schemes",
    changed: [
      "Every button, panel, card and input is a machined plate: top-lit gradient, bevel (lit upper-left, shaded lower-right), chamfer highlight, cut corners, corner brackets, hover glow and a pressed state that sinks in.",
      "83 rendered 3D icons (glass and gunmetal, one per upgrade and ability) generated with ElevenLabs and recoloured live to the scheme or group colour; locked items go grey.",
      "Systems: the ability drop-down is replaced by the Ability Deck: six colour-coded groups (Attack, Spread, Defend, Resources, Stealth, Endgame), icon cards with READY / cooldown ring / LOCKED, and a plain-English detail panel (what it does, what to target, costs) above the Activate button. Sector tiles became a compact 6 × 2 grid.",
      "AI Lab: research nodes are chamfered 3D hex tiles with their rendered icon, status engraved in the bevel; powered conduits glow with data pulses; a holographic honeycomb backdrop; a category briefing panel with large floating artwork, summary and progress fills the empty left side.",
      "World map: NASA Blue Marble satellite imagery (public domain) with deeper oceans, lighter coastal shelves, a drifting sun glint and slow procedural clouds with shadows; overlay colours tint the real ground.",
      "New-game screen: archetype cards with machined medallion emblems (no black square), tactile difficulty buttons and framed details; load-game screen restyled to match.",
      "Five colour schemes in Settings > Display: Cyan Command, Phosphor Green, Crimson Protocol (red, black and white), Ember Ops and Arctic White. The whole interface rebuilds instantly."
    ],
    files: [
      ["scripts/ui/design/ui_schemes.gd", "new"],
      ["scripts/ui/design/ui_surfaces.gd", "new"],
      ["scripts/ui/design/theme_builder.gd", "new (runtime theme)"],
      ["scripts/ui/components/ability_deck.gd", "new"],
      ["scripts/ui/components/icon_view.gd", "new"],
      ["scripts/ui/components/category_brief.gd", "new"],
      ["scripts/ui/research_node.gd", "3D hex tiles"],
      ["scripts/ui/archetype_icon.gd", "medallion emblems"],
      ["scripts/ui/fx/map_satellite.gdshader", "new"],
      ["scripts/ui/fx/map_clouds.gdshader", "new"],
      ["scripts/ui/fx/icon_tint.gdshader", "new"],
      ["scripts/ui/fx/research_backdrop.gdshader", "new"],
      ["data/ui/ability_groups.json", "new"],
      ["assets/icons/", "83 rendered icons"],
      ["assets/map/earth_blue_marble.jpg", "NASA Blue Marble"]
    ],
    tests: [
      "test_phase23c (new)",
      "full regression"
    ],
    verify: "Play: open Systems (Ability Deck), AI Lab, the World map; switch colour schemes in Settings > Display."
  },
  {
    n: "452c",
    date: "13 Dec 2026",
    title: "Visual-first pass: fewer words, more pictures; new type",
    changed: [
      "New type: Audiowide for headings, names, tabs and buttons, Oxanium for everything else (both OFL), two points larger than before; the CTRL-ALT-DESTROY logo keeps Orbitron.",
      "Country panel: a radar chart of the country's profile, every stat as icon + segmented gauge + number (names in tooltips) and a stage-coloured crisis meter.",
      "Upgrade details: a visual dossier: the rendered icon on a pedestal, tier pips, effects as icon chips, synergy partners and requirements as small hex icons with a tick or lock, cost and research-time chips.",
      "Top bars: resources as coloured glyphs with fill meters; global collapse and stability as ring gauges with just the number.",
      "Terminal feed: a compact day-hour stamp and a coloured icon per entry type instead of tag words.",
      "Intel: three large threat dials and a threat board (alert ladder, budget chips, coalition technology tiles, research ring, ability cards with status lamps); the full report behind a Details toggle.",
      "Ability Deck: the targeting sentence became a live diagram (country, then sector) that ticks off each step; event and decision effects carry their glyphs.",
      "Also: double-click buys an upgrade; research tooltips no longer blink; sector tiles show a status lamp instead of the word."
    ],
    files: [
      ["scripts/ui/design/ui_glyphs.gd", "new: vector icon set + inline textures"],
      ["scripts/ui/components/attribute_radar.gd", "new"],
      ["scripts/ui/components/upgrade_dossier.gd", "new"],
      ["scripts/ui/components/ring_gauge.gd", "new"],
      ["scripts/ui/components/threat_dials.gd", "new"],
      ["scripts/ui/components/threat_board.gd", "new"],
      ["scripts/ui/country_attributes_panel.gd", "icon gauges"],
      ["scripts/ui/terminal_feed.gd", "icons"],
      ["fonts/", "Audiowide, Oxanium (+ OFL licences)"]
    ],
    tests: [
      "test_phase23c (double click)",
      "full regression"
    ],
    verify: "Play: select a country, an upgrade, open Intel and Systems; trigger a decision event."
  },
  {
    n: "453–464",
    date: "13 Dec 2026",
    title: "Phase 24 batch 1: the tutorial",
    changed: [
      "Tutorial objective manager (Tutorial autoload): ten objectives from data/tutorial/tutorial.json, one at a time, each completed by real play: pick a foothold, earn 10 Data, buy an upgrade, reach a second country, open Systems, use an ability, open Intel (awareness and trace), AI Integrity, synergies and anti-synergies, how you win.",
      "A briefing card docked on the right of the terminal: glyph, short title, one or two lines, a progress gauge for numeric goals; pulsing brackets point at what to use (the map, the Data counter, the AI LAB button, then the research tree inside it...).",
      "Explanations wait for GOT IT and pause the clock while shown; action steps can be skipped one at a time.",
      "TURN OFF on the card disables tutorial prompts for good; Settings > Display > Tutorial prompts brings them back. Finishing the tutorial turns them off for later campaigns by itself.",
      "Onboarding only: the tutorial reads the game and never changes the simulation; saves carry its progress, older saves run without it."
    ],
    files: [
      ["scripts/tutorial/tutorial_manager.gd", "new autoload Tutorial"],
      ["scripts/ui/tutorial_overlay.gd", "new: card + highlight"],
      ["data/tutorial/tutorial.json", "new: objectives (editable text)"],
      ["scripts/ui/view_switcher.gd", "view_changed signal"],
      ["scripts/ui/ui_settings.gd, settings_panel.gd", "tutorial_prompts"]
    ],
    tests: ["test_tutorial (new)"],
    verify: "New Game → Begin: the card asks you to pick a foothold; follow the brackets through all ten objectives."
  },
  {
    n: "465–474",
    date: "13 Dec 2026",
    title: "Phase 24 batch 2: achievements and replayability",
    changed: [
      "Persistent achievement manager (Achievements autoload, user://profile.json): 20 achievements from data, including Hello World, Ghost in the Machine, My Own Worst Enemy, Skynet Who?, One Percent, Too Clever for Your Own Good, Unplugged, Against All Odds, The Butterfly Effect and The Last Human Error, plus endings, difficulty wins and unusual upgrade combinations (Paradox Engine, Polymath, Purist, Pacifist Protocol). An ACHIEVEMENT UNLOCKED banner shows in game.",
      "Unlockable archetypes: Hydra (fast spread, fragile) and Architect (fast research, softer hits), with new rendered emblems; locked cards show the achievement they need.",
      "Six unlockable starting modifiers (up to two per campaign): Seed Capital, Cold Boot, Hardened Kernel, Overclocked Cores, Viral Payload, Dead Man's Switch, through the modifier system.",
      "Records screen (main menu): campaign history (ending, date, difficulty, archetype, mode, seed, country, day, score) and the achievement wall.",
      "New Game modes: Standard, Custom Scenario (sliders for starting Data, Compute, Energy, Integrity, foothold influence, coalition budget and campaign length; achievements off) and Daily Challenge (offline: the local date picks the world, difficulty, archetype and modifier; best score and attempts kept).",
      "World seed field: any number or word builds its own world; empty keeps the designed world."
    ],
    files: [
      ["scripts/meta/achievement_manager.gd", "new autoload Achievements"],
      ["scripts/simulation/scenario.gd", "new autoload Scenario"],
      ["data/meta/achievements.json, data/scenario/scenario.json", "new"],
      ["scripts/ui/new_game_screen.gd", "modes, seed, modifiers, locks"],
      ["scripts/ui/records_screen.gd, scenes/records.tscn", "new"],
      ["scripts/ui/achievement_toast.gd", "new"],
      ["data/archetypes/archetypes.json, assets/icons/archetypes/", "Hydra, Architect"]
    ],
    tests: ["test_phase24b (new)", "full regression"],
    verify: "Main menu → Records; New Game → try Daily Challenge and Custom Scenario; buy your first upgrade for Hello, World."
  }
]);
