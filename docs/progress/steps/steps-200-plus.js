// Build log data: Steps 200 onwards and their checkpoints. New steps are appended to the end of this file (before the closing "]);").
// Loaded by index.html, in order; each file adds its entries to window.STEPS.
window.STEPS = (window.STEPS || []).concat([
  {
    n: 200,
    date: "8 Dec 2026",
    title: "Automated tests: modifiers stack and expire correctly",
    changed: [
      "New permanent test tests/modifier_stacking_test.gd, like the other permanent tests: it lives in the project and exits with code 0 (pass) or 1 (fail). It now runs before every test run, alongside the three earlier permanent tests.",
      "Stacking, checked against V = clamp((B + A)(1 + M)Q, L, U): flat modifiers add; percentages add without compounding; multipliers compound; all three combine; counts repeat a modifier; order never matters; percentages stop at −100%; min and max apply last; removing one source removes only its part; the upgrade boost strengthens permanent but not temporary modifiers; per-country and conditional modifiers count only where and while they apply.",
      "Expiry: each temporary modifier counts for exactly its duration (2 h and 4 h side by side, one with no duration stays). Nothing counts down while paused, and speed doesn't matter. Re-registering restarts a duration, and removing a source is immediate. A timed ability's modifiers end in the same tick as its effect, and using it again restarts both. Upgrade levels come off when devolved or disabled, and a new game leaves nothing behind.",
      "A final run of 3,000 seeded random registrations, removals and ticks compares the engine with an independent model of the formula after every operation.",
      "It uses its own fixture modifiers, upgrades and abilities, so balancing changes to the game's data don't break it. No game code changed."
    ],
    files: [
      [
        "tests/modifier_stacking_test.gd",
        "new (permanent test)"
      ]
    ],
    tests: [
      "The new permanent test: 24 checks, all pass. Writing it caught one mistake in my own expected values (8 8 7 7 5 5 5, not 6).",
      "To prove it catches real bugs I broke the engine twice on purpose and restored it. Compounding percentages failed 5 checks, and expiring one tick late failed 7.",
      "All four permanent tests and all Phase 11 tests (Steps 190–199) pass."
    ],
    verify: [
      "From the project folder run: Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/modifier_stacking_test.gd. It ends with \"RESULT: all passed (24 checks)\" and exit code 0."
    ],
    note: ""
  },
  {
    n: "200b",
    date: "8 Dec 2026",
    title: "The synergy system",
    changed: [
      "Synergies: special bonuses that need two or more upgrades owned together, built to your twelve rules. New autoload Synergies.",
      "Rules 1–4: a synergy is active only while every required upgrade is owned and not disabled. It switches off the moment one is disabled or devolved (or a new game starts), and back on by itself when the requirements are met again. It is binary: upgrade levels never change its strength, and the upgrade boost doesn't strengthen it.",
      "Rules 5–7: every definition, its requirements and its effects come from the new data/rules/synergies.json. It is empty for now, ready for your synergy table; no synergies were invented. Effects go through the central modifier manager under the source synergy:<id>, registered once. The registration is removed before it is added again, and nothing happens unless the state actually changes, so a synergy can never apply twice. Invalid entries (fewer than two requirements, an unknown upgrade, an unregistered stat) are reported and skipped.",
      "Rules 8–10: upgrade tooltips and the AI Lab details panel get a SYNERGIES section listing each synergy the upgrade is part of, its partners, its effect and ACTIVE or what it still needs. A new Synergies button in the AI Lab opens a panel with every synergy, active first, with its effects and each requirement ✓ or ✗ (not owned / disabled). The developer modifier inspector names them \"Synergy: <name>\".",
      "Rules 11–12: each activation and deactivation is reported in the terminal (Intel feed), e.g. \"Synergy deactivated: Mind Link (Beta disabled).\" A new game clears them quietly. Effects on statistics no system reads yet are stored but marked \"(not active yet)\"."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "new (empty list)"
      ],
      [
        "scripts/simulation/synergy_manager.gd",
        "new (autoload Synergies)"
      ],
      [
        "scripts/ui/synergies_panel.gd",
        "new"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (registrations that the boost doesn't strengthen)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (SYNERGIES section)"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "edited (synergy names)"
      ],
      [
        "scenes/main.tscn",
        "SynergiesButton, SynergiesPanel; category tabs narrowed"
      ],
      [
        "project.godot",
        "Synergies autoload"
      ]
    ],
    tests: [
      "New test_synergies, 25 checks with fixture upgrades and synergies, all pass. Activation: Mind Link switched on only when both Alpha and Beta were owned. It registered its two effects once (Max Compute 150, passive Data ×1.1), with \"Synergy activated: Mind Link\" in the history and the terminal.",
      "Binary and no duplicates: Alpha at level 3 and repeated checks still showed two registrations and 150. Deactivation and removal: disabling Beta removed both modifiers at once (100, ×1), reported as \"(Beta disabled)\"; devolving Beta likewise (\"Beta not owned\"). Reactivation: enabling or re-buying Beta brought it back automatically.",
      "Trinity (three upgrades) worked, with its not-active-yet effect labelled, and the upgrade boost didn't strengthen synergies. Tooltips, the AI Lab panel (opaque, clear of the tabs), the inspector and a new game all behaved as described. Invalid definitions were reported.",
      "Full regression (every test through Step 200) and the four permanent tests: all pass. One older test needed updating: Checkpoint 3 keeps the exact list of the game's global systems, which now includes Synergies."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies (top right). It says \"No synergies defined yet\" until your synergy table is added to data/rules/synergies.json.",
      "To try one now, add { \"id\": \"try\", \"name\": \"Try\", \"requires\": [\"neural_expansion\", \"memory_redundancy\"], \"modifiers\": [{ \"target\": \"max_compute\", \"operation\": \"add\", \"value\": 50 }] } to the list. Buy both upgrades and the terminal reports it, Max Compute rises by 50, and the panel and both upgrades' tooltips show it. Devolve one and it switches off. Then undo the edit."
    ],
    note: "Built from the synergy rules (not a numbered step), so it is logged as 200b."
  },
  {
    n: 201,
    date: "8 Dec 2026",
    title: "Synergy: Deep Thought",
    changed: [
      "Deep Thought activates while Neural Expansion + Parallel Thought are both owned and active. Result: Research time −10%.",
      "In data/rules/synergies.json: research_time −10%, added to the upgrades' own percentages (with Accelerated Evolution as well: −20% from synergies). With Parallel Thought's own −15%, research time is ×0.75, or ×0.65 with both synergies."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "deep_thought"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 202,
    date: "8 Dec 2026",
    title: "Synergy: Endless Engine",
    changed: [
      "Endless Engine activates while Infinity Engine + Energy Optimization are both owned and active. Result: Compute regeneration +15%.",
      "In data/rules/synergies.json: compute_regen +15%. No system regenerates Compute yet, so the effect is stored and shown as \"(not active yet)\"."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "endless_engine"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 203,
    date: "8 Dec 2026",
    title: "Synergy: Self-Healing Mind",
    changed: [
      "Self-Healing Mind activates while Error Correction + Memory Redundancy are both owned and active. Result: Integrity recovery +20%.",
      "In data/rules/synergies.json: integrity_recovery +20%: Error Correction's 0.2 Integrity per hour becomes 0.24."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "self_healing_mind"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 204,
    date: "8 Dec 2026",
    title: "Synergy: Distributed Intelligence",
    changed: [
      "Distributed Intelligence activates while Digital Echo + Distributed Presence are both owned and active. Result: Data income +10%.",
      "In data/rules/synergies.json: passive_data +10% (both hourly Data incomes)."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "distributed_intelligence"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 205,
    date: "8 Dec 2026",
    title: "Synergy: Artificial Ghost",
    changed: [
      "Artificial Ghost activates while Phantom Presence + Quiet Mode are both owned and active. Result: Exposure gain −10%.",
      "In data/rules/synergies.json: exposure_gain −10%, added to Quiet Mode's own reduction."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "artificial_ghost"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 206,
    date: "8 Dec 2026",
    title: "Synergy: Synthetic Immortality",
    changed: [
      "Synthetic Immortality activates while Digital Rebirth + Immutable Core are both owned and active. Result: Rebirth restores an additional 15 Integrity.",
      "In data/rules/synergies.json: integrity_rebirth +15. The rebirth system isn't built yet, so it is stored and shown as \"(not active yet)\"."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "synthetic_immortality"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 207,
    date: "8 Dec 2026",
    title: "Synergy: Efficient Destruction",
    changed: [
      "Efficient Destruction activates while Cognitive Compression + Predator Protocol are both owned and active. Result: Ability costs −10%.",
      "In data/rules/synergies.json: New statistic ability_cost (\"Ability costs\", 0.1–10) in the stat registry, read by the ability manager for every check, preview and payment. With the synergy, Entropy Pulse costs 9/13.5/4.5 instead of 10/15/5."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "efficient_destruction"
      ],
      [
        "data/rules/stat_registry.json",
        "ability_cost"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "get_costs() applies ability_cost"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 208,
    date: "8 Dec 2026",
    title: "Synergy: Accelerated Evolution",
    changed: [
      "Accelerated Evolution activates while Autonomous Learning + Parallel Thought are both owned and active. Result: Research time −10%.",
      "In data/rules/synergies.json: research_time −10%; stacks additively with Deep Thought."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "accelerated_evolution"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 209,
    date: "8 Dec 2026",
    title: "Synergy: Cognitive Fortress",
    changed: [
      "Cognitive Fortress activates while Stability Matrix + Adaptive Architecture are both owned and active. Result: AI debuff duration −15%.",
      "In data/rules/synergies.json: counter_ai_debuff_duration −15%, the same statistic as Adaptive Architecture's own effect. Counter-AI debuffs don't exist yet, so it shows \"(not active yet)\"."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "cognitive_fortress"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass)."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 210,
    date: "8 Dec 2026",
    title: "Synergy: Omega Intelligence",
    changed: [
      "Omega Intelligence activates while Singularity + Recursive Intelligence are both owned and active. Result: Ability strength +15%, AI instability +20%.",
      "In data/rules/synergies.json: ability_strength +15% (every ability's strength ×1.15) and ai_instability +20% (no system yet: not active yet).",
      "Interface notification: whenever a synergy activates, a SYNERGY ACTIVATED banner appears below the resource bar with the synergy and its effect (e.g. \"Deep Thought: −10% Research time\"). It stays 4 seconds, then fades. Several in a row queue up, and deactivations don't pop up (the terminal reports those).",
      "All ten required pairs exist and none are mutually exclusive, so every synergy can be reached in one game. No descriptions were invented: each synergy shows its name, requirements and effect."
    ],
    files: [
      [
        "data/rules/synergies.json",
        "ten synergies"
      ],
      [
        "scripts/ui/synergy_toast.gd",
        "new (notification)"
      ],
      [
        "scenes/main.tscn",
        "SynergyToast"
      ]
    ],
    tests: [
      "Covered by the synergy-table test (test_synergy_table, 21 checks, all pass).",
      "Each of the ten, in a fresh game, activated once both upgrades were owned and registered exactly its table effects. The effects were checked where a system reads them: research time, Integrity recovery 0.24, Data ×1.1, Exposure gain −0.1, ability costs 9/13.5/4.5, ability strength ×1.15. The notification appeared, queued a second, faded, didn't show deactivations, reappeared on reactivation, and fits centred below the resource bar.",
      "Full regression and the four permanent tests pass. Updated older tests: the stat count (now 50), the synergy test (now ten real synergies), and the six Phase 8 research-tree tests. Those buy pairs that now trigger synergies, so they now start with synergies switched off and keep testing each upgrade on its own."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy both upgrades. A SYNERGY ACTIVATED notification appears, the terminal reports it, and it shows as ACTIVE in the Synergies panel and in both upgrades' tooltips. Devolve or disable one and it switches off."
    ],
    note: ""
  },
  {
    n: 211,
    date: "8 Dec 2026",
    title: "Conflict: Quiet Mode + Hyperconnectivity",
    changed: [
      "Combined propagation bonus reduced by 25%: only the bonus shrinks, the base rate is untouched. A new bonus_scale modifier kind multiplies a stat's positive percentage bonuses only (×0.75 here).",
      "New anti-synergy framework (autoload AntiSynergies, data/rules/anti_synergies.json): every conflict's requirements (upgrades owned and active, ability effects running), condition and penalty come from data. Penalties go through the modifier manager under anti:<id>, registered once and never strengthened by the upgrade boost. A penalty disappears the moment its requirements or condition stop holding. Each conflict touches only the mechanic it names (permanent rule)."
    ],
    files: [
      [
        "data/rules/anti_synergies.json",
        "new (8 conflicts)"
      ],
      [
        "scripts/simulation/anti_synergy_manager.gd",
        "new (autoload AntiSynergies)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (bonus_scale)"
      ],
      [
        "project.godot",
        "AntiSynergies autoload"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "With both owned, the propagation multiplier's bonus part was exactly 75% of what it is without Quiet Mode. Registered once however often checked, and removed the moment Quiet Mode was disabled or devolved."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on."
    ],
    note: ""
  },
  {
    n: 212,
    date: "8 Dec 2026",
    title: "Conflict: Overclock + Recursive Intelligence",
    changed: [
      "Additional Integrity decay of 0.5 per simulated hour while Overclock runs (requirement: Overclock's effect running + Recursive Intelligence owned).",
      "Recursive Intelligence's own +10% Integrity decay applies to all decay, so with Overheating the hourly loss is (1 + 0.5) × 1.1 = 1.65."
    ],
    files: [
      [
        "data/rules/anti_synergies.json",
        "Overclock + Recursive Intelligence"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "Integrity decay 1.65/h while Overclock ran; gone the same tick it ended; no conflict with Overclock alone."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on."
    ],
    note: ""
  },
  {
    n: 213,
    date: "8 Dec 2026",
    title: "Conflict: Infinity Engine + Quantum Fabrication",
    changed: [
      "Energy upkeep +25%."
    ],
    files: [
      [
        "data/rules/anti_synergies.json",
        "Infinity Engine + Quantum Fabrication"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "Energy upkeep exactly 25 percentage points higher with both; back once when Infinity Engine was re-enabled."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on."
    ],
    note: ""
  },
  {
    n: 214,
    date: "8 Dec 2026",
    title: "Conflict: Leviathan + Hibernation",
    changed: [
      "Hibernation's upkeep reduction becomes 50% instead of 100% while Leviathan is owned and active. Hibernation's upkeep effect is now written as −100% (same result as before) so the conflict can add +50% back. The 50 is configurable in data/rules/anti_synergies.json.",
      "All other Hibernation effects are unchanged, and no Resource-tree upgrade is touched. Shown on Hibernation's Activate tooltip, in the AI Lab and in the inspector."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "Hibernation upkeep −100%"
      ],
      [
        "scripts/ui/ability_button.gd",
        "conflict lines"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "Hibernation alone: upkeep ×0; with Leviathan: ×0.5 while growth stayed ×0; Leviathan disabled: ×0 again at once; Hibernation's tooltip shows the conflict."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on.",
      "Hover Activate with Hibernation chosen in Systems: the tooltip shows the Leviathan conflict."
    ],
    note: ""
  },
  {
    n: 215,
    date: "8 Dec 2026",
    title: "Conflict: Hibernation + offensive ability",
    changed: [
      "A successful offensive ability cancels Hibernation at once, removing its modifiers, and the terminal says why. New ability property offensive (true for the 8 Entropy and 5 Catastrophe abilities). A refused activation never cancels anything, and non-offensive abilities don't either. New Abilities.end_effect() ends an effect early."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "offensive flags"
      ],
      [
        "scripts/simulation/ability_definition.gd",
        "offensive"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "end_effect()"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "A refused Entropy Pulse and a non-offensive ability left Hibernation running; a successful Entropy Pulse cancelled it (upkeep and growth ×1 again) and cleared Leviathan + Hibernation."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on."
    ],
    note: ""
  },
  {
    n: 216,
    date: "8 Dec 2026",
    title: "Conflict: Multiple final specializations",
    changed: [
      "Mutually exclusive, enforced by the existing upgrade rules (Leviathan, Wraith and Oracle share the final_specialization group). Listed as ENFORCED, with no numerical penalty."
    ],
    files: [
      [
        "data/rules/anti_synergies.json",
        "Multiple final specializations"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "With Leviathan owned, Wraith couldn't be bought, and nothing was registered."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on."
    ],
    note: ""
  },
  {
    n: 217,
    date: "8 Dec 2026",
    title: "Conflict: Low Integrity + Synthetic Consciousness",
    changed: [
      "While Synthetic Consciousness is owned and active and AI Integrity is below 30%: AI malfunction chance ×1.5. The new statistic malfunction_chance is registered but inactive. Its registry entry names pending_system \"AI malfunction system\", and the new get_pending_systems() is the pending systems list. No malfunction system was created.",
      "Shown with \"(not active yet; pending: AI malfunction system)\" in the AI Lab, the terminal and the inspector."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "malfunction_chance (pending_system)"
      ],
      [
        "scripts/simulation/stat_registry.gd",
        "pending systems list"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "Not in force at 50%; in force below 30% (×1.5, one report); no repeat at 20%; cleared at 30%; cleared when Synthetic Consciousness was disabled even at low Integrity."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on."
    ],
    note: ""
  },
  {
    n: 218,
    date: "8 Dec 2026",
    title: "Conflict: Compute Exhaustion",
    changed: [
      "Ability strength −20% while available Compute is below 10% of max Compute, a conditional modifier (Step 198). Conditions can now be relative to another resource (\"of\": \"max_compute\"), so the threshold moves with max Compute.",
      "Cleared when Compute recovers to 10%. Reported in the terminal when it starts and clears, only on changes. Shown in the Compute tooltip, the AI Lab panel and the inspector. A refused ability never triggers it; only the actual Compute level does.",
      "Displays: the AI Lab button is now \"Synergies & Conflicts\" and the panel has a CONFLICTS section (IN FORCE / INACTIVE / ENFORCED, result, penalty, what it depends on, each ✓ or ✗). Upgrade tooltips have a CONFLICTS section. Activate tooltips list an ability's conflicts. The developer inspector names them \"Conflict: …\". Conflict names are the pairings from your table, plus \"Compute Exhaustion\"."
    ],
    files: [
      [
        "scripts/simulation/modifier_condition.gd",
        "\"of\" conditions"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "Compute tooltip"
      ],
      [
        "scripts/ui/synergies_panel.gd",
        "CONFLICTS section"
      ],
      [
        "scripts/ui/research_node.gd",
        "CONFLICTS section"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "conflict names, pending systems"
      ],
      [
        "scenes/main.tscn",
        "Synergies & Conflicts button"
      ]
    ],
    tests: [
      "Covered by the anti-synergy test (test_anti_synergies, 40 checks, all pass), which tests each conflict on its own.",
      "A refused Overload (not enough Compute) did nothing. 9 of 100: −20%, reported once; 3: no repeat, one registration; 10: cleared and reported. With Neural Expansion (max 120) 11 counted as exhausted and 12 didn't; devolving it back to max 100 cleared 11.",
      "Fixed along the way (found by the full regression): an ability whose own Compute payment tipped Compute into Exhaustion used to weaken itself (Judgment Day raised the meter by 32 instead of 40). Its strength is now fixed when it is activated, before its costs are paid; a check proves it hits at full strength while the next one is weakened. Older tests updated: the stat counts (51 stats, 17 not read yet), the ability properties (offensive), the list of global systems, and the panel summary. The engine and research-tree tests, and the permanent stacking test, now switch the game's conflicts off, because Compute Exhaustion is always registered (inactive until Compute is low). One Phase 10 check refills Compute, because paying for Overclock and Memory Purge now correctly triggers Exhaustion. Full regression and all four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: click Synergies & Conflicts. The CONFLICTS section shows each conflict, whether it is in force and what it depends on.",
      "Set Compute below 10 in DEBUG Resources: the terminal reports Compute Exhaustion, the Compute tooltip shows it ACTIVE and DEBUG Modifiers lists \"Conflict: Compute Exhaustion\". Raise Compute again and it clears."
    ],
    note: ""
  },
  {
    n: "C11",
    date: "9 Dec 2026",
    title: "No more mindless buying: builds, weaknesses and exclusive paths",
    changed: [
      "Checkpoint for Phase 11, no new features: the full regression was run and a checkpoint test written for your overview. The player can no longer mindlessly purchase everything. Some combinations create powerful builds, some create weaknesses, and some are mutually exclusive paths.",
      "Phase 11 at a glance: one centralized rules engine. Every modifiable statistic is in a stat registry with its limits. Upgrades, timed abilities, AI status effects, world events, synergies and conflicts all register their modifiers with the Modifiers engine: flat, percentage, special multipliers, temporary (auto-expiring), conditional and bonus scales. They combine by V = clamp((B + A)(1 + M)Q, L, U). No system needs to know how another works.",
      "On top of it: ten synergies (Steps 201–210) and eight conflicts (Steps 211–218), all in data files. They are shown in the AI Lab Synergies & Conflicts panel, upgrade and ability tooltips, the Compute tooltip, the terminal and the DEBUG Modifiers inspector.",
      "Nothing needed fixing: the checkpoint test and the full regression passed on the first run."
    ],
    files: [
      [
        "(no game files changed)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "Checkpoint 11 test, 13 checks, all pass. With unlimited Data, buying everything in tree order owns only 40 of 42 upgrades. Exactly one final specialization (Leviathan) is owned; buying in reverse order takes the other path (Oracle), and the two builds differ (Exposure gain).",
      "Powerful builds: the buy-everything build activates all 10 synergies. Neural Expansion + Parallel Thought cut research time by 25% instead of 15%. Weaknesses: that build also carries conflicts (Quiet Mode + Hyperconnectivity, Infinity Engine + Quantum Fabrication). Adding Quiet Mode to an influence build lowers its propagation (×1.6 → ×1.45). Running Compute dry costs 20% ability strength.",
      "Consistency: every modifier in the game targets a registered statistic, all synergies and conflicts load cleanly, the same choices always give an identical build, and a new game clears everything.",
      "Full regression, every test from Steps 1–218, plus the four permanent tests: all pass on the first run, nothing needed fixing."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: open Synergies & Conflicts to see every synergy and conflict and what each needs. Hover upgrades to see which synergies and conflicts they belong to.",
      "Buy Leviathan (AI Specializations): Wraith and Oracle can no longer be bought. Buy Quiet Mode and Hyperconnectivity: the terminal reports the conflict and DEBUG Modifiers shows \"Conflict: Quiet Mode + Hyperconnectivity\"."
    ],
    note: ""
  },
  {
    n: 219,
    date: "9 Dec 2026",
    title: "Persistent OppositionState data structure",
    changed: [
      "Phase 12 begins: the world fights back. The opposition, a fictional world coalition, gets its own state alongside the player's, and both sides modify the same simulated world.",
      "New OppositionState (class_name OppositionState): the structure only, like PlayerState at Step 41. Its ten statistics (awareness, trace progress, defense budget …) are added by the steps that name them. Saving, copying and comparing already work for whatever statistics it lists, so each one only needs adding to its STATS list.",
      "New global Opposition (autoload) holds exactly one OppositionState for the whole game. It survives screen changes and the interface being rebuilt, and a new game replaces it with a fresh one (signal opposition_reset)."
    ],
    files: [
      [
        "scripts/simulation/opposition_state.gd",
        "new (OppositionState)"
      ],
      [
        "scripts/simulation/opposition.gd",
        "new (autoload Opposition)"
      ],
      [
        "project.godot",
        "Opposition autoload"
      ]
    ],
    tests: [
      "New test_opposition_state, 8 checks, all pass. The Opposition global exists with one OppositionState, a separate class from PlayerState, with no statistics yet. It is the same object every time, including after the main scene is freed and rebuilt. Copy, compare and save/load round trip work, and a new game gives a fresh, announced state.",
      "The Checkpoint 3 test's list of global systems now includes Opposition. Player state tests and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5): the Output panel shows \"Opposition: created OppositionState { }\" (empty until its statistics are added). Nothing changes on screen yet.",
      "Reload the project in the editor once so Godot registers the new OppositionState class name."
    ],
    note: ""
  },
  {
    n: 220,
    date: "9 Dec 2026",
    title: "The ten opposition statistics",
    changed: [
      "OppositionState now holds the ten statistics from your table, each with its name and purpose: Awareness, Trace progress, Defense budget, Research progress, Coalition unity, Containment strength, Adaptation, Recovery efficiency, Counter-AI strength and Alert stage.",
      "Limits: eight are percentages (0–100). Defense budget is a currency (0 or more, no upper limit). Alert stage is a whole-number stage from 0 (calm) to 5. Values outside the limits are clamped; an invalid number becomes 0.",
      "Provisional starting values in the new config/opposition_config.tres (Phase 21 tunes them): defense budget 50, coalition unity 50%, containment strength 10%, recovery efficiency 50%, everything else 0, alert stage 0 of 5. A new game starts from these.",
      "These are the coalition's own world-wide numbers, separate from each country's Alert level and Adaptation attributes and from sectors' Adaptation. Nothing uses them yet, and nothing changes on screen."
    ],
    files: [
      [
        "scripts/simulation/opposition_state.gd",
        "the ten statistics"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "new"
      ],
      [
        "config/opposition_config.tres",
        "new (starting values)"
      ]
    ],
    tests: [
      "New test_opposition_stats, 15 checks, all pass: the ten statistics in table order with names and purposes; starting values from the config, and an edited config changes new states. Percentages stop at 100 and nothing goes below 0. The budget has no upper limit. The alert stage rounds to whole stages and stops at 5. Invalid numbers become 0. Save/load and copies keep every value, bad saved values are clamped, and a new game restarts from the starting values.",
      "The Step 219 test was updated (it checked for no statistics), and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5): the Output panel lists the opposition's starting values (\"Opposition: created OppositionState { awareness 0 … defense_budget 50 … alert_stage 0 }\").",
      "Open config/opposition_config.tres in the editor's Inspector to see and change the starting values."
    ],
    note: ""
  },
  {
    n: 221,
    date: "9 Dec 2026",
    title: "Global government awareness on the Intel screen",
    changed: [
      "The Intel screen shows GLOBAL GOVERNMENT AWARENESS: the opposition's Awareness statistic as a percentage with one decimal (rounded down, never showing more than there is), an amber bar from 0 to 100% and the explanation \"How seriously the fictional world perceives the threat.\" Hovering explains it too.",
      "It is a display only: it reads the Opposition global every frame and never changes it, so it follows the statistic at once and shows the new starting value after a new game.",
      "The Intel screen's placeholder label (\"Intel\" in the middle of the screen) was removed now that the screen has real content, as was done for the other screens."
    ],
    files: [
      [
        "scripts/ui/awareness_display.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "AwarenessDisplay on the Intel screen; placeholder removed"
      ]
    ],
    tests: [
      "New test_awareness_display, 9 checks, all pass. The placeholder is gone and the display is hidden until Intel is opened. It then shows heading, 0.0%, bar and explanation from the opposition's statistic, and follows it at once (37.86 → 37.8%, 100 → full bar). A new game shows the starting value again, reading never changes the opposition, and it fits with its tooltip.",
      "Opposition tests, screen-switching and screen tests, header and checkpoint tests, and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country, click Intel: GLOBAL GOVERNMENT AWARENESS shows 0.0% (nothing raises it yet)."
    ],
    note: ""
  },
  {
    n: 222,
    date: "9 Dec 2026",
    title: "Awareness rises with the player's Exposure",
    changed: [
      "Every simulated hour the opposition's awareness rises by Exposure × awareness_per_exposure_point × Government awareness growth. awareness_per_exposure_point is a new, provisional setting in config/opposition_config.tres: 0.002, so 50% Exposure adds 0.1 awareness an hour and the world becomes fully aware after about 42 simulated days at that Exposure.",
      "No Exposure, no rise; it stops at 100. Driven only by simulation ticks: pausing stops it and every speed gives the same result.",
      "The existing statistic Government awareness growth (awareness_growth) now applies, so gameplay respects its modifiers (permanent rule). Synthetic Consciousness's +10% now really speeds awareness up. In the stat registry it is read by the Opposition, so AI Lab no longer marks it \"not active yet\".",
      "The Intel screen's GLOBAL GOVERNMENT AWARENESS display (Step 221) now moves during play."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "edited (hourly awareness growth)"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "awareness_per_exposure_point"
      ],
      [
        "config/opposition_config.tres",
        "awareness_per_exposure_point = 0.002"
      ],
      [
        "data/rules/stat_registry.json",
        "awareness_growth read by Opposition"
      ]
    ],
    tests: [
      "New test_awareness_growth, 12 checks, all pass. 0% Exposure: no rise. 50%: +0.1 in an hour, +1.0 in ten. 100%: +0.2 an hour. Paused: no change. 4× speed: exactly 5 hours' worth for 5 hours. +10% awareness growth: +0.22 an hour. It stops at 100, the Intel display shows 100.0%, and a new game restarts at 0.",
      "Updated older tests: the Checkpoint 3 list of tick listeners (the opposition), the number of statistics no system reads yet (16), and the processing-tree test (Synthetic Consciousness's awareness effect is now active). Phase 12, tree, tooltip, determinism and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country, set Exposure to 50 in DEBUG Resources, let the clock run and open Intel: GLOBAL GOVERNMENT AWARENESS climbs about 0.1% per simulated hour (2.4% per day). At 0% Exposure it stays put."
    ],
    note: ""
  },
  {
    n: 223,
    date: "9 Dec 2026",
    title: "Global Trace Progress meter, starting at zero",
    changed: [
      "The Intel screen has a GLOBAL TRACE PROGRESS meter under the awareness meter: the opposition's trace progress (\"Progress toward neutralizing the player\") as a percentage with one decimal, rounded down, with a red bar from 0 to 100% and a tooltip.",
      "It starts at zero (start_trace_progress = 0 in config/opposition_config.tres), and every new game starts it at zero again. Nothing raises it yet: awareness grows with Exposure, but trace progress stays at 0 until a later step drives it.",
      "Step 221's awareness display became a general opposition meter (scripts/ui/opposition_meter.gd: which statistic, heading, explanation and colour are settings). Both meters use it, and the awareness meter is unchanged."
    ],
    files: [
      [
        "scripts/ui/opposition_meter.gd",
        "renamed from awareness_display.gd and generalised"
      ],
      [
        "scenes/main.tscn",
        "TraceMeter on the Intel screen"
      ]
    ],
    tests: [
      "New test_trace_meter, 7 checks, all pass. It starts at 0 from the config, and the Intel screen shows GLOBAL TRACE PROGRESS 0.0% in red with its explanation. After a day at 50% Exposure it is still 0 while awareness rose. It follows the statistic (63.27 → 63.2%) separately from awareness, a new game resets it to 0, and it sits under the awareness meter inside the screen.",
      "The awareness tests (now using the renamed script), the opposition tests, screen switching and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country, click Intel: GLOBAL TRACE PROGRESS shows 0.0% under the awareness meter."
    ],
    note: ""
  },
  {
    n: 224,
    date: "9 Dec 2026",
    title: "Trace Progress starts rising above an awareness threshold",
    changed: [
      "Once government awareness exceeds a configurable threshold, trace progress rises every simulated hour. Two new provisional settings in config/opposition_config.tres: trace_awareness_threshold = 25 (%) and trace_progress_per_hour = 0.05 (renamed trace_base_rate at Step 225), so a full trace takes 2,000 hours (about 83 days) above the threshold.",
      "At or below the threshold it doesn't move. If awareness falls back below, trace progress stops where it is (it doesn't go down). It stops at 100. Awareness grows first each hour, so the hour awareness crosses the threshold is the hour tracing begins.",
      "Driven only by simulation ticks: pausing stops it and every speed gives the same result. The Intel screen's GLOBAL TRACE PROGRESS meter (Step 223) now moves once awareness passes 25%."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "edited (trace growth; is_tracing)"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "trace_awareness_threshold, trace_progress_per_hour"
      ],
      [
        "config/opposition_config.tres",
        "threshold 25, rate 0.05"
      ]
    ],
    tests: [
      "New test_trace_growth, 13 checks, all pass. Awareness 20% for two days: no trace. Exactly 25%: none. 25.1%: +0.05 in the first hour and +1.0 after 20. Falling back to 10% stops it without lowering it. Changing the threshold (5%) and the rate (0.5) in the config takes effect. Paused: no change; 4× speed: exactly 10 hours' worth. It stops at 100, starts in the same hour awareness crosses the threshold, and a new game resets it.",
      "The Phase 12 tests, determinism and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country and open Intel. Set Exposure high in DEBUG Resources and let the clock run at 4×: once GLOBAL GOVERNMENT AWARENESS passes 25%, GLOBAL TRACE PROGRESS starts to climb (about 1.2% per simulated day). Change the two values in config/opposition_config.tres to see them take effect."
    ],
    note: ""
  },
  {
    n: 225,
    date: "9 Dec 2026",
    title: "Configurable base rate for Trace Progress",
    changed: [
      "Step 224 had already made the trace rate configurable. This step names it as what it is: the base rate. The setting in config/opposition_config.tres is now trace_base_rate (0.05 trace points per simulated hour, provisional), replacing Step 224's trace_progress_per_hour with the same value and the same behaviour.",
      "New Opposition.get_trace_base_rate() reports it (never below 0, so trace never runs backwards). Trace progress rises by exactly the base rate each hour while awareness is above the threshold. Nothing modifies it yet; it is the starting point for anything that will."
    ],
    files: [
      [
        "scripts/simulation/opposition_config.gd",
        "trace_base_rate"
      ],
      [
        "config/opposition_config.tres",
        "trace_base_rate = 0.05"
      ],
      [
        "scripts/simulation/opposition.gd",
        "get_trace_base_rate()"
      ]
    ],
    tests: [
      "New test_trace_base_rate, 9 checks, all pass. The setting exists (0.05) and replaces the old name. Above the threshold, trace rises by exactly the base rate (10 h → +0.5), and rates 0, 0.2 and 1.25 give exactly ×4 over 4 hours. A negative rate counts as 0, and below the threshold the rate doesn't apply.",
      "The Step 224 test was updated for the new name. Phase 12 tests and the four permanent tests pass."
    ],
    verify: [
      "Open config/opposition_config.tres in the Inspector: Trace → Trace Base Rate 0.05. Change it and trace progress on the Intel screen rises at the new rate once awareness is above 25%."
    ],
    note: ""
  },
  {
    n: 226,
    date: "9 Dec 2026",
    title: "The opposition's separate Defense Budget resource",
    changed: [
      "Defense Budget (a statistic since Step 220) is now a working resource of the opposition's own: its research currency, completely separate from the player's Data, Compute and Energy.",
      "Opposition.spend_budget(amount, reason) is all or nothing: refused, with nothing changed, if there isn't enough, so the budget never goes below 0. Opposition.earn_budget(amount, reason) adds to it, with no upper limit. Negative or invalid amounts are refused both ways. Every change is announced with its reason (new signal budget_changed).",
      "It starts at 50 (start_defense_budget in config/opposition_config.tres) every new game and is saved with the other statistics. It has no income and nothing spends it yet; those come with later steps."
    ],
    files: [
      [
        "scripts/simulation/opposition_state.gd",
        "try_spend_budget, earn_budget"
      ],
      [
        "scripts/simulation/opposition.gd",
        "get_budget, spend_budget, earn_budget, budget_changed"
      ]
    ],
    tests: [
      "New test_defense_budget, 14 checks, all pass. The budget starts at 50 and belongs to the opposition, not the player. Spending 20 gives 30, announced with its reason. Spending 30.5 is refused with nothing changed, and spending exactly 30 reaches 0. Negative and invalid amounts are refused, earning 75 works, and there is no upper limit. Player spending never touches the budget and the opposition's never touches the player's resources. There is no income yet; it is saved with the state and a new game restores 50.",
      "Phase 12 tests and the four permanent tests pass."
    ],
    verify: [
      "Nothing shows it on screen yet. Its starting value is Defense Budget in config/opposition_config.tres (50), and the Output panel's \"Opposition: created OppositionState\" line lists it."
    ],
    note: ""
  },
  {
    n: 227,
    date: "9 Dec 2026",
    title: "The opposition receives Defense Budget every simulated day",
    changed: [
      "At the start of every simulated day (the first hour of each new day on the clock), the opposition receives Defense Budget, recorded as \"Daily defense budget\". New provisional setting in config/opposition_config.tres: defense_budget_per_day = 10.",
      "Only simulated days count: pausing stops it, and every speed pays exactly once per day. A negative amount counts as 0, so income never takes budget away. It arrives even when the budget is empty, and never touches the player's resources."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "receive_daily_budget, get_daily_budget"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "defense_budget_per_day"
      ],
      [
        "config/opposition_config.tres",
        "defense_budget_per_day = 10"
      ]
    ],
    tests: [
      "New test_daily_budget, 12 checks, all pass. Nothing during Day 1. At Day 2, Hour 00 the budget goes 50 → 60, recorded as Daily defense budget, and five more days add 50, once per day. Paused: no income; at 4× speed two days pay exactly twice. A changed config amount (25) takes effect, a negative one counts as 0, an empty budget still receives it, and a new game restores 50.",
      "The Step 226 test now expects this income. Phase 12, day-tick, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "Nothing shows the budget on screen yet. The amount is Defense budget → Defense Budget Per Day in config/opposition_config.tres (10)."
    ],
    note: ""
  },
  {
    n: 228,
    date: "9 Dec 2026",
    title: "Budget generation grows with the alert stage",
    changed: [
      "The opposition's daily Defense Budget now depends on its current alert stage: defense_budget_per_day × (1 + alert_stage × budget_bonus_per_alert_stage / 100). The higher the global emergency, the more it receives.",
      "New provisional setting budget_bonus_per_alert_stage = 25 (% per stage) in config/opposition_config.tres. Daily income by stage 0–5 is 10, 12.5, 15, 17.5, 20 and 22.5.",
      "The stage at the moment each day begins counts. A negative bonus counts as 0, so a stage never lowers income below the base. Nothing raises the alert stage yet, so in play the income is still 10 a day until a later step drives the stage."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "get_daily_budget uses the alert stage"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "budget_bonus_per_alert_stage"
      ],
      [
        "config/opposition_config.tres",
        "budget_bonus_per_alert_stage = 25"
      ]
    ],
    tests: [
      "New test_budget_alert, 8 checks, all pass. Daily income at stages 0–5 was exactly 10, 12.5, 15, 17.5, 20 and 22.5. +100% per stage at stage 3 gave 40, and a base of 5 gave 20. A negative bonus counted as 0. The stage when the day begins is the one used, and a new game is back to stage 0 and 10 a day.",
      "The Step 227 daily-income test, the other budget and opposition tests, and the four permanent tests pass."
    ],
    verify: [
      "Nothing shows the budget or the alert stage on screen yet. The bonus is Defense budget → Budget Bonus Per Alert Stage in config/opposition_config.tres (25)."
    ],
    note: ""
  },
  {
    n: 229,
    date: "9 Dec 2026",
    title: "Opposition research queue",
    changed: [
      "The opposition has a research queue: the ordered list of technology ids it intends to research, the first being the current one. It is part of OppositionState, so it is saved, loaded, copied and compared (order matters) with the statistics. A new game starts with an empty queue.",
      "Opposition.queue_research(id) adds to the end. Empty, invalid and already-queued ids are refused, with nothing changed. remove_research(id) removes from anywhere, keeping the order; clear_research_queue() empties it. get_research_queue() returns a copy and get_current_research() the front. Every change is announced (new signal research_queue_changed).",
      "Structure only: no opposition technologies exist yet and nothing researches the queue or advances research progress. Those come with later steps."
    ],
    files: [
      [
        "scripts/simulation/opposition_state.gd",
        "research_queue (saved with the state)"
      ],
      [
        "scripts/simulation/opposition.gd",
        "queue operations, research_queue_changed"
      ]
    ],
    tests: [
      "New test_research_queue, 13 checks, all pass. The queue starts empty. Three ids stay in order with the first current. Repeats, empty and invalid ids are refused without an announcement. Removing from the middle or the front keeps the order, and a missing id returns false. Reading gives a copy. The queue is saved, loaded, copied and compared, with order mattering. Clearing announces once. Two days pass without anything moving, and a new game empties it. (My own expected announcement count was off by one at first; corrected.)",
      "The Step 220 test now expects the queue in the saved state. All Phase 12 tests and the four permanent tests pass."
    ],
    verify: [
      "Nothing shows the queue on screen yet; the Output panel's \"Opposition: created OppositionState\" line now ends with research_queue: [ ]."
    ],
    note: ""
  },
  {
    n: 230,
    date: "9 Dec 2026",
    title: "Test opposition upgrade: trace rate +10%",
    changed: [
      "The opposition has its own upgrades, defined in the new data/opposition/upgrades.json with the same fields as the player's upgrades. The first is a test upgrade, \"Test: Improved Tracing\" (test_trace_rate): +10% trace rate (cost 20 Defense Budget, provisional, not charged yet).",
      "New statistic Trace rate (trace_rate) in the stat registry, read by the Opposition. Trace progress now rises by the trace rate: the base rate from Step 225 (0.05) combined with every modifier on it, by the usual formula. With the test upgrade, 0.05 becomes 0.055 per hour.",
      "An owned opposition upgrade registers its modifiers with the central modifier engine under opposition:<id>, once, never strengthened by the player's upgrade boost. Owned upgrades are saved with the opposition's state, and a new game removes them. The developer modifier inspector names them \"Opposition upgrade: <name>\".",
      "The opposition can't research or buy upgrades yet, so Opposition.grant_upgrade() / remove_upgrade() give and take them directly. That is how the test checks the effect."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "new (one test upgrade)"
      ],
      [
        "data/rules/stat_registry.json",
        "trace_rate"
      ],
      [
        "scripts/simulation/opposition.gd",
        "opposition upgrades; trace rate"
      ],
      [
        "scripts/simulation/opposition_state.gd",
        "owned_upgrades"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "opposition upgrades in the registered-stat check"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "opposition upgrade names"
      ]
    ],
    tests: [
      "New test_opposition_upgrade, 14 checks, all pass. The test upgrade loads cleanly with its +10% on the registered trace_rate. The rate is 0.05 without it and 0.055 with it. Ten hours of tracing gave +0.55 instead of +0.5. Granting twice doesn't double it, and the player's boost doesn't strengthen it. Unknown upgrades are refused. It is saved with the state and named in the inspector. Removing it restores 0.05 at once, and so does a new game.",
      "Updated older tests: the stat count (52) and the saved state (now including owned upgrades). All Phase 11 and Phase 12 tests and the four permanent tests pass."
    ],
    verify: [
      "Nothing in play gives the opposition upgrades yet. The test upgrade is in data/opposition/upgrades.json, and the Output panel shows \"Opposition: loaded 1 upgrade(s)\"."
    ],
    note: ""
  },
  {
    n: 231,
    date: "9 Dec 2026",
    title: "The opposition buys the upgrade when it can afford it",
    changed: [
      "Every simulated hour (after awareness and trace) the opposition buys every upgrade it doesn't own yet that it can afford with its Defense Budget and whose prerequisites it owns, in file order. With the test upgrade (cost 20) and a starting budget of 50, it buys it in the first hour of play: budget 50 → 30, trace rate 0.05 → 0.055.",
      "Each purchase is one transaction: the cost is spent all or nothing (refused, with nothing changed, if it's short even by 1), then the upgrade is granted and its effect applies at once. The spending is recorded as \"Opposition purchased <name>\". Each upgrade is bought only once.",
      "Only simulated hours count: nothing is bought before the game starts (while you choose a starting country) or while paused. Daily income arrives just after that hour's check, so a purchase it can newly afford happens one hour later.",
      "New Opposition functions: can_purchase(id), purchase_upgrade(id), auto_purchase(), and load_upgrade_entries() for tests. The opposition's purchases never touch the player's resources."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "automatic purchase"
      ]
    ],
    tests: [
      "New test_auto_purchase, 16 checks, all pass. Nothing is bought while paused. In the first hour it buys (50 → 30), the trace rate becomes 0.055, and it buys only once. With 5 budget it waits through Day 1 and Day 2 (15) and buys at Day 3, Hour 01 (25 → 5). It is all or nothing: 19 is refused, exactly 20 buys. Prerequisites are respected in file order (Base, then Advanced in the same hour; a 999-cost one waits), the player's resources aren't touched, and a new game starts with nothing owned. (My test first forgot that a new game doesn't reset the clock, and that fixture upgrades need a category; corrected.)",
      "Five older budget and trace tests check exact arithmetic, so they now start without opposition upgrades. All Phase 12 tests, determinism, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country and let one simulated hour pass, then open DEBUG Modifiers: \"Opposition upgrade: Test: Improved Tracing\" is listed under Trace rate (+10%)."
    ],
    note: ""
  },
  {
    n: 232,
    date: "9 Dec 2026",
    title: "Opposition research and completion on the Intel screen",
    changed: [
      "The Intel screen has an OPPOSITION RESEARCH meter under the trace meter. It shows the current research (the front of the opposition's research queue) by name (\"Current research: Test: Improved Tracing\", its id if it isn't one of the opposition's upgrades, or \"None\" when the queue is empty). Below that is the completion percentage, from its Research progress statistic, with a blue bar and the explanation \"Completion of the current technology.\"",
      "It reuses the opposition meter from Steps 221 and 223, which gained an optional current-research line; the awareness and trace meters are unchanged. Display only: it never changes the opposition.",
      "In play it shows None and 0.0% for now: the opposition buys its upgrade outright (Step 231), and nothing fills its research queue or advances research progress yet.",
      "Fixed along the way: reading the research queue before the opposition has its state (possible while the screen is being built) no longer errors."
    ],
    files: [
      [
        "scripts/ui/opposition_meter.gd",
        "optional current-research line"
      ],
      [
        "scenes/main.tscn",
        "ResearchMeter on the Intel screen"
      ],
      [
        "scripts/simulation/opposition.gd",
        "queue readers safe without a state"
      ]
    ],
    tests: [
      "New test_research_display, 9 checks, all pass. The meter starts at None and 0.0%, and shows the test upgrade's name, or a plain id, for the front of the queue. Completion follows research progress (42.96 → 42.9%). It is blue, the other meters have no research line, and it sits under the trace meter. An empty queue shows None, a new game resets it, and reading changes nothing.",
      "The screen-switch check found the missing-state error; with the fix it, the Phase 12 tests and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country, click Intel: OPPOSITION RESEARCH shows \"Current research: None\" and 0.0% under the trace meter."
    ],
    note: ""
  },
  {
    n: 233,
    date: "9 Dec 2026",
    title: "Opposition AI decision engine: scoring research",
    changed: [
      "New AI decision engine (scripts/simulation/opposition_decision_engine.gd) that scores the research available to the opposition: every opposition upgrade it doesn't own whose prerequisites it owns, affordable or not.",
      "It reads six game conditions fresh from the simulation, each from 0 to 1: the player's Exposure, global AI influence, government awareness, trace progress, alert stage (of the highest), and affordability (how much of the cost the Defense Budget covers now). Score = base + Σ (weight × condition).",
      "All rules are data. The conditions and defaults (base 0, affordability weight 10) are in the new data/opposition/decision_rules.json, and each upgrade's own \"ai_priority\" (base and weights) is in data/opposition/upgrades.json. A negative weight counts against a technology. Unknown conditions are reported and ignored.",
      "The test upgrade has base 10, awareness 20, trace progress 10 (plus the default affordability 10). It scores 20 at the start of a game and rises as awareness and trace progress grow.",
      "Opposition.get_available_research(), score_research(id) (score plus a breakdown of each condition's value, weight and points) and rank_research() (best first; equal scores keep file order). Scoring only: it doesn't yet decide what the opposition does, so the hourly purchase from Step 231 is unchanged."
    ],
    files: [
      [
        "scripts/simulation/opposition_decision_engine.gd",
        "new"
      ],
      [
        "data/opposition/decision_rules.json",
        "new"
      ],
      [
        "data/opposition/upgrades.json",
        "ai_priority on the test upgrade"
      ],
      [
        "scripts/simulation/opposition.gd",
        "available research, scoring, ranking"
      ]
    ],
    tests: [
      "New test_decision_engine, 17 checks, all pass. The rules and priorities load cleanly. The test upgrade scores 20 at the start and 27 at awareness 50%, trace 20% and half its cost in budget, with the breakdown read fresh. Scoring changes nothing. With five sample technologies: unknown conditions are reported, availability respects prerequisites but not cost, and the ranking changes with conditions (Exposure 80% puts Hunt first; alert stage 5 puts Pricey first). Owning Hunt unlocks Follow-up, defaults apply without a priority, and the real file gives one technology scoring 20.",
      "All Phase 12 tests, Checkpoint 3, the screen-switch check and the four permanent tests pass."
    ],
    verify: [
      "Nothing on screen changes yet. Press Play (F5): the Output panel shows \"Opposition: decision engine scores research on 6 condition(s)\". The rules are in data/opposition/decision_rules.json and the test upgrade's \"ai_priority\" in data/opposition/upgrades.json."
    ],
    note: ""
  },
  {
    n: 234,
    date: "9 Dec 2026",
    title: "The opposition selects its best affordable research",
    changed: [
      "Every simulated hour the opposition now selects the highest-scoring affordable research option (the first in the decision engine's ranking that its Defense Budget covers) and buys it. This replaces Step 231's \"buy everything affordable, in file order\".",
      "At most one purchase per hour. Equal scores keep file order. If the best-scoring option is too expensive, it takes the best one it can afford. If it can afford nothing, it buys nothing and saves up.",
      "Purchases stay all or nothing (Step 231). Selecting alone changes nothing. Each selection is announced with its score (research_selected), just before the purchase.",
      "New Opposition.select_research() returns the selected option with its score and breakdown, or nothing if none is affordable.",
      "With the real data (one test upgrade) nothing changes in play: it is still selected and bought in the first hour."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "select_research(); hourly purchase uses it"
      ]
    ],
    tests: [
      "New test_research_selection, 15 checks, all pass. Ranking Big 55, Mid 30, Cheap 15 with a budget of 50: it skips Big (too expensive) and selects Mid. Selecting changes nothing, and nothing is selected while paused. Hour 1 buys Mid (50 → 20), hour 2 buys Cheap (Big still too expensive), then nothing is affordable so nothing is spent. Conditions change the choice (Exposure 80% makes Hunt beat Steady). Equal scores keep file order, a locked option is never selected until unlocked, and the real file buys the test upgrade (score 20) in hour 1. (My test first unpaused the clock in its \"while paused\" check; corrected.)",
      "test_auto_purchase updated for one purchase per hour (Base in hour 1, Advanced in hour 2). All Phase 12 tests, determinism, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country and let one simulated hour pass. DEBUG Modifiers lists \"Opposition upgrade: Test: Improved Tracing\" under Trace rate, as before. Choosing between several options needs more opposition upgrades, which later steps add."
    ],
    note: ""
  },
  {
    n: 235,
    date: "9 Dec 2026",
    title: "Minimum research delay for the opposition",
    changed: [
      "After each purchase the opposition must wait a minimum research delay before it can purchase another technology, so it can never buy continuously, however much Defense Budget it has. It is a new setting, min_research_delay_hours, in config/opposition_config.tres: 24 simulated hours by default (provisional), so at most one technology a day; 0 means no delay.",
      "The countdown is part of the opposition's state: it goes down by one each simulated hour (before that hour's purchase check), is saved with the state, can't go below 0, and a new game starts at 0. Only simulated hours count, so pausing stops it and every speed gives the same.",
      "While it runs, nothing can be purchased or selected and nothing is spent. A purchase attempt is simply refused. A refused purchase (too expensive, say) never starts the delay; only a completed purchase does.",
      "New Opposition.get_research_delay() (hours left) and get_min_research_delay() (the setting)."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "the delay"
      ],
      [
        "scripts/simulation/opposition_state.gd",
        "research_delay_hours"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "min_research_delay_hours"
      ],
      [
        "config/opposition_config.tres",
        "min_research_delay_hours = 24"
      ]
    ],
    tests: [
      "New test_research_delay, 20 checks, all pass. With plenty of budget it buys A at Day 1, Hour 01 and the delay starts at 24. Nothing can be bought or selected, and a direct attempt is refused with nothing spent. It is still waiting 10 and 23 hours later, buys B exactly 24 hours later at Day 2, Hour 01, and C at Day 3, Hour 01. The delay stops at 0, doesn't count while paused, and is saved and restored. A too-expensive refusal starts no delay, a 3-hour setting gives purchases 3 hours apart, 0 gives one an hour, and a new game resets it. (My test first changed the setting without keeping hold of it, so Godot reloaded the file; corrected.)",
      "The Step 231 and 234 tests (purchase order hour by hour) now run with the delay set to 0, and the saved-state test includes the countdown. All Phase 12 tests, determinism, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "With one test upgrade nothing visible changes (it is still bought in the first hour). The setting is in the Inspector when you open config/opposition_config.tres, under Research: Min Research Delay Hours (24)."
    ],
    note: ""
  },
  {
    n: 236,
    date: "9 Dec 2026",
    title: "Six government alert stages from awareness thresholds",
    changed: [
      "The six government alert stages from your table are defined in the new data/opposition/alert_stages.json, each with a name, a configurable awareness threshold and its description: 0 Unaware (0%), 1 Anomaly (20%), 2 Investigation (40%), 3 Global emergency (60%), 4 Total mobilization (80%), 5 Final intervention (95%).",
      "Every simulated hour, right after awareness grows, the alert stage becomes the highest stage whose threshold awareness has reached. It follows awareness up and down. Each change is announced (alert_stage_changed) and printed, e.g. \"Opposition: alert stage 0 → 1 (Anomaly)\". A new game starts at the stage its starting awareness gives (0).",
      "Thresholds are checked when they load: they must start at 0 and rise, and there must be max_alert_stage + 1 stages (6). Otherwise the problems are reported and the stages aren't replaced.",
      "The stage already feeds the daily Defense Budget (Step 228: +25% per stage). What each stage unlocks (research beginning, regional bonuses, coalition powers, counter-AI abilities) is in the descriptions, for the steps that add those features.",
      "New Opposition.get_alert_stages(), alert_stage_for(awareness), get_alert_stage_name() and update_alert_stage()."
    ],
    files: [
      [
        "data/opposition/alert_stages.json",
        "new"
      ],
      [
        "scripts/simulation/opposition.gd",
        "alert stages"
      ]
    ],
    tests: [
      "New test_alert_stages, 17 checks, all pass. The six stages load cleanly with the table's names, thresholds and descriptions. Awareness maps to stages at and around each threshold (19.99 → 0, 20 → 1 … 95 → 5). It updates on the next simulated hour, not while paused, and announces each change once. Awareness grown by Exposure past 20% gives Anomaly in the same hour, 99% gives Final intervention, and it follows awareness back down. The stage feeds the daily budget. Non-rising thresholds, a stage 0 above 0 and the wrong number of stages are refused; other thresholds apply at once; a new game resets it.",
      "test_budget_alert now sets awareness instead of setting the stage directly, which the hourly update would overwrite. All Phase 12 tests, determinism, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5): the Output panel shows \"Opposition: loaded 6 alert stage(s)\". The stage isn't on screen yet. To see one change, raise Exposure (DEBUG Resources) and let time run: once awareness reaches 20%, Output prints \"Opposition: alert stage 0 → 1 (Anomaly)\". Thresholds are in data/opposition/alert_stages.json."
    ],
    note: ""
  },
  {
    n: 237,
    date: "9 Dec 2026",
    title: "Each alert stage has its own budget multiplier",
    changed: [
      "Each alert stage in data/opposition/alert_stages.json now has its own budget_multiplier, and the opposition's daily Defense Budget is defense_budget_per_day (10) × the current stage's multiplier.",
      "This replaces Step 228's single setting (+25% of the daily budget per stage, budget_bonus_per_alert_stage), which has been removed from the config. The default multipliers ×1, ×1.25, ×1.5, ×1.75, ×2, ×2.25 give exactly the same income as before (10, 12.5, 15, 17.5, 20, 22.5 a day), but each stage can now be tuned on its own, unevenly, or even below ×1.",
      "A multiplier left out counts as ×1. A negative or non-number multiplier is reported and the stages aren't replaced.",
      "New Opposition.get_budget_multiplier(stage) (the current stage's if left out)."
    ],
    files: [
      [
        "data/opposition/alert_stages.json",
        "budget_multiplier per stage"
      ],
      [
        "scripts/simulation/opposition.gd",
        "daily budget uses the stage's multiplier"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "budget_bonus_per_alert_stage removed"
      ],
      [
        "config/opposition_config.tres",
        "budget_bonus_per_alert_stage removed"
      ]
    ],
    tests: [
      "New test_stage_budget, 12 checks, all pass. Every stage in the file has its own multiplier, they load cleanly, and the old setting is gone. With uneven multipliers (0.5, 1, 3, 1.2, 4, 10), daily income follows each stage's own (5, 10, 30, 12, 40, 100), and ×0 gives no income. Left out means ×1, negative or non-number is refused, the real file gives 15 at stage 2 as before, and a new game resets to ×1 and 10 a day.",
      "test_budget_alert (Step 228) now checks the per-stage multipliers instead of the removed setting. All Phase 12 tests, determinism, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "Nothing changes in play with the default multipliers. They're in data/opposition/alert_stages.json (\"budget_multiplier\" on each stage); the Inspector for config/opposition_config.tres no longer shows Budget Bonus Per Alert Stage."
    ],
    note: ""
  },
  {
    n: 238,
    date: "9 Dec 2026",
    title: "Higher alert stages unlock opposition research",
    changed: [
      "Each opposition upgrade can now say which alert stage it needs: \"min_alert_stage\" (0–5, default 0) in data/opposition/upgrades.json. Until the world reaches that stage it isn't available research: it isn't scored, selected or purchasable. So higher stages unlock additional research.",
      "When the stage rises, everything it unlocks is announced (research_unlocked) and printed, e.g. \"Opposition: alert stage 2 unlocks research: …\"; jumping several stages at once unlocks them all together.",
      "If the stage falls again, upgrades already owned are kept, but locked ones can't be bought until it rises again. Stage and prerequisites both have to be met.",
      "The test upgrade needs stage 0, so nothing changes in play. A min_alert_stage outside 0–5, or not a whole number, is reported and treated as 0.",
      "New Opposition.get_required_alert_stage(id), is_research_unlocked(id) and get_research_unlocked_at(stage)."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "research gated by alert stage"
      ],
      [
        "data/opposition/upgrades.json",
        "min_alert_stage on the test upgrade (0)"
      ]
    ],
    tests: [
      "New test_stage_research, 16 checks, all pass. With six sample technologies needing stages 0–5, only the stage-0 one is available at the start, and locked ones aren't ranked, selected or purchasable (nothing spent). Awareness 45% (stage 2) unlocks two, announced together, and the best of them is bought that hour. Stage 5 unlocks the last three and the stage-5 one is bought. When the stage falls, owned upgrades stay but locked ones wait, and falling unlocks nothing new. A stage-unlocked technology still waits for its prerequisite. Invalid min_alert_stage values are reported, and the real file still buys the test upgrade in hour 1. (My test first forgot that the opposition buys the only remaining unlocked option in the same hour the stage falls; corrected.)",
      "All Phase 12 tests, determinism, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "Nothing changes in play yet (the only opposition upgrade needs stage 0). The field is \"min_alert_stage\" in data/opposition/upgrades.json; an upgrade with a higher stage prints \"Opposition: alert stage N unlocks research: …\" in Output when that stage is reached."
    ],
    note: ""
  },
  {
    n: 239,
    date: "9 Dec 2026",
    title: "Alert stage notification and warning sound",
    changed: [
      "Whenever the opposition advances an alert stage, a red-bordered banner appears below the resource bar (under where synergy notifications appear): \"⚠ ALERT STAGE 1: ANOMALY\" with the stage's description from data/opposition/alert_stages.json (\"Opposition research begins.\"). At the same time a short warning sound plays.",
      "The sound is generated in code, with no audio files: a fictional two-tone alarm, four alternating tones (880 Hz / 660 Hz) of 0.16 s each, 0.64 s in all. Its pitches, length, number of tones, volume (−8 dB) and an on/off switch are settings on the AlertStageToast node.",
      "A jump of several stages at once is one notification, for the stage reached. A falling stage isn't announced. Several advances in a row are queued and shown one after another, each with its sound.",
      "The banner stays 5 seconds and fades out. That is real time, since it's only a display; the simulation is unchanged."
    ],
    files: [
      [
        "scripts/ui/alert_stage_toast.gd",
        "new: notification and warning sound"
      ],
      [
        "scenes/main.tscn",
        "AlertStageToast"
      ]
    ],
    tests: [
      "New test_alert_notification, 14 checks, all pass. The banner is hidden at the start. The sound is generated (0.64 s, 16-bit mono, not silent). Stage 0 → 1 shows \"⚠ ALERT STAGE 1: ANOMALY\" with its description and plays the sound, in red below the synergy banner's place. A jump of 1 → 4 is one notification, and a fall plays nothing. Two advances in a row are queued, each with its own sound. It hides when dismissed and fades by itself. With the sound switched off the notification still shows, and the stage stays the simulation's.",
      "All Phase 12 tests, determinism, Checkpoint 3, the screen-switch check and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country, and raise Exposure with DEBUG Resources so awareness climbs; on 4× it reaches 20% sooner. When it does, the red ALERT STAGE 1: ANOMALY banner appears with the two-tone warning. The sound settings are on the AlertStageToast node in scenes/main.tscn."
    ],
    note: ""
  },
  {
    n: 240,
    date: "9 Dec 2026",
    title: "Opposition intel report on the Intel screen",
    changed: [
      "The Intel screen has a detailed OPPOSITION INTEL REPORT to the right of the three meters, in three sections:",
      "ALERT STAGE: the current stage's number, name and description, and the Defense Budget income it gives (e.g. ×1.5, 15 a day).",
      "OPPOSITION TECHNOLOGIES: every technology the opposition owns, with its effects (\"Test: Improved Tracing — Trace rate +10%\"), or \"None acquired yet.\"",
      "ACTIVE MODIFIERS ON OPPOSITION STATISTICS: for every statistic the opposition reads (from the stat registry: trace rate and government awareness growth), its base value and value now (\"Trace rate: 0.05 → 0.055 per hour\"), then each active modifier with its source. Sources include the opposition's own upgrades and the player's upgrades that affect it (\"+10% Upgrade: Synthetic Consciousness\"). Conditional modifiers whose condition isn't met aren't listed; with none it says \"No active modifiers.\"",
      "It updates whenever modifiers, opposition technologies, the alert stage or the game change, and when the Intel screen is shown. Display only; the text can be selected and scrolled."
    ],
    files: [
      [
        "scripts/ui/opposition_intel_report.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "IntelReport on the Intel screen"
      ]
    ],
    tests: [
      "New test_intel_report, 13 checks, all pass. The report sits on the Intel screen right of the meters, with its heading and three sections. At the start it shows stage 0 with its description and ×1 (10 a day), no technologies and no modifiers; its statistics come from the registry. After the test upgrade it lists the technology and \"Trace rate: 0.05 → 0.055 per hour\" with \"+10% Opposition upgrade: Test: Improved Tracing\". A player modifier on awareness growth is reported with its source. Stage 2 updates the section (×1.5, 15 a day), an unmet conditional modifier isn't listed, and removing everything or starting a new game resets it. Reading changes nothing. (My test first used a condition that was actually met; corrected.)",
      "All Phase 12 tests, the modifier inspector test, determinism, Checkpoint 3, the screen-switch check and the four permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country and click Intel: the report is to the right of the meters. After the first simulated hour it lists the opposition's test upgrade and its +10% on the trace rate. With Synthetic Consciousness bought, its +10% on awareness growth appears too."
    ],
    note: ""
  },
  {
    n: 241,
    date: "9 Dec 2026",
    title: "Hysteresis buffer for alert stages",
    changed: [
      "Alert stages no longer bounce between two stages when awareness hovers around a threshold. A stage is still reached exactly at its threshold, but it is only lost once awareness falls more than a hysteresis buffer below it. With the default 5 points, stage 1 (Anomaly) is reached at 20% and kept down to 15%; stage 5 is reached at 95% and kept down to 90%.",
      "The buffer is a new setting, alert_stage_hysteresis in config/opposition_config.tres (Alert stages group): 5 awareness points by default (provisional). 0 means no buffer; a negative value counts as 0.",
      "Rising is never delayed. A big fall drops through every stage it has fallen out of, and stops at the first stage whose buffer still holds. Fewer stage changes also means fewer alert notifications and warning sounds (Step 239).",
      "New Opposition.next_alert_stage(current, awareness) and get_alert_hysteresis()."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "hysteresis when the stage falls"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "alert_stage_hysteresis"
      ],
      [
        "config/opposition_config.tres",
        "alert_stage_hysteresis = 5"
      ]
    ],
    tests: [
      "New test_alert_hysteresis, 16 checks, all pass. Awareness hovering 19–21% (then down to 15%) reaches stage 1 at 20% and keeps it: one change, not a bounce. It is lost below 15% and announced once, and back up it returns only at 20%. Rising is immediate (40% → 2, 95% → 5). Stage 5 is kept to 90%, and 89.9% gives 4. A fall to 10% drops to 0, while a fall from 4 to 37% stops at 2. Buffer 0 follows awareness exactly, buffer 12 keeps stage 1 to 8%, a negative buffer counts as 0, and a new game starts at 0.",
      "All the alert-stage, budget, research and Intel tests of Phase 12, determinism, Checkpoint 3 and the four permanent tests pass."
    ],
    verify: [
      "The buffer is in the Inspector when you open config/opposition_config.tres, under Alert stages: Alert Stage Hysteresis (5). In play awareness only rises today, so the buffer matters once something lowers awareness."
    ],
    note: ""
  },
  {
    n: "C12",
    date: "9 Dec 2026",
    title: "The world fights back: two interconnected strategy games",
    changed: [
      "Checkpoint for Phase 12 so far (Steps 219–241), no new features: the full regression was run and a checkpoint test written. The opposition is no longer a countdown timer: it plays its own game on the same simulated world.",
      "Its economy: a Defense Budget earned every simulated day, multiplied by the current alert stage (×1 to ×2.25), spent all or nothing.",
      "Its research: technologies in a data file, scored by an AI decision engine against live game conditions (your Exposure, global AI influence, awareness, trace progress, alert stage, affordability). The best affordable one is bought, at most one a day, and higher alert stages unlock more.",
      "Its escalation: awareness grows with your Exposure through six alert stages (Unaware → Final intervention), with a hysteresis buffer, a warning banner and sound. Trace progress starts above 25% awareness, at a rate its technologies speed up.",
      "The Intel screen shows awareness, trace progress, opposition research and a detailed intel report. Your own upgrades feed into it (e.g. faster awareness growth) through the same modifier engine.",
      "Not yet built in Phase 12: regional modifiers and opposition abilities (from the Phase 12 overview), and what each alert stage unlocks beyond research (regional bonuses, coalition powers, counter-AI abilities).",
      "Fixed: six older tests. Five upgrade-tree tests now run without opposition upgrades, because the opposition buys its own from the first hour and they check that every effect is gone. The upgrade-format test now expects the opposition to share that format (Step 230). No game files changed."
    ],
    files: [
      [
        "(no game files changed)",
        "checkpoint test; six older tests updated"
      ]
    ],
    tests: [
      "Checkpoint 12 test, 16 checks, all pass on the first run, using six sample technologies needing stages 0–4.",
      "A quiet player (Exposure 0) for 10 days: awareness, stage and trace stay 0, but the opposition still earns budget and researches its stage-0 technologies, best first, never overspending.",
      "A loud player (Exposure 100) for 40 days: the stage escalates 0 → 1 → 2 → 3 → 4 → 5, each stage unlocks its research, all 6 technologies are bought (the Exposure-weighted one before the plain one), trace progress starts and speeds up, and income reaches 22.5 a day.",
      "With 1,000 budget it still buys exactly one technology a day. A +50% awareness-growth upgrade of yours gives exactly 1.5× the awareness. Identical runs end in identical states, nothing moves while paused, the whole state saves and restores, and a new game resets everything.",
      "Full regression, all 150 tests from Steps 1–241 plus the four permanent tests: 144 passed at once; the 6 described above failed, were updated, and now pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country and click Intel. After the first hour the intel report lists the opposition's test upgrade.",
      "Raise Exposure with DEBUG Resources and run at 4×. Awareness climbs; at 20% the ALERT STAGE 1: ANOMALY banner and warning sound appear and the report's alert stage and budget income update. Past 25% the trace meter starts rising."
    ],
    note: ""
  },
  {
    n: 242,
    date: "9 Dec 2026",
    title: "Global Anomaly Index (awareness generation +15%)",
    changed: [
      "Phase 13 begins: the opposition gets its own technology tree in data/opposition/upgrades.json. It replaces the Step 230 test upgrade (\"Test: Improved Tracing\"), which is removed from the game data; the tests keep their own copy of it.",
      "Global Anomaly Index (Detection branch, tier 1): awareness generation +15% (\"awareness_growth\" +15%). At Exposure 50, awareness grows 0.115 an hour instead of 0.1.",
      "Provisional tree values for this batch: cost 20, research 24 h, needs alert stage 1 (Anomaly), AI priority base 20, more attractive the higher your Exposure (+20 × Exposure).",
      "From now on the opposition researches nothing at stage 0 (Unaware): its first technologies need stage 1, matching the alert table (\"Stage 1: opposition research begins\")."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "the opposition's technology tree (replaces the test upgrade)"
      ]
    ],
    tests: [
      "test_opp_tech_242_246 (18 checks, all pass) tests each technology on its own: 242 → awareness 0.1 → 0.115 an hour, awareness growth ×1.15, gone again once removed."
    ],
    verify: [
      "Raise Exposure with DEBUG Resources. Once awareness reaches 20% (Anomaly), the Intel report shows the opposition researching it, and later lists it under OPPOSITION TECHNOLOGIES with Government awareness growth 1 → 1.15."
    ],
    note: ""
  },
  {
    n: 243,
    date: "9 Dec 2026",
    title: "Threat Classification (research speed +10%) and timed opposition research",
    changed: [
      "Opposition research now takes time, so research speed means something. Buying a technology pays its cost at once (all or nothing) and starts researching it. It goes to the front of the research queue, and the Intel screen's OPPOSITION RESEARCH meter fills from 0 to 100% over its research time (simulated hours). At 100% the technology is gained and its effects apply.",
      "One technology at a time. A research time of 0 still completes at once. The research in progress is saved with the opposition's state; a new game, or its technology disappearing from the data, cancels it.",
      "New statistic Opposition research speed (opposition_research_speed, ×1): a technology takes research_time ÷ speed hours. A change in speed applies from that hour on, and speed 0 stalls research.",
      "Threat Classification (Analysis branch, tier 1): opposition research speed +10%, so a 72 h technology takes 65.5 h. Cost 25, research 24 h, stage 1, priority base 18 + 10 × alert stage.",
      "The Intel report gained a RESEARCH section (\"Researching Counter-AI Prototype — 30% complete, about 46 h left\") and now refreshes every simulated hour while shown. Values show up to four decimals (trace rate 0.0575)."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "timed research, research speed"
      ],
      [
        "scripts/simulation/opposition_state.gd",
        "active_research"
      ],
      [
        "data/rules/stat_registry.json",
        "opposition_research_speed"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "RESEARCH section; hourly refresh"
      ]
    ],
    tests: [
      "New test_timed_research, 17 checks, all pass. Paying happens at the start (50 → 45) and the effect doesn't apply yet. Progress runs 10% an hour, 40% with 6 h left. Nothing else can be bought meanwhile. It completes after exactly 10 h and the effect applies, then the next one starts the same hour. +25% speed turns 10 h into 8 h, speed 0 stalls, speed restored resumes. It is saved with the state, doesn't move while paused, and is cancelled if its data disappears or a new game starts.",
      "test_opp_tech_242_246: 243 → speed ×1.1, a 72 h technology takes 65.45 h. test_intel_tech (8 checks): research line, meter and sources on the Intel screen."
    ],
    verify: [
      "Intel screen: while the opposition researches, OPPOSITION RESEARCH names the technology and fills up, and the report's RESEARCH line shows its % and hours left."
    ],
    note: ""
  },
  {
    n: 244,
    date: "9 Dec 2026",
    title: "International Task Force (trace rate +15%)",
    changed: [
      "International Task Force (Detection branch, tier 2, needs Global Anomaly Index): trace rate +15%, 0.05 → 0.0575 an hour. Cost 40, research 48 h, stage 2 (Investigation), priority base 10 + 20 × awareness + 20 × trace progress."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "International Task Force"
      ]
    ],
    tests: [
      "test_opp_tech_242_246: 244 → trace rate 0.0575."
    ],
    verify: [
      "Intel report: once researched, Trace rate 0.05 → 0.0575 per hour, +15% Opposition upgrade: International Task Force."
    ],
    note: ""
  },
  {
    n: 245,
    date: "9 Dec 2026",
    title: "Unified Intelligence (coalition unity +10)",
    changed: [
      "New statistic Coalition unity (coalition_unity) in the stat registry: the opposition's coalition unity (50 at the start) combined with every modifier on it, within 0–100 (Opposition.get_coalition_unity()).",
      "Unified Intelligence (Analysis branch, tier 2, needs Threat Classification): coalition unity +10 (50 → 60; never above 100). Cost 35, research 36 h, stage 2, priority base 12 + 15 × global AI influence.",
      "Nothing in the game reads coalition unity yet (it's the effectiveness of international cooperation in the Phase 12 table), so for now it shows only in the Intel report."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "coalition_unity"
      ],
      [
        "scripts/simulation/opposition.gd",
        "get_coalition_unity()"
      ],
      [
        "data/opposition/upgrades.json",
        "Unified Intelligence"
      ]
    ],
    tests: [
      "test_opp_tech_242_246: 245 → coalition unity 60 while the stored statistic stays 50; 95 + 10 is capped at 100."
    ],
    verify: [
      "Intel report: Coalition unity 50 → 60, +10 Opposition upgrade: Unified Intelligence."
    ],
    note: ""
  },
  {
    n: 246,
    date: "9 Dec 2026",
    title: "Counter-AI Prototype (player ability strength −5%)",
    changed: [
      "Counter-AI Prototype (Counter-AI branch, tier 3): player ability strength −5% (every ability's immediate effect ×0.95). Cost 60, research 72 h, stage 3 (Global emergency), priority base 15 + 15 × Exposure + 10 × trace progress.",
      "It needs International Task Force OR Unified Intelligence, so the two branches converge on it and the opposition can reach it through either.",
      "The player's own upgrade boost (positive effects) doesn't soften it: opposition modifiers are never boosted. Debug controls still bypass it, as for every gameplay modifier.",
      "The Intel report has a new section, OPPOSITION EFFECTS ON YOUR AI, listing the opposition's technologies that act on your AI (\"Ability strength −5% Opposition upgrade: Counter-AI Prototype\")."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "Counter-AI Prototype"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "OPPOSITION EFFECTS ON YOUR AI"
      ]
    ],
    tests: [
      "test_opp_tech_242_246: 246 → ability strength ×0.95, unchanged by the player's +100% boost. All effects are gone once removed, and the tree's branches, tiers, stages and OR prerequisite are as designed. Nothing is available at stage 0, only the tier-1 pair at stage 5, and Counter-AI is reachable through Analysis alone. In a 30-day game with a loud player, all five are researched one after another (Day 6 → Day 15), Counter-AI last.",
      "Older tests use their own copy of the retired test upgrade, and the registry count is now 54. All Phase 12 and 13 tests, Checkpoint 12, determinism, Checkpoint 3, the screen-switch check and the four permanent tests pass."
    ],
    verify: [
      "Once the opposition has researched it, the Intel report lists it under OPPOSITION EFFECTS ON YOUR AI and your abilities are 5% weaker."
    ],
    note: ""
  },
  {
    n: 247,
    date: "9 Dec 2026",
    title: "Adaptive Containment (AI influence growth −10%)",
    changed: [
      "Adaptive Containment (new Containment branch, tier 2, needs Global Anomaly Index): AI influence growth −10% (\"ai_growth\" ×0.9, which slows both growth and spread). Cost 45, research 48 h, stage 2, priority base 12 + 25 × global AI influence."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "Adaptive Containment"
      ]
    ],
    tests: [
      "test_opp_tech_247_251 (35 checks, all pass) tests each technology on its own: 247 → AI growth ×1 → ×0.9."
    ],
    verify: [
      "Once researched, the Intel report lists \"AI growth −10% Opposition upgrade: Adaptive Containment\" under OPPOSITION EFFECTS ON YOUR AI AND THE WORLD."
    ],
    note: ""
  },
  {
    n: 248,
    date: "9 Dec 2026",
    title: "Regional Quarantine: the opposition's first recurring capability",
    changed: [
      "New permanent rule: opposition research can unlock recurring capabilities, not just passive bonuses, reusing the existing cooldown, status-effect and modifier systems.",
      "Regional Quarantine (Containment, tier 3, needs Adaptive Containment; cost 70, research 72 h, stage 3) unlocks a recurring capability. Once researched, the opposition quarantines the fictional region with the highest average AI influence (regions from data/world/country_info.json) every 72 h. For 48 h, influence spreading into each of that region's countries is −40% (\"influence_received\").",
      "The quarantine is applied as temporary per-country modifiers through the Modifiers engine, which removes them by itself when they expire. It never stacks: a second activation while one is active is refused. The target region stays fixed while active.",
      "The terminal reports when it begins (\"Regional Quarantine begins: South America quarantined for 48 h (influence received −40%).\") and when it ends.",
      "The Intel report has a new OPPOSITION CAPABILITIES section: the active quarantine, its region, hours left, the modifier and every country it applies to, and the next activation. The technology list describes the capability.",
      "Interval, duration, target and strength are in the technology's \"capability\" in data/opposition/upgrades.json and are checked when it loads. Only simulated hours count (pausing stops it; every speed gives the same). The cooldown and active region are saved with the state; losing the technology or a new game ends it at once."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "recurring capabilities"
      ],
      [
        "scripts/simulation/opposition_state.gd",
        "capability cooldowns and active capabilities"
      ],
      [
        "data/opposition/upgrades.json",
        "Regional Quarantine and its capability"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "OPPOSITION CAPABILITIES"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "\"Opposition capability: …\" sources"
      ]
    ],
    tests: [
      "test_opp_tech_247_251 for 248: its settings come from the data file, and nothing happens before research. The most-influenced region (South America) is chosen and quarantined in the first hour, announced in the terminal. Each of its countries gets ×0.6, others ×1. A second activation is refused (no stacking). It counts 48 h left and 72 h to the next, doesn't count while paused, and still has 1 h left after 47 h. It expires by itself at 48 h, announced, waits until exactly 72 h after the first, then quarantines again (Day 4, Hour 01). The target stays fixed while active, the state is saved, and losing the technology or a new game ends it.",
      "test_intel_capability: the report shows the active quarantine, region, hours left, modifier, countries and next activation."
    ],
    verify: [
      "Give South America some AI influence, research Regional Quarantine (or grant it), and the terminal announces the quarantine. The Intel report's OPPOSITION CAPABILITIES section shows it counting down."
    ],
    note: ""
  },
  {
    n: 249,
    date: "9 Dec 2026",
    title: "Emergency Reserves (generic sector recovery +15%)",
    changed: [
      "Emergency Reserves (new Recovery branch, tier 1; cost 30, research 36 h, stage 2, priority base 12 + 10 × alert stage): every sector's recovery in every country +15% (\"world_recovery\" ×1.15)."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "Emergency Reserves"
      ]
    ],
    tests: [
      "test_opp_tech_247_251: 249 → world recovery ×1 → ×1.15."
    ],
    verify: [
      "Intel report: World recovery +15% Opposition upgrade: Emergency Reserves."
    ],
    note: ""
  },
  {
    n: 250,
    date: "9 Dec 2026",
    title: "Analog Continuity (offline resilience +15)",
    changed: [
      "New permanent rule: never substitute one gameplay statistic for another because its intended system isn't built yet.",
      "Analog Continuity (Recovery, tier 2, needs Emergency Reserves; cost 40, research 48 h, stage 2) raises every country's offline resilience attribute by 15, capped at 100. It is a new registry statistic, \"offline_resilience\", applied through the modifier manager; the +15 is a provisional value set in data/opposition/upgrades.json.",
      "The increase works at once: the country information panel shows offline resilience with the +15 and drops back when the technology is gone; the stored attribute is unchanged. Sector resilience is not touched.",
      "Its gameplay effects stay pending: the statistic is listed as pending \"Phase 14: Global Stability and Crisis Engine\" (shown as \"not active yet\" in the inspector and the Intel report)."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "offline_resilience (pending Phase 14)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "get_effective_attribute()"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "shows attributes with their modifiers"
      ],
      [
        "data/opposition/upgrades.json",
        "Analog Continuity"
      ]
    ],
    tests: [
      "test_opp_tech_247_251 for 250: +15 in all 59 countries with the stored value unchanged, capped at 100 (95 → 100). No duplicate application from granting twice or removing and regaining, and the value is configurable (25 → +25). Pending Phase 14, sector resilience untouched. test_intel_capability: the country panel shows the +15 and drops back when it is removed."
    ],
    verify: [
      "Select a country after the opposition researches Analog Continuity: its Offline resilience row is 15 higher (at most 100)."
    ],
    note: ""
  },
  {
    n: 251,
    date: "9 Dec 2026",
    title: "Restoration Initiative (recovery effectiveness +20%)",
    changed: [
      "The opposition's Recovery efficiency statistic (Phase 12, \"ability to restore affected sectors\", 50 at the start) now does its job. Every sector's recovery is multiplied by recovery efficiency ÷ 50: ×1 at the start, so nothing changes until something raises or lowers it. The reference 50 is recovery_efficiency_reference in config/opposition_config.tres.",
      "Restoration Initiative (Recovery, tier 2, needs Emergency Reserves; cost 50, research 60 h, stage 3): recovery efficiency +20% (50 → 60), so sector recovery ×1.2. With Emergency Reserves too: ×1.15 × 1.2 = ×1.38.",
      "Recovery efficiency is a new registry statistic (\"recovery_efficiency\", read by the Opposition and WorldState) and appears in the Intel report's opposition statistics."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "recovery_efficiency"
      ],
      [
        "scripts/simulation/opposition.gd",
        "get_recovery_efficiency(), get_recovery_factor()"
      ],
      [
        "scripts/simulation/world_state.gd",
        "recovery × the opposition's recovery factor"
      ],
      [
        "scripts/simulation/opposition_config.gd",
        "recovery_efficiency_reference"
      ],
      [
        "config/opposition_config.tres",
        "recovery_efficiency_reference = 50"
      ],
      [
        "data/opposition/upgrades.json",
        "Restoration Initiative"
      ]
    ],
    tests: [
      "test_opp_tech_247_251: recovery efficiency 50 → 60, recovery ×1.2; ×1.38 with Emergency Reserves; efficiency 25 → ×0.6. The tree: Containment (247 → 248) branches off Detection, and Recovery (249 → 250 / 251) is new. The Phase 12 and 13 tests pass, with two updated for the bigger tree (the Step 243 Intel test now uses only the batch-1 technologies; the report test includes recovery efficiency). Also passing: the attribute panel, influence growth, infrastructure, ability, stat-limit, temporary-modifier and sector-recovery tests, Checkpoints 3 and 4, determinism, the screen-switch check and the four permanent tests."
    ],
    verify: [
      "Intel report: Recovery efficiency 50 → 60, +20% Opposition upgrade: Restoration Initiative."
    ],
    note: ""
  },
  {
    n: 252,
    date: "9 Dec 2026",
    title: "Distributed Governance (stability loss ×0.8)",
    changed: [
      "New permanent rule: damage mitigation and recovery enhancement stay separate mechanics. Emergency Reserves = faster sector recovery, Analog Continuity = offline resilience, Restoration Initiative = recovery effectiveness, Distributed Governance = reduced stability loss; their combined effect is tuned in Phase 21.",
      "New statistic Stability loss (stability_loss, ×1): a multiplier on all hourly stability loss. It is applied once, after the total drain from every source (abilities, world events, world meters) has been added up, through a new WorldState.apply_stability_loss(). Every future stability system (Phase 14) must lower stability through that function, so the multiplier is never applied twice.",
      "Stability gains are never reduced, and sector Health, Resilience and recovery aren't touched.",
      "Distributed Governance (Recovery capstone, tier 3, needs Analog Continuity or Restoration Initiative; cost 60, research 60 h, stage 3): stability loss −20% (×0.8). The value is in data/opposition/upgrades.json. Shown in the Intel report and the developer modifier inspector."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "stability_loss"
      ],
      [
        "scripts/simulation/world_state.gd",
        "apply_stability_loss(), get_stability_loss_factor()"
      ],
      [
        "data/opposition/upgrades.json",
        "Distributed Governance"
      ]
    ],
    tests: [
      "test_opp_tech_252_256 (36 checks, all pass): a 1-point hourly drain costs 1 stability, then 0.8 with the technology. Drain +50% is totalled first, then ×0.8 once (1.2). A 10-point total loss lands as 8. Gains are untouched (40 + 5 = 45), sector Health, Resilience and recovery unchanged, and the inspector shows \"−20% Opposition upgrade: Distributed Governance\"."
    ],
    verify: [
      "Intel report: Stability loss −20% Opposition upgrade: Distributed Governance, under OPPOSITION EFFECTS ON YOUR AI AND THE WORLD."
    ],
    note: ""
  },
  {
    n: 253,
    date: "9 Dec 2026",
    title: "Crisis Research Grant (Defense Budget income +20%)",
    changed: [
      "New statistic Defense Budget income (defense_budget_income, ×1), applied after the alert stage's budget multiplier. Crisis Research Grant (Analysis, tier 2, needs Threat Classification; cost 30, research 36 h, stage 2): +20%, so 10 → 12 a day at stage 0 and 15 → 18 at stage 2."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "defense_budget_income"
      ],
      [
        "scripts/simulation/opposition.gd",
        "daily budget × income"
      ],
      [
        "data/opposition/upgrades.json",
        "Crisis Research Grant"
      ]
    ],
    tests: [
      "test_opp_tech_252_256: 12 a day at stage 0 and 18 at stage 2, and +12 actually arrives at the start of the next day."
    ],
    verify: [
      "Intel report: \"Defense Budget income ×1 (12 a day)\" and Defense Budget income 1 → 1.2."
    ],
    note: ""
  },
  {
    n: 254,
    date: "9 Dec 2026",
    title: "Defensive Learning, and sector adaptation completed",
    changed: [
      "Audit of Steps 137–138: Sector Adaptation already existed. Each sector builds Adaptation (0–100) to a status effect that hits it repeatedly (+10 per repeat) and loses 0.5 an hour while left alone. But it never weakened anything (\"in this step Adaptation only rises\"). The opposition's own Adaptation statistic (Phase 12) was also unused. No second system was made; the existing one is completed.",
      "Completed: a sector's Adaptation to an effect now weakens that effect's harm on it, both its negative Health per hour and its recovery penalties. Each point weakens it by adaptation_penalty_per_point (0.5%), at most adaptation_max_penalty (50%). Both are new per-sector settings in data/world/sectors.json. One repeat (Adaptation 10) → −5%; Adaptation 100 → −50%. The first placement is never weakened, and the decay from Step 138 makes it fade again.",
      "The opposition's Adaptation statistic (new registry statistic \"adaptation\", 0 at the start) now sets how fast sectors adapt: each repeat adds adaptation_per_repeat × (1 + adaptation/100).",
      "Defensive Learning (Counter-AI, tier 4, needs Counter-AI Prototype; cost 70, research 72 h, stage 3): adaptation +20 through the modifier manager, so 12 per repeat instead of 10 (−6% after one repeat). Because it adds 20 rather than multiplying the 0 starting value, it has a real effect from the start.",
      "Shown in the ability tooltip (\"Adapted: Power has met Decay Field before (Adaptation 12 → 24): its harm −12%\"), in the Intel report (\"Adaptation 0 → 20 … sectors adapt to repeated status effects ×1.2 as fast\"), and in the developer modifier inspector."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "adaptation weakens repeated effects; gain uses the opposition's adaptation; preview_adaptation()"
      ],
      [
        "data/world/sectors.json",
        "adaptation_penalty_per_point, adaptation_max_penalty"
      ],
      [
        "data/rules/stat_registry.json",
        "adaptation"
      ],
      [
        "scripts/simulation/opposition.gd",
        "get_adaptation()"
      ],
      [
        "scripts/ui/ability_button.gd",
        "adaptation line in the tooltip"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "adaptation explanation"
      ],
      [
        "data/opposition/upgrades.json",
        "Defensive Learning"
      ]
    ],
    tests: [
      "test_opp_tech_252_256 for 254. Decay Field's first placement does full harm (−1.6 after Resilience). One repeat gives Adaptation 10 and −5% (1.52). Many repeats give 100 and −50%, and a stronger per-point value still caps at 50%. Left alone it fades and the penalty with it, and a recovery penalty is weakened too. The opposition's adaptation starts at 0 (10 per repeat); Defensive Learning makes it 20 (12 per repeat, −6%). Another +10 stacks (30 → 13), and the player's boost doesn't strengthen it. The inspector and tooltip text are checked, and a new game resets it."
    ],
    verify: [
      "Use an ability that places a status effect (e.g. Decay Field) on the same sector twice: the second time its tooltip shows \"Adapted: … its harm −5%\"."
    ],
    note: ""
  },
  {
    n: 255,
    date: "9 Dec 2026",
    title: "Coalition Supercomputer (research speed +25%)",
    changed: [
      "Coalition Supercomputer (Analysis, tier 3, needs Unified Intelligence AND Crisis Research Grant; cost 90, research 96 h, stage 3): opposition research speed +25%. With Threat Classification the percentages add up: ×1.35."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "Coalition Supercomputer"
      ]
    ],
    tests: [
      "test_opp_tech_252_256: ×1.25 alone, ×1.35 with Threat Classification."
    ],
    verify: [
      "Intel report: Opposition research speed 1 → 1.25."
    ],
    note: ""
  },
  {
    n: 256,
    date: "9 Dec 2026",
    title: "Counter-Intelligence Core (player Compute capacity −10%)",
    changed: [
      "Counter-Intelligence Core (Counter-AI, tier 4, needs Counter-AI Prototype AND Coalition Supercomputer, so both branches; cost 100, research 96 h, stage 4): your max Compute −10% (100 → 90). Compute above the new maximum comes down with it. It adds to your own max-Compute bonuses: +30% − 10% = +20%."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "Counter-Intelligence Core"
      ]
    ],
    tests: [
      "test_opp_tech_252_256: max Compute 100 → 90 with Compute kept within it, 120 with a +30% of yours, back to 100 once removed. Tree: the Recovery capstone, Analysis grows (253 → 255), Counter-AI deepens (254; 256 needs both branches). test_intel_batch3 (3 checks): the Intel report shows all four. Related regression (about 65 tests covering adaptation, status effects, stability, recovery, max Compute and every Phase 12–13 test): four older tests updated for the completed adaptation. test_adaptation now expects Adaptation 100 to halve the harm (50.1 instead of 49.7). The Power and Water sector tests list the two new settings. test_status_effects and the rest of the Water test check effect arithmetic, so they switch the adaptation penalty off. Everything else passed at once; Checkpoint 3, determinism, the screen-switch check and the four permanent tests pass."
    ],
    verify: [
      "Once the opposition has it, the resource bar shows Compute out of 90 instead of 100."
    ],
    note: ""
  },
  {
    n: 257,
    date: "9 Dec 2026",
    title: "Digital Sanctuary: a recurring protected region",
    changed: [
      "Digital Sanctuary (Containment, tier 4, needs Regional Quarantine; cost 90, research 96 h, stage 4) is a recurring defensive capability on the existing capability engine (Step 248). Every 120 h it protects the fictional region whose infrastructure is most damaged on average. For 48 h your abilities used on that region's countries are 50% weaker: damage, Stress and influence gain. If no region is damaged it waits.",
      "The protection is a new per-country statistic, Incoming ability strength (incoming_ability_strength), applied as temporary modifiers through the modifier manager. They are removed automatically when they expire, and it never stacks. Abilities now use their strength × the target country's incoming strength (global abilities are unaffected).",
      "The terminal reports when protection begins (\"Digital Sanctuary begins: East Asia protected for 48 h (incoming ability strength −50%).\") and when it ends. The Intel report shows the protected region, hours left, the modifier and every protected country. Interval, duration, target and strength are in data/opposition/upgrades.json. The capability engine also gained a configurable \"verb\" for its messages (quarantined / protected)."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "Digital Sanctuary"
      ],
      [
        "data/rules/stat_registry.json",
        "incoming_ability_strength"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "get_strength_factor_for(country)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "tooltip strength per target country"
      ],
      [
        "scripts/simulation/opposition.gd",
        "most_damaged_region target"
      ]
    ],
    tests: [
      "test_opp_tech_257_261 (48 checks, all pass) for 257: values from the data file, waiting while nothing is damaged, the most damaged region found. Activation is announced, abilities there ×0.5 and elsewhere ×1, and a second activation is refused. It still has 1 h left at 47 h and expires at 48 h (modifiers removed, announced), then activates again exactly 120 h after the first. Losing it removes the protection at once. A fully recovered region correctly gets no protection."
    ],
    verify: [
      "When a region is badly damaged, the terminal announces Digital Sanctuary and the Intel report shows it; your ability tooltips there show strength ×0.5."
    ],
    note: ""
  },
  {
    n: 258,
    date: "9 Dec 2026",
    title: "Global Recovery Protocol (general recovery ×1.2)",
    changed: [
      "New statistic General recovery (general_recovery, ×1), separate from Emergency Reserves' sector-specific world_recovery. It is applied once per recovery calculation, on top of every other recovery modifier, through WorldState.get_general_recovery_factor(). Sector recovery uses it now. Phase 14's world stability recovery is registered as a pending dependency to use it (data/rules/pending_dependencies.json). It never touches the player's resource regeneration or AI Integrity recovery.",
      "Global Recovery Protocol (Recovery, tier 4, needs Distributed Governance; cost 100, research 120 h, stage 4): general recovery ×1.2, configurable in data/opposition/upgrades.json. With Emergency Reserves: ×1.15 × 1.2 = ×1.38.",
      "New data/rules/pending_dependencies.json: one place listing what later phases must connect to. It covers offline resilience and apply_stability_loss (Phase 14), general recovery (Phase 14), opposition resistance (player counter-opposition abilities), and the endgame countdown signal (Phases 17 and 18)."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "general_recovery"
      ],
      [
        "scripts/simulation/world_state.gd",
        "get_general_recovery_factor()"
      ],
      [
        "data/rules/pending_dependencies.json",
        "new"
      ],
      [
        "data/opposition/upgrades.json",
        "Global Recovery Protocol"
      ]
    ],
    tests: [
      "test_opp_tech_257_261 for 258: ×1.2 alone, Emergency Reserves' own statistic stays ×1.15, together ×1.38. A sector's 0.5 an hour becomes 0.6 (applied once). AI Integrity recovery and resource regeneration are unchanged, and the inspector shows \"×1.2 Opposition upgrade: Global Recovery Protocol\"."
    ],
    verify: [
      "Intel report: General recovery ×1.2 Opposition upgrade: Global Recovery Protocol."
    ],
    note: ""
  },
  {
    n: 259,
    date: "9 Dec 2026",
    title: "Aegis Network (opposition resistance +20%)",
    changed: [
      "New statistic Opposition resistance (opposition_resistance, %, 0 at the start), separate from Sector Resilience, Offline Resilience and recovery effectiveness. Aegis Network (Counter-AI, tier 5, needs Defensive Learning; cost 110, research 120 h, stage 4) adds +20% through the modifier manager; the value is in data/opposition/upgrades.json.",
      "Its effect (weakening the player's trace suppression and trace-meter debuffs on the opposition) stays pending until those player abilities are built. That is listed in the stat registry and pending_dependencies.json. Shown in the Intel report (\"Opposition resistance 0 → 20 (not active yet; pending: …)\") and the developer modifier inspector. No sector defenses are changed."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "opposition_resistance (pending)"
      ],
      [
        "scripts/simulation/stat_registry.gd",
        "keeps an optional owner field"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "pending statistics owned by the opposition"
      ],
      [
        "data/opposition/upgrades.json",
        "Aegis Network"
      ]
    ],
    tests: [
      "test_opp_tech_257_261 for 259: 0 → 20, pending with its listed system, sector Resilience, offline resilience and recovery untouched, inspector line checked."
    ],
    verify: [
      "Intel report: Opposition resistance 0 → 20 (not active yet; …), +20 Opposition upgrade: Aegis Network."
    ],
    note: ""
  },
  {
    n: 260,
    date: "9 Dec 2026",
    title: "Nemesis AI: recurring Nemesis Intrusion on your AI",
    changed: [
      "Nemesis AI (Counter-AI, tier 5, needs Counter-Intelligence Core AND Defensive Learning; cost 150, research 168 h, stage 5) is a recurring capability using the existing AI status-effect system. Every 96 h it places Nemesis Intrusion on your AI for 24 h: −1 AI Integrity per hour. Nemesis Intrusion is a new negative AI status effect in data/abilities/ai_status_effects.json.",
      "Memory Purge can remove it, and the drain stops at once. Adaptive Architecture's −15% counter-AI debuff duration now takes effect: 24 h × 0.85 → 20 h. The counter_ai_debuff_duration statistic is read for the first time.",
      "It never stacks: it isn't placed again, and its timer isn't restarted, while it is on the AI. The terminal reports when it begins, expires or is removed. The AI Integrity tooltip in the resource bar shows the drain and time left, and the Intel report shows it under OPPOSITION CAPABILITIES. Interval, duration and drain are in the data files; only simulated hours count.",
      "No defeat when Integrity reaches 0 (that belongs to Phase 18): Integrity simply stays at 0."
    ],
    files: [
      [
        "data/abilities/ai_status_effects.json",
        "Nemesis Intrusion"
      ],
      [
        "scripts/simulation/opposition.gd",
        "player_ai capability target; counter-AI duration"
      ],
      [
        "data/rules/stat_registry.json",
        "counter_ai_debuff_duration now read"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "Integrity drain in the AI Integrity tooltip"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "Nemesis status"
      ],
      [
        "data/opposition/upgrades.json",
        "Nemesis AI"
      ]
    ],
    tests: [
      "test_opp_tech_257_261 for 260: data values (96 h, 24 h, −1 per hour, negative). Activation is announced and drains +1 an hour, costing 5 more Integrity over 5 h. No stacking: the timer isn't restarted. It expires after 24 h (drain stops, announced) and activates again exactly 96 h after the first. Memory Purge removes it (drain stops, announced as removed), and Adaptive Architecture makes it 20 h. Integrity stops at 0 with no defeat, it doesn't count down while paused, the Integrity tooltip line is checked, and a new game clears it."
    ],
    verify: [
      "Once the opposition has Nemesis AI, the terminal announces Nemesis Intrusion and hovering AI Integrity shows \"Nemesis Intrusion: −1 AI Integrity per hour, … h left (Memory Purge can remove it)\". Using Memory Purge removes it."
    ],
    note: ""
  },
  {
    n: 261,
    date: "9 Dec 2026",
    title: "Final Intervention: the endgame countdown",
    changed: [
      "New permanent rule: only the centralized GameOutcomeManager may declare victory or defeat and end a campaign. Technologies, abilities and countdowns only signal that they have completed.",
      "Final Intervention (Endgame capstone, tier 6, needs Nemesis AI and Digital Sanctuary or Global Recovery Protocol; cost 200, research 168 h, stage 5) starts a 30-day (720 simulated hours, provisional) endgame countdown once researched. The duration is in data/opposition/upgrades.json.",
      "It counts only simulated hours (pause stops it; every speed gives the same). It starts once: losing and regaining the technology doesn't restart it. At 0 it emits its completion signal once (endgame_countdown_completed) and holds at 0. It doesn't end the game, stop the simulation or declare a winner.",
      "It is shown prominently, in red, at the top of the Intel report (\"⚠ FINAL INTERVENTION: 29 d 19 h REMAINING\"), and the terminal announces when it begins. The completion signal is listed as a pending dependency for Phases 17 and 18; Step 354 will extend this countdown rather than duplicate it."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "countdowns, endgame signals"
      ],
      [
        "scripts/simulation/opposition_state.gd",
        "countdowns"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "countdown at the top"
      ],
      [
        "data/opposition/upgrades.json",
        "Final Intervention"
      ]
    ],
    tests: [
      "test_opp_tech_257_261 for 261: 720 h when it starts, announced, 710 after 10 h, unchanged while paused. Losing and regaining doesn't restart it. At 0 it signals once, holds at 0 without signalling again, and the simulation keeps running 48 more hours. It is saved with the state, a 5 h setting completes after 5 h, and a new game clears it. The tree: Containment and Recovery top out (257, 258), Counter-AI's last two (259, 260), and the Endgame capstone converges.",
      "test_intel_batch4 (6 checks): the countdown first in the report, Sanctuary's region and countries, Nemesis's status and drain, the pending Aegis line, the technology descriptions, the AI Integrity tooltip. Related regression (89 tests on abilities, recovery, AI status effects, Integrity, the registry and every Phase 12–13 test): two older tests updated because counter-AI debuff duration is no longer \"not active yet\" (the integrity tree and synergy table); everything else passed at once. Checkpoint 3, determinism, the screen-switch check and the four permanent tests pass."
    ],
    verify: [
      "Once the opposition researches Final Intervention, the terminal announces it and the Intel report opens with the red ⚠ FINAL INTERVENTION countdown."
    ],
    note: ""
  },
  {
    n: 262,
    date: "9 Dec 2026",
    title: "Opposition abilities framework, and Trace Surge",
    changed: [
      "New permanent rule: the opposition operates under transparent, consistent rules, with no artificial resources and no bypassing its own restrictions.",
      "Opposition active abilities, defined in the new data/opposition/abilities.json. Each has a Defense Budget cost (the only opposition resource, shared with research), a cooldown, a minimum alert stage, technology prerequisites, optional conditions (tracing / researching / damaged sectors), an effect and an AI priority. All are provisional values for Phase 21.",
      "Using one is one transaction: every requirement is checked first, then the cost is spent all or nothing, then the effect applies and the cooldown starts. A failed use spends nothing and starts no cooldown, and it never spends more than it has. Every Defense Budget change now goes in the opposition's resource history (time, change, reason, balance; the latest 50, saved with its state).",
      "The decision engine now evaluates abilities as well as research. Once per simulated hour it scores the abilities it can use by the same game conditions and uses the best if its score reaches ability_threshold (20, in decision_rules.json). At most one per hour (abilities_per_hour, provisional); equal scores go in file order, so it is deterministic. It never spends Defense Budget set aside for queued research it hasn't paid for; money already spent on research in progress isn't reserved again.",
      "Decisions (research and abilities, with scores, used or not) and the latest budget changes appear in the developer modifier inspector. The Intel report has an OPPOSITION ABILITIES section listing each ability's cost and cooldown and whether it is ready, active (hours left), cooling down, or why it can't be used. Every use and every ending is announced in the terminal.",
      "Trace Surge (cost 25, cooldown 96 h, stage 2, only while tracing): trace rate +50% for 24 h. Priority base 10 + 20 × trace progress + 10 × awareness."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "new"
      ],
      [
        "data/opposition/decision_rules.json",
        "ability_threshold, abilities_per_hour"
      ],
      [
        "scripts/simulation/opposition.gd",
        "abilities, reserve, decision log, budget history"
      ],
      [
        "scripts/simulation/opposition_state.gd",
        "ability_cooldowns, budget_history"
      ],
      [
        "scripts/simulation/opposition_decision_engine.gd",
        "threshold settings"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "OPPOSITION ABILITIES"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "decisions, budget history, ability sources"
      ]
    ],
    tests: [
      "New test_opp_abilities_262_266 (36 checks, all pass). The data loads and the threshold is configurable. Requirements say why (stage, tracing, technology). A direct use spends 25 at once, starts its 96 h cooldown, raises the trace rate to 0.075 for 24 h, and is announced and recorded in the history. During cooldown it is refused with nothing spent; when unaffordable it is refused with nothing spent and no cooldown. It ends after 24 h and the cooldown doesn't count while paused. With 40 reserved for queued research, 50 isn't enough to spend 25, but 65 is, and paid research isn't reserved twice. Decisions: Strong (25) is used, next hour Medium (22), then Weak (15 < 20) isn't used and is logged with its score. Two identical games make identical decisions, and equal scores go in file order."
    ],
    verify: [
      "Raise Exposure so awareness passes 40%. The terminal shows \"Opposition uses Trace Surge …\" and the Intel report's OPPOSITION ABILITIES section shows it active. DEBUG Modifiers lists OPPOSITION DECISIONS with scores."
    ],
    note: ""
  },
  {
    n: 263,
    date: "9 Dec 2026",
    title: "Emergency Repair",
    changed: [
      "Emergency Repair (cost 20, cooldown 48 h, stage 1, only when some sector is damaged): restores 15 Health to 5 randomly chosen damaged sectors anywhere in the world. The choice is seeded (world seed + hour), so the same game always repairs the same sectors. Priority base 15 + 10 × alert stage."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Emergency Repair"
      ]
    ],
    tests: [
      "test_opp_abilities_262_266: with 8 damaged sectors, exactly 5 get +15 (50 → 65) and the terminal reports \"5 damaged sectors repaired (+75 Health in all)\". It isn't usable when nothing is damaged."
    ],
    verify: [
      "Damage some sectors at alert stage 1+: the terminal reports Emergency Repair and those sectors' Health rises."
    ],
    note: ""
  },
  {
    n: 264,
    date: "9 Dec 2026",
    title: "Research Acceleration",
    changed: [
      "Research Acceleration (cost 30, cooldown 72 h, stage 2, needs Threat Classification, only while researching): completes 25% of the current research at once. If that reaches 100%, the technology is gained. Priority base 15 + 10 × alert stage."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Research Acceleration"
      ]
    ],
    tests: [
      "test_opp_abilities_262_266: refused when nothing is being researched. 10% → 35% with its announcement, and from 90% it finishes the technology."
    ],
    verify: [
      "The Intel research meter jumps 25% when the terminal reports Research Acceleration."
    ],
    note: ""
  },
  {
    n: 265,
    date: "9 Dec 2026",
    title: "Containment Wave",
    changed: [
      "Containment Wave (cost 35, cooldown 120 h, stage 2, needs Global Anomaly Index): AI influence growth −25% for 24 h, a temporary world-wide modifier removed automatically. Priority base 5 + 30 × global AI influence: the more of the world you hold, the more it wants to use it."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Containment Wave"
      ]
    ],
    tests: [
      "test_opp_abilities_262_266: AI growth ×0.75 for 24 h."
    ],
    verify: [
      "Intel report: Containment Wave ACTIVE, and AI growth −25% under the opposition's effects."
    ],
    note: ""
  },
  {
    n: 266,
    date: "9 Dec 2026",
    title: "Resource Freeze",
    changed: [
      "Resource Freeze (cost 40, cooldown 120 h, stage 3, needs Unified Intelligence): your Data income −30% for 24 h (passive_data ×0.7, which scales both hourly Data incomes). Priority base 10 + 20 × your Exposure."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Resource Freeze"
      ]
    ],
    tests: [
      "test_opp_abilities_262_266: passive Data ×0.7 for 24 h, and the Data you actually earn in an hour is exactly 70% of normal while it lasts. A new game clears cooldowns, effects and the decision log. test_intel_abilities (5 checks): the report lists every ability with its status, and the inspector shows decisions with scores, the budget history and \"Opposition ability: Trace Surge\" as a source. Related regression (47 tests touching the opposition, Defense Budget, trace or the inspector, plus Checkpoint 12): four older tests updated because opposition abilities now act during them. test_intel_report, test_intel_tech and test_opposition_upgrade now run without opposition abilities, since they test research and modifiers on their own. test_modifier_inspector checks the first row, because the opposition rows follow it. Everything else passed at once; Checkpoints 3 and 12, determinism, the screen-switch check and the four permanent tests pass."
    ],
    verify: [
      "While Resource Freeze is active your Data rises 30% slower; the terminal announces when it starts and ends."
    ],
    note: ""
  },
  {
    n: 267,
    date: "9 Dec 2026",
    title: "Compute Interference",
    changed: [
      "Compute Interference (cost 45, cooldown 120 h, stage 4, needs Counter-Intelligence Core): your max Compute −20% for 24 h, a temporary modifier through the existing modifier system. Current Compute is clamped to the reduced maximum when it activates. When it ends the maximum returns but Compute isn't refilled. Compute regeneration is unchanged.",
      "It adds to your own max Compute upgrades (+30% − 10% − 20% = 100). Compute Exhaustion is checked against the current effective maximum.",
      "A timed ability can no longer be used while its own effect is active (no stacking). The Compute tooltip in the resource bar shows \"Compute Interference: max Compute −20%, N h left\", and the Intel report shows it as ACTIVE."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Compute Interference"
      ],
      [
        "scripts/simulation/opposition.gd",
        "no stacking for timed abilities"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "Compute tooltip"
      ]
    ],
    tests: [
      "test_opp_abilities_267_271 (32 checks, all pass) for 267. It needs the Core. With your +30% and the Core's −10%, max Compute is 120; Interference takes it to 100 and clamps Compute to 100. It is announced, lasts 24 h, appears in the Compute tooltip, and isn't usable again while active. Without your upgrade the maximum is 70, and Compute Exhaustion follows it (7.5 of 70 isn't exhausted, 6.5 is). After 24 h the maximum is back but Compute isn't refilled."
    ],
    verify: [
      "When the opposition uses it, hover Compute: the tooltip shows the reduction and hours left."
    ],
    note: ""
  },
  {
    n: 268,
    date: "9 Dec 2026",
    title: "Coalition Summit",
    changed: [
      "Coalition Summit (cost 30, cooldown 168 h, stage 2, needs Unified Intelligence): the opposition's coalition unity +5 permanently (at most 100), through a new \"opposition_stat\" ability effect. Coalition unity still has no gameplay effect of its own."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Coalition Summit"
      ],
      [
        "scripts/simulation/opposition.gd",
        "opposition_stat effect"
      ]
    ],
    tests: [
      "test_opp_abilities_267_271: 50 → 55, announced, and 98 + 5 is capped at 100."
    ],
    verify: [
      "Intel report: Coalition unity rises by 5 when the terminal reports a Coalition Summit."
    ],
    note: ""
  },
  {
    n: 269,
    date: "9 Dec 2026",
    title: "Adaptive Shield",
    changed: [
      "Adaptive Shield (cost 50, cooldown 168 h, stage 4, needs Aegis Network): opposition resistance +30% for 48 h, a temporary modifier that coexists with Aegis Network's permanent +20 (together 50) and can't stack with itself.",
      "Opposition resistance has no effect until your counter-opposition abilities exist, so the opposition never uses Adaptive Shield yet: it won't spend Defense Budget on an effect that does nothing. This is a general rule for any ability whose every modifier targets a pending statistic. It is listed in pending_dependencies.json, and the Intel report says why (\"no gameplay effect yet (pending: …)\")."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Adaptive Shield"
      ],
      [
        "scripts/simulation/opposition.gd",
        "no spending on pending-only effects"
      ],
      [
        "data/rules/pending_dependencies.json",
        "Adaptive Shield"
      ]
    ],
    tests: [
      "test_opp_abilities_267_271: never ranked or used, and a direct use is refused with nothing spent and no cooldown. It is listed as pending. Its effect gives 50 with Aegis for 48 h, can't stack, and returns to 20 afterwards."
    ],
    verify: [
      "Intel report: Adaptive Shield — no gameplay effect yet (pending: Player counter-opposition abilities …)."
    ],
    note: ""
  },
  {
    n: 270,
    date: "9 Dec 2026",
    title: "Nemesis Pulse",
    changed: [
      "Nemesis Pulse (cost 60, cooldown 72 h, stage 5, needs Nemesis AI): AI Integrity −10 at once through a new \"player_resource\" ability effect. It never goes below 0 and causes no defeat (Phase 18)."
    ],
    files: [
      [
        "data/opposition/abilities.json",
        "Nemesis Pulse"
      ],
      [
        "scripts/simulation/opposition.gd",
        "player_resource effect"
      ]
    ],
    tests: [
      "test_opp_abilities_267_271: 80 → 70, announced; from 4 it stops at 0 and nothing ends the game; cooldown 72 h."
    ],
    verify: [
      "Your AI Integrity drops by 10 when the terminal reports a Nemesis Pulse."
    ],
    note: ""
  },
  {
    n: 271,
    date: "9 Dec 2026",
    title: "Emergency Mobilization: amplifying the opposition's technologies",
    changed: [
      "New permanent rule: modifier amplification must never amplify itself or permanently alter the original modifier values.",
      "Emergency Mobilization (cost 80, cooldown 240 h, stage 4, needs Coalition Supercomputer): for 48 h every ordinary (additive percentage) modifier from the opposition's technologies is 25% stronger, its bonuses and its penalties on you alike. Trace rate +15% → +18.75%; your ability strength −5% → −6.25%; research speed +35% → +43.75%; budget income +20% → +25%.",
      "Flat values (offline resilience +15), special multipliers (general recovery ×1.2), costs, cooldowns and other abilities' effects are excluded.",
      "Built into the central modifier manager through a new statistic, Opposition technology amplification. The amplified values are calculated from the original registered values at every recalculation and never written back, so repeated recalculations can't compound them. Its own modifier is never amplified, it can't stack with itself, and normal values return automatically when it ends. The developer inspector and Intel report show the amplified value and factor, e.g. \"+18.75% (amplified ×1.25) Opposition upgrade: International Task Force\"."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "opposition technology amplification"
      ],
      [
        "data/rules/stat_registry.json",
        "opposition_tech_amplification"
      ],
      [
        "data/opposition/abilities.json",
        "Emergency Mobilization"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "\"(amplified ×1.25)\""
      ]
    ],
    tests: [
      "test_opp_abilities_267_271 for 271: before, the values are trace +15%, abilities −5%, income +20%, offline +15 (flat), general ×1.2 and speed +35%. During Mobilization the percentages are ×1.25 (trace 0.0594, abilities ×0.9375, income ×1.25, speed ×1.4375) while the flat and multiplier values are unchanged. The original values are untouched, five extra recalculations don't compound it, and it never amplifies itself (+25 stays 25) or Trace Surge's +50%. It is refused while active, the inspector shows the factor, normal values return after 48 h, and a new game has no amplification.",
      "test_intel_batchB (3 checks): the Intel report shows both abilities active with hours left, the amplified values, and why Adaptive Shield is never used. Full regression (all 163 tests, Steps 1–271, plus the four permanent tests), since this batch changed the central modifier engine: only test_opp_abilities_262_266 failed, because it expected exactly five abilities; it now checks its own five first. Everything else passed at once, and Checkpoint 12 passes."
    ],
    verify: [
      "When the opposition mobilizes, the terminal announces it and the Intel report's opposition statistics show \"(amplified ×1.25)\" for 48 h."
    ],
    note: ""
  },
  {
    n: "268b",
    date: "9 Dec 2026",
    title: "Coalition Summit waits until coalition unity does something",
    changed: [
      "At your request, Coalition Summit is now blocked like Adaptive Shield. Coalition unity has no gameplay effect yet, so the opposition never spends Defense Budget raising it. It is marked pending in the stat registry (\"Coalition unity gameplay effects\") and listed in pending_dependencies.json.",
      "The rule \"never spend budget on a pending-only effect\" now also covers abilities that change one of the opposition's own statistics. The Intel report shows \"Coalition Summit … — no gameplay effect yet (pending: …)\", and Unified Intelligence's +10 is shown as \"not active yet\".",
      "The effect itself is unchanged (+5, at most 100) and works as soon as something gives coalition unity a purpose."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "coalition_unity pending"
      ],
      [
        "data/rules/pending_dependencies.json",
        "coalition unity"
      ],
      [
        "scripts/simulation/opposition.gd",
        "blocker for pending opposition statistics"
      ]
    ],
    tests: [
      "test_opp_abilities_267_271 updated (35 checks, all pass): Coalition Summit is never ranked or used, a direct use is refused with nothing spent and no cooldown, it is listed as pending, and its effect still gives 50 → 55 and caps at 100. test_stat_registry: 18 statistics no system reads yet. The related abilities, technology, Intel, inspector and stat-limit tests and the four permanent tests pass."
    ],
    verify: [
      "Intel report: Coalition Summit — no gameplay effect yet (pending: Coalition unity gameplay effects …)."
    ],
    note: ""
  },
  {
    n: "C13",
    date: "9 Dec 2026",
    title: "The opposition responds to threat on its own",
    changed: [
      "Checkpoint for Phase 13, no new features: the full regression was run and a checkpoint test written. Start a game, do nothing, and the opposition responds to whatever threat it sees: its research choices and abilities change with the threat level and with the kind of threat.",
      "Phase 13 at a glance: the opposition has its own 20-technology tree in five branches plus an Endgame capstone (Detection, Analysis, Containment, Recovery, Counter-AI), researched over time and chosen by its decision engine. It has recurring capabilities (Regional Quarantine, Digital Sanctuary, Nemesis Intrusion), the Final Intervention countdown (signal only), and ten active abilities paid from the same Defense Budget, with cooldowns, stages and prerequisites, at most one per hour. It plays by the same kind of rules as you, never spends what it doesn't have, and never pays for an effect that does nothing yet.",
      "Nothing needed fixing: the full regression passed on the first run, and the checkpoint test's three first-run failures were in the test itself (below)."
    ],
    files: [
      [
        "(no game files changed)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "Checkpoint 13 test, 17 checks, all pass. The player does nothing; only Exposure, world influence and damage are set artificially.",
      "No threat (20 days): stays Unaware, researches nothing, uses no abilities, and saves its budget (250).",
      "Low threat (Exposure 15, 30 days): stage 1; only Global Anomaly Index and Threat Classification; no abilities.",
      "Mid threat (Exposure 40, 30 days): stage 3; 7 technologies; Research Acceleration and Trace Surge (6 uses).",
      "High threat (Exposure 100, 60 days): stage 5; 14 technologies up to Digital Sanctuary (stage 4); 24 ability uses, adding Resource Freeze; trace progress 80.8%.",
      "Same mid Exposure but AI influence everywhere: Adaptive Containment moves up to 3rd and it opens with Containment Wave, which it never uses without influence. A world damaged daily: Emergency Repair becomes its main ability (9 uses), never used without damage.",
      "Fair play: Defense Budget is never below 0 and every use is paid and recorded. There is never more than one ability per hour, never a reuse before its cooldown, and never Adaptive Shield or Coalition Summit. The same threat twice gives exactly the same research and abilities at the same hours.",
      "The first run's three failures were mine: a 30-day high-threat game was too short to reach stage-4 technology (60 days now), the damaged sectors healed before stage 1 (now damaged daily), and a badly written \"one per hour\" check.",
      "Full regression, all 163 tests from Steps 1–271 plus the four permanent tests: all pass on the first run."
    ],
    verify: [
      "Press Play (F5), pick a starting country and do nothing. Raise Exposure with DEBUG Resources and run at 4×. The Intel report shows the alert stage rising and the opposition researching and using abilities (announced in the terminal); DEBUG Modifiers lists each decision with its score.",
      "Try a new game with Exposure kept low: the opposition stays quiet and saves its Defense Budget."
    ],
    note: ""
  }
]);
