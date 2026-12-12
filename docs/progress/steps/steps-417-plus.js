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
  }
]);
