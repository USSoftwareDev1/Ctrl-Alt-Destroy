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
  },
  {
    n: 272,
    date: "9 Dec 2026",
    title: "Crisis Pressure on every country",
    changed: [
      "Phase 14 begins: the global stability and crisis engine. The world should feel like a living organism rather than a collection of health bars, through a fictional shared stress model.",
      "Every CountryState now has a Crisis Pressure variable (crisis_pressure, 0–100, clamped): how much fictional crisis stress the country is under. It is its own variable, not one of the fourteen generated attributes, so the country generator and the attribute panel are unchanged.",
      "It starts at start_crisis_pressure (0) in every new world, set in the new config/crisis_config.tres (the crisis engine's settings). It is saved, copied and compared with the country, and an older save without it loads with 0.",
      "Nothing changes it yet: later steps will derive it from the sectors' condition, crisis effects, recovery modifiers and scripted events, and give its bands (Stable … Collapsed) their effects."
    ],
    files: [
      [
        "scripts/simulation/country_state.gd",
        "crisis_pressure"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "new"
      ],
      [
        "config/crisis_config.tres",
        "new: start_crisis_pressure = 0"
      ],
      [
        "scripts/simulation/world_state.gd",
        "starting value, load_crisis_config()"
      ]
    ],
    tests: [
      "New test_crisis_pressure_var, 11 checks, all pass. All 59 countries start at 0; it isn't one of the 14 attributes; each country has its own value; it is clamped to 0–100. It is saved, restored and copied, a different value makes two states unequal, and an older save loads with 0. Nothing changes it over 48 hours. A start value of 15 is used by a new world, and a new world starts from the config again. Related regression (85 tests touching CountryState or save data, Checkpoint 3, determinism and the four permanent tests): test_country_state now counts 16 saved fields (id + 14 attributes + Crisis Pressure) instead of 15; everything else passed at once."
    ],
    verify: [
      "Nothing visible yet. The setting is in the Inspector when you open config/crisis_config.tres: Start Crisis Pressure (0)."
    ],
    note: ""
  },
  {
    n: 273,
    date: "9 Dec 2026",
    title: "Target Crisis Pressure from the sectors",
    changed: [
      "Each country now has a target Crisis Pressure worked out from its combined sector condition: its infrastructure health, the weighted average of its 12 sectors' Health (each sector's infrastructure_weight in data/world/sectors.json; a disabled sector counts as 0).",
      "Target = (100 − combined condition) × sector_pressure_scale, within 0–100. The scale is 1 by default, a new setting in config/crisis_config.tres. Sectors at full Health give 0, sectors averaging 60 give 40, and sectors at 0 give 100. Because it uses the combined condition, one wrecked sector out of 12 raises the target only by its share, not to 100.",
      "Only a calculation: WorldState.get_sector_condition() and get_target_crisis_pressure(). The country's Crisis Pressure itself doesn't move toward it yet; that's for the step that says how."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "get_sector_condition(), get_target_crisis_pressure()"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "sector_pressure_scale"
      ],
      [
        "config/crisis_config.tres",
        "sector_pressure_scale = 1"
      ]
    ],
    tests: [
      "New test_target_pressure, 11 checks, all pass. Full Health gives 0 everywhere; all sectors at 60 give 40, and at 0 give 100. One sector at 0 gives only its weighted share, and a weight of 3 counts three times. A disabled sector counts as 0, each country has its own target, and scale 2 gives 80 while scale 3 caps at 100. Crisis Pressure itself stays 0, the target falls as sectors recover, and an unknown country gives 0. Also passing: the Phase 14, CountryState, sector and infrastructure tests, Checkpoint 3 and the four permanent tests."
    ],
    verify: [
      "Nothing visible yet. The scale is in the Inspector for config/crisis_config.tres: Sector Pressure Scale (1)."
    ],
    note: ""
  },
  {
    n: 274,
    date: "9 Dec 2026",
    title: "Crisis Pressure moves gradually toward its target",
    changed: [
      "Every simulated hour each country's actual Crisis Pressure moves toward its target (Step 273): at most +2 an hour while below it and −1 an hour while above. Both rates are new settings in config/crisis_config.tres (pressure_rise_per_hour, pressure_fall_per_hour; provisional). It stops exactly at the target and never overshoots.",
      "It builds and recedes gradually: even if a country's sectors collapse at once, its pressure rises only 2 that hour, so stability can't jump from 100 to zero because one stat changed. Pressure builds faster than it eases off.",
      "It runs as the last sector work of every tick, so it sees that hour's sector condition after effects and recovery. Only simulated hours count: pausing stops it, and every speed gives the same result."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "update_crisis_pressure() each tick"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "pressure_rise_per_hour, pressure_fall_per_hour"
      ],
      [
        "config/crisis_config.tres",
        "rates +2 / −1"
      ]
    ],
    tests: [
      "New test_pressure_movement, 10 checks, all pass. Target 40: 2, 4, 6, 8, 10, reaching exactly 40 at 20 h and staying there. Target 0: 39, 38, 37. A sudden target of 100 moves it only +2. It doesn't move while paused, an untouched country stays 0, and 1× and 4× agree hour by hour. Rates of +10 / −5 work, and with normal recovery it follows the falling target back down.",
      "The Steps 272 and 273 tests checked that pressure never moved; they now expect the new movement (42.25 recedes to 0 over 48 h; it climbs to 10 in 5 h). Also passing: the CountryState, sector, status effect, adaptation and determinism tests, Checkpoint 3 and the four permanent tests."
    ],
    verify: [
      "Nothing visible yet. The rates are in the Inspector for config/crisis_config.tres: Pressure Rise Per Hour (2) and Pressure Fall Per Hour (1)."
    ],
    note: ""
  },
  {
    n: 275,
    date: "9 Dec 2026",
    title: "Six regional crisis stages and their modifiers",
    changed: [
      "New permanent rules: global penalties derived from individual countries are proportional and capped, never accumulating per country. Temporary collapse and permanent collapse are distinct states.",
      "Six crisis stages in the new data/world/crisis_stages.json: Stable (0), Strained (20), Unstable (40), Emergency (60), Systemic crisis (80), Collapsed (95). Each country is in the highest stage its Crisis Pressure has reached, saved as its crisis_stage. Stages are cumulative: a country gets its own stage's modifiers and every lower stage's, once each, through the modifier manager. Every stage change is signalled (crisis_stage_changed).",
      "Strained: your Data income is cut in proportion to the share of countries that are Strained or worse, up to 25% when all are (6.25% at a quarter, 12.5% at half). It is one global modifier, recalculated whenever stages change, shown in the Data tooltip and the developer inspector; the 25% cap is in the data file.",
      "Unstable: that country's sectors recover 25% slower (new per-country statistic country_recovery).",
      "Emergency: event probability +50% for that country (×1.5: 10% → 15%, capped at 100%) through the new event_probability statistic. Its effect is pending until Phase 15's regional event manager, listed in pending_dependencies.json; WorldState.get_event_probability() is ready for it.",
      "Systemic crisis: the country loses 0.5 extra stability an hour (new regional_stability_drain). It is added to the world-wide drain first, so the stability-loss multiplier is still applied once.",
      "Collapsed (95, configurable): a temporary state only. On entering, a terminal notice and the country_collapsed signal fire once each; on leaving below 95, the country_collapse_ended signal fires. It keeps all lower-stage penalties without duplicating them, doesn't disable recovery, adds no extra penalties, and never declares permanent collapse or any outcome.",
      "The country information panel now shows a Crisis Pressure row: value, stage (COLLAPSED in red), bar, and the country's active crisis effects with pending ones marked."
    ],
    files: [
      [
        "data/world/crisis_stages.json",
        "new"
      ],
      [
        "data/rules/stat_registry.json",
        "country_recovery, regional_stability_drain, event_probability (pending)"
      ],
      [
        "data/rules/pending_dependencies.json",
        "event probability, collapse signals"
      ],
      [
        "scripts/simulation/world_state.gd",
        "stages, modifiers, collapse signals, regional drain, country recovery"
      ],
      [
        "scripts/simulation/country_state.gd",
        "crisis_stage"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "Crisis Pressure row"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "Data tooltip"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "crisis source names"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "crisis-stage targets count as used"
      ]
    ],
    tests: [
      "New test_crisis_stages, 29 checks, all pass. The six stages and thresholds are checked, with stages at and around each threshold. Strained: one country gives −25%/59, a quarter gives the proportional share, all countries cap at −25%, the tooltip and inspector lines are checked, and the penalty is gone once all recover. Unstable: that country's recovery is ×0.75 and others ×1. Emergency: ×1.5 (10% → 15%), capped at 100%, pending and listed, lower stages kept once each, no duplicates over hours. Systemic crisis: −0.5 an hour, and (1 + 0.5) × 0.8 = 1.2 with a stability-loss multiplier. Collapsed: entered once with signal and notice, penalties kept, recovery not disabled, no repeats while it stays, saved, left once at 90, threshold configurable. The panel texts are checked, and a new world resets everything. Full regression (all 165 tests plus the four permanent tests): three older tests updated for the new data. test_stat_registry expects 66 statistics with 19 not read yet. test_country_state counts 17 saved fields. test_attr_panel expects the Crisis Pressure row before the 14 attributes. The registry check also found that crisis-stage modifier targets weren't counted as used, so the modifier manager now includes them. Everything else passed at once."
    ],
    verify: [
      "Select a country: the information panel starts with Crisis Pressure and its stage. When a country's sectors are badly damaged its pressure climbs over the hours, its stage and effects appear there, and a collapse is announced in the terminal."
    ],
    note: ""
  },
  {
    n: 276,
    date: "9 Dec 2026",
    title: "Stability falls gradually under sustained crisis",
    changed: [
      "A country now loses stability (its social stability, which global stability averages) while a crisis is sustained. Once its Crisis Pressure has stayed at or above 20 (Strained) for 24 simulated hours in a row, it loses stability every hour in proportion to how deep the crisis is: nothing at 20, 1 an hour at 100, 0.5 an hour at 60.",
      "Falling below 20 stops it and resets the count, so a brief spike costs nothing. All three values are new settings in config/crisis_config.tres (stability_loss_threshold, stability_loss_sustain_hours, stability_loss_per_hour_at_max; provisional).",
      "The count is saved with the country (crisis_hours). The loss is added to the world-wide drain and Systemic crisis's regional drain, then goes through apply_stability_loss once, so the stability-loss multiplier (Distributed Governance) applies once to the total. Stability never goes below 0, nothing changes while paused, and other countries are unaffected.",
      "A stage reached during an hour applies its penalties from the next hour. The country panel shows the loss (\"Stability −0.5 an hour (sustained crisis, 30 h)\") or the countdown before it starts (\"Sustained crisis: 5 of 24 h …\")."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "get_sustained_crisis_loss(), hourly count"
      ],
      [
        "scripts/simulation/country_state.gd",
        "crisis_hours"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "three settings"
      ],
      [
        "config/crisis_config.tres",
        "20 / 24 h / 1.0"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "sustained-crisis line"
      ]
    ],
    tests: [
      "New test_sustained_crisis, 18 checks, all pass. Pressure 15 for 48 h costs nothing. At 60 the first 24 h cost nothing, then 0.5 an hour (−5 over 10 h). Dropping below 20 stops it and resets the count, and back at 60 there are 24 h again before it resumes. At 90: 0.875, then 1.375 with Systemic crisis's drain, and ×0.8 gives 1.1 (applied once). Stability never goes below 0, nothing moves while paused, other countries are unaffected, and the count is saved. The settings work (0 h / 2 → 1 an hour), both panel lines are checked, and a new world resets it. Full regression (166 tests + the four permanent tests) caught a real slowdown: the hourly stability update reloaded the crisis settings once per country, taking 25 ms an hour, enough for an unpaused interface test (test_ability_cooldown) to see an extra hour pass. It now loads them once per hour (0.6 ms; a whole simulated hour 46 → 16 ms). Two older tests were updated for the new data: test_crisis_stages's panel text now includes the sustained-crisis line, and test_country_state counts 18 saved fields. Four click tests that lost a click passed on rerun."
    ],
    verify: [
      "Select a country whose sectors are badly damaged: after a day of crisis its panel shows the hourly stability loss, and its Social stability falls slowly."
    ],
    note: ""
  },
  {
    n: 277,
    date: "9 Dec 2026",
    title: "Stability recovers when crisis pressure falls",
    changed: [
      "Every country now remembers the stability it was generated with (stability_baseline, saved). While its Crisis Pressure is below 20, its stability climbs back toward that starting value, never above it, by up to 0.5 an hour: the full amount at pressure 0, half at 10, nothing at 20. Threshold and rate are new settings in config/crisis_config.tres (provisional).",
      "It runs after the hour's losses, so drains and recovery meet (a world-wide drain of 0.3 and recovery of 0.5 net +0.2).",
      "Global Recovery Protocol's general recovery multiplier applies to it once, completing the Phase 14 dependency for world stability recovery (marked connected in pending_dependencies.json). The stability-loss multiplier never reduces it, since it's a gain.",
      "The country panel shows it: \"Stability recovering +0.5 an hour (toward 58.4)\".",
      "Performance: the stability attribute name is now read once and remembered instead of from the settings file on every use."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "get_stability_recovery(), stability_attribute()"
      ],
      [
        "scripts/simulation/country_state.gd",
        "stability_baseline"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "stability_recovery_threshold, stability_recovery_per_hour"
      ],
      [
        "config/crisis_config.tres",
        "20 / 0.5"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "recovery line"
      ],
      [
        "data/rules/pending_dependencies.json",
        "general recovery connected"
      ]
    ],
    tests: [
      "New test_stability_recovery, 17 checks, all pass. Every country's starting stability is remembered and saved, and nothing happens at it. From 10 below: +0.5 an hour at pressure 0, +0.25 at 10, nothing at 25, then recovery resumes. It stops exactly at the starting value. Global Recovery Protocol gives 0.6, while the stability-loss multiplier doesn't reduce it (still 0.5). A 0.3 drain nets +0.2, nothing moves while paused, other countries are unaffected, the rate is configurable, the panel line and pending-list status are checked, and a new world takes new baselines. Targeted run (36 tests: the Phase 14 tests and every test involving stability, world events, catastrophes or meters, plus the four permanent tests). Five older tests measure stability losses or expect stability never to move on its own, so recovery now offsets them. They test other mechanics, so they now run with recovery off: catastrophe abilities, the Step 252–256 technologies, sustained crisis, Checkpoint 4 and map colouring. test_country_state counts 19 saved fields. All pass."
    ],
    verify: [
      "After a country's crisis passes (its sectors recovered), select it: its panel shows stability recovering toward its starting value."
    ],
    note: ""
  },
  {
    n: 278,
    date: "9 Dec 2026",
    title: "Crisis Pressure and stage in the country information panel",
    changed: [
      "The display this step asks for was already built in Step 275: the country information panel opens with a Crisis Pressure row showing the value and current stage (e.g. \"55.0 — Unstable\", COLLAPSED in red), a bar, and the country's active crisis effects. It is kept as it is, not rebuilt.",
      "Added: the row's tooltip now names the current stage with its pressure range and description from data/world/crisis_stages.json, e.g. \"Current stage: Unstable (40–59): Recovery effectiveness reduced: …\".",
      "A dedicated test confirms the display for every stage and that it updates live every simulated hour."
    ],
    files: [
      [
        "scripts/ui/country_attributes_panel.gd",
        "stage tooltip"
      ]
    ],
    tests: [
      "New test_crisis_display, 8 checks, all pass. The row is first in the panel, and a fresh world shows 0.0 — Stable with an empty bar. All six stages show the right value, stage and bar: 10 Stable, 30 Strained, 50 Unstable, 70 Emergency, 88 Systemic crisis, 97 COLLAPSED in red. The tooltip shows the stage's range and description (Collapsed 95–100, Unstable 40–59). It updates every simulated hour (52 → 54 → 55 toward a target of 55), and selecting another country shows its own value. My first version nudged pressure without an hour passing, so the panel had no reason to redraw; it now uses real hours. Also passing: the crisis-stage, sustained-crisis, stability-recovery and attribute-panel tests and the four permanent tests."
    ],
    verify: [
      "Select any country: Crisis Pressure and its stage are the first row of the information panel; hover the row for the stage's range and meaning."
    ],
    note: ""
  },
  {
    n: 279,
    date: "9 Dec 2026",
    title: "Crisis Pressure map overlay",
    changed: [
      "The world map's overlay row has a fifth button, Crisis, which colours every country by its Crisis Pressure in stage bands: green Stable (0–19), yellow Strained (20–39), amber Unstable (40–59), orange Emergency (60–79), red Systemic crisis (80–94), dark crimson Collapsed (95–100). A country's colour within a stage doesn't change, so the stage is readable at a glance. The button's tooltip explains the colours.",
      "It is a new overlay in config/map_coloring_config.tres (a stepped colour scale), like the existing ones, and updates every simulated hour as pressure moves.",
      "The map can now colour by a country value that isn't one of the fourteen attributes (here crisis_pressure); the existing overlays are unchanged."
    ],
    files: [
      [
        "config/map_coloring_config.tres",
        "Crisis overlay and its stage colours"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "colours by non-attribute values too"
      ],
      [
        "scripts/ui/map_overlay.gd",
        "comment"
      ]
    ],
    tests: [
      "New test_crisis_overlay, 10 checks, all pass. There's a fifth button, Crisis, with its tooltip, and clicking it lights only it with the map following crisis_pressure. A calm world is all one green. Six countries at 10/30/50/70/88/97 get six different colours, exactly the stage colours. Within a stage the colour is constant while the next stage differs, and Collapsed is darkest. It updates as pressure moves (Strained → Unstable over 8 hours), and switching back to Stability works. test_overlays and test_sector_overlay expected exactly four country overlays; they now include Crisis. Also passing: map colouring, crisis display and the four permanent tests."
    ],
    verify: [
      "World screen: click Crisis in the overlay row (bottom left of the map). The map turns green; damaged countries shift through yellow, amber, orange and red as their pressure builds."
    ],
    note: ""
  },
  {
    n: 280,
    date: "9 Dec 2026",
    title: "Global crisis pressure",
    changed: [
      "Global crisis pressure: every country's Crisis Pressure averaged, weighted by its population weight, the same way global stability and global AI influence are (WorldState.get_global_crisis_pressure(), GlobalStats.global_crisis_pressure()). 0–100: how much crisis stress the world as a whole is under. A large country in crisis moves it more than a small one.",
      "It is calculated fresh from the current values each time it is asked for, so it follows every country's pressure hour by hour. Calculation only; nothing displays or uses it yet.",
      "Which country value it averages is a new setting, crisis_attribute, in config/global_stats_config.tres. The shared averaging now also accepts country values that aren't one of the fourteen attributes; global stability and global AI influence are unchanged."
    ],
    files: [
      [
        "scripts/simulation/global_stats.gd",
        "global_crisis_pressure(); averaging accepts non-attribute values"
      ],
      [
        "scripts/simulation/world_state.gd",
        "get_global_crisis_pressure()"
      ],
      [
        "scripts/simulation/global_stats_config.gd",
        "crisis_attribute"
      ],
      [
        "config/global_stats_config.tres",
        "crisis_attribute = crisis_pressure"
      ]
    ],
    tests: [
      "New test_global_crisis, 11 checks, all pass. A calm world gives 0, and every country at 40 gives 40. The largest country at 100 adds exactly its weight's share, and the smallest moves it less. It isn't the plain average, mixed pressures give Σ(pressure × weight) ÷ Σweight, and it stays within 0–100. It uses the population weight from the config and rises hour by hour with a country's pressure. Global stability and AI influence are unchanged, and a new world gives 0. Also passing: the tests that use the shared averaging (global stability, global influence bar, header stability, influence income, diminishing returns, Checkpoint 6) and the four permanent tests."
    ],
    verify: [
      "Nothing visible yet."
    ],
    note: ""
  },
  {
    n: 281,
    date: "9 Dec 2026",
    title: "Global collapse percentage",
    changed: [
      "New permanent rule: progress toward victory is continuously measurable, reversible where appropriate, and independent of the actual victory condition. Reaching 75% Global Collapse will activate the endgame phase in Step 344; it does not mean the player wins.",
      "Each country now has a fictional collapse score (0–100): 50% from its instability (100 − stability) and 50% from its Crisis Pressure; a country in the Collapsed state counts as 100. The weights and the collapsed score are new settings in config/crisis_config.tres.",
      "Global Collapse is the population-weighted average of every country's score, a derived statistic recalculated from the countries each time (WorldState.get_global_collapse()), never stored or editable. It rises as countries destabilise and falls again as they recover. It doesn't trigger any victory, and a temporary collapse only counts while the country is collapsed.",
      "Shown in the header, separately from Global stability, e.g. \"Global collapse 0.0%\" at the start, updating every simulated hour, with a tooltip explaining it.",
      "Normalised against the campaign start (your follow-up): Global Collapse = 100 × (current raw − initial raw) ÷ (100 − initial raw), within 0–100. The raw value (a calm world is about 19.6, half its average instability) is captured once when the campaign begins and never recalculated during it, so a calm start shows 0% and complete collapse still shows 100%. The header and future endgame and victory thresholds (75% → endgame, Step 344) use the normalised value; the raw value and country scores are unchanged.", "The developer inspector (DEBUG Modifiers) has a GLOBAL COLLAPSE row: normalised, raw and the campaign-start raw value. The baseline is listed in pending_dependencies.json for the saved game, with restore_initial_raw_collapse() ready for loading."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "collapse score; raw and normalised global collapse; campaign baseline"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "GLOBAL COLLAPSE row"
      ],
      [
        "data/rules/pending_dependencies.json",
        "baseline for saving"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "collapse weights"
      ],
      [
        "config/crisis_config.tres",
        "0.5 / 0.5 / 100"
      ],
      [
        "scripts/ui/global_collapse_display.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "GlobalCollapse in the header"
      ]
    ],
    tests: [
      "New test_global_collapse, 15 checks, all pass. Stability 60 and pressure 30 give 35. Boundaries: 100/0 gives 0, and 0/94 gives 97. Collapsed counts as 100 whatever its stability, and 1:3 weights give 25. The raw figure is the population-weighted average (a calm world: 19.6), and the most populous country raises it more than the least populous. It falls back on recovery, is 100 with everything collapsed and 0 with everything stable and calm. Over time it rises with a crisis and comes back down as sectors heal and stability recovers. It has no editable stored value, and the header label is separate from Global stability, doesn't overlap it, and updates. New test_collapse_normalized, 18 checks, all pass: the baseline is captured at the start and a calm world shows 0%; the formula (raw 60, start 20 → 50) and its boundaries (equal → 0, raw 100 → 100, below the start clamped to 0, no divide-by-zero at 100); progression follows the formula; the baseline is unchanged after 48 hours; complete collapse is 100%; full recovery returns to 0%; a regional crisis lifts it and recovery brings it down; a new campaign captures its baseline afresh; the save hook restores it; the header shows 0.0% and the inspector lists the row. Also passing: modifier inspector, intel abilities, opposition upgrade, global crisis pressure, header stability, header clock, tick debug, crisis stages and the four permanent tests."
    ],
    verify: [
      "Look at the header: Global collapse sits next to Global stability and starts at 0.0%. Open DEBUG Modifiers to see the GLOBAL COLLAPSE row (normalised, raw, campaign start). Damage countries heavily and it climbs over the hours; let them recover and it falls."
    ],
    note: ""
  },
  {
    n: 282,
    date: "9 Dec 2026",
    title: "Permanent collapse duration",
    changed: [
      "A country now has to stay in the Collapsed stage for a set number of simulated hours in a row before it is considered permanently collapsed. The duration is a new setting, permanent_collapse_hours in config/crisis_config.tres, 72 hours by default.",
      "Each country counts its hours in a row spent Collapsed (collapse_hours, saved with the country). Leaving Collapsed before the duration resets the count to 0: that was a temporary collapse, and collapsing again starts from the beginning.",
      "At the full duration the country is marked permanently collapsed (permanently_collapsed, saved with the country), the signal country_permanently_collapsed fires once, and the terminal posts \"<country> has collapsed permanently (Collapsed for 72 hours).\" It stays marked for the rest of the campaign, even if its pressure later falls.",
      "Temporary and permanent collapse stay distinct. Permanent collapse changes nothing else yet: pressure, stability, recovery, collapse score and outcomes are untouched. What it should change is listed in pending_dependencies.json for Step 283 onward.",
      "The country panel shows the countdown while a collapse is temporary (\"Collapsed (temporary): permanent after 72 h in collapse — 3 of 72 h, 69 h left\") and PERMANENTLY COLLAPSED, in red, once it is."
    ],
    files: [
      [
        "scripts/simulation/country_state.gd",
        "collapse_hours, permanently_collapsed"
      ],
      [
        "scripts/simulation/world_state.gd",
        "counting, signal, notice, is_permanently_collapsed() and friends"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "permanent_collapse_hours"
      ],
      [
        "config/crisis_config.tres",
        "72"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "countdown / PERMANENTLY COLLAPSED"
      ],
      [
        "data/rules/pending_dependencies.json",
        "permanent collapse effects"
      ]
    ],
    tests: [
      "New test_permanent_collapse, 19 checks, all pass. The default is 72, and a fresh country has 0 hours and isn't permanent. Entering Collapsed gives hour 1 of 72 with 71 left; at 71 hours it is still temporary, and at 72 it is permanent with one signal and one notice (exact text checked) that aren't repeated. Leaving at 40 hours resets the count, collapsing again starts at 1 and needs the full 72 again. A permanently collapsed country whose pressure falls leaves the temporary stage but stays permanent, with a normal collapse score and recovering pressure. Set to 5 hours it becomes permanent at hour 5, not 4. to_dict/from_dict keep both values, the panel shows the countdown then PERMANENTLY COLLAPSED, and a new campaign starts clear. test_country_state was updated for the two new saved values (21 entries), and test_crisis_stages for the new collapsed wording in the panel. Also passing: country state, crisis stages, crisis display, global collapse, sustained crisis, stability recovery and the four permanent tests."
    ],
    verify: [
      "Wreck a country's sectors (DEBUG) and let it reach Collapsed; select it to watch the countdown in its Crisis Pressure row. After 72 simulated hours it reads PERMANENTLY COLLAPSED and the terminal says so."
    ],
    note: ""
  },
  {
    n: 283,
    date: "9 Dec 2026",
    title: "Regional recovery",
    changed: [
      "New permanent rule: Recovery is a distinct, reversible status that coexists with the existing crisis stages, never a separate crisis classification. Its values stay provisional until Phase 21, which must test them together with Emergency Reserves, Restoration Initiative, Global Recovery Protocol and Offline Resilience.",
      "Recovering is a new country status (saved with the country), shown alongside its crisis stage: a country can be Collapsed and Recovering at once.",
      "Eligible: a temporarily Collapsed country that has gone 12 simulated hours without new sector damage. Permanently collapsed countries are never eligible, so the temporary/permanent distinction is kept.",
      "While Recovering, through the modifier manager (one source per country, so it never stacks with itself): its sectors heal 50% faster (country_recovery) and its Crisis Pressure falls 100% faster (the new crisis_pressure_fall stat, 1 → 2 an hour). Opposition recovery research still applies on top.",
      "It ends, and its modifiers are removed, when Crisis Pressure drops below 40 (recovered), when any of its sectors takes new damage (interrupted; the 12-hour wait starts again), or if it collapses permanently.",
      "The terminal reports recovery beginning, finishing, being interrupted or ended by permanent collapse. The country panel shows \"· Recovering\" on the crisis line, the active recovery modifiers, and the wait before it can begin. Global Collapse falls as countries recover, since it is recalculated from them.",
      "All values are settings in config/crisis_config.tres (recovery_quiet_hours 12, recovery_sector_bonus 50, recovery_pressure_fall_bonus 100, recovery_end_pressure 40), provisional until Phase 21."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "Recovering status: eligibility, start/end, modifiers, damage tracking, pressure fall rate"
      ],
      [
        "scripts/simulation/country_state.gd",
        "quiet_hours, recovering"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "recovery settings"
      ],
      [
        "config/crisis_config.tres",
        "12 / 50 / 100 / 40"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "recovery status and modifiers"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "\"Recovering: <country>\" source name"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "recovery targets in use"
      ],
      [
        "data/rules/stat_registry.json",
        "crisis_pressure_fall"
      ]
    ],
    tests: [
      "New test_regional_recovery, 29 checks, all pass. Covered:",
      "Eligibility: not at 11 quiet hours, Recovering at 12, with one signal and the exact notice. It stays Collapsed with an unchanged stage alongside it, and other countries are untouched.",
      "Modifiers: through the manager, country recovery is +50 points and the fall rate doubles. Registering again doesn't stack.",
      "Recovery: pressure falls 2 an hour, and recovery ends below 40 with its modifiers removed and a notice. Global Collapse falls.",
      "Interruption: new damage interrupts it (quiet hours back to 0), and another full 12 hours is needed to begin again.",
      "Permanent collapse: a permanently collapsed country is never eligible, and a Recovering one that collapses permanently stops recovering.",
      "Opposition research: with Emergency Reserves, Analog Continuity, Restoration Initiative, Distributed Governance and Global Recovery Protocol, recovery still adds the same bonus and their effects still apply on top. Offline Resilience is unaffected.",
      "Saving, panel and determinism: saving keeps the status, and the panel shows the wait, then the status and its modifiers. The same scenario run twice gives identical recoveries, interruptions and checksum, and a new campaign starts clear.",
      "test_country_state (23 saved values) and test_stat_registry (67 stats) were updated, and test_crisis_stages now ignores recovery notices (its collapsed country legitimately begins Recovering). Also passing: country state, stat registry, crisis stages, crisis display, permanent collapse, global collapse, normalised collapse, pressure movement, modifier inspector, opposition tech 247–251, sustained crisis, stability recovery and the four permanent tests."
    ],
    verify: [
      "Wreck a country's sectors (DEBUG) so it reaches Collapsed, and leave it alone. Its panel counts 12 hours without damage, then shows \"COLLAPSED · Recovering\" with the bonuses, and the terminal says it has begun recovering. Damage it again and recovery is interrupted."
    ],
    note: ""
  },
  {
    n: 284,
    date: "9 Dec 2026",
    title: "Crisis stage notifications",
    changed: [
      "The terminal now posts a notification whenever a country enters or leaves a crisis stage, one line per change. Rising: \"Ruritania has entered Emergency (Crisis Pressure 60), up from Unstable.\" Falling: \"Ruritania has left Emergency and is now Unstable (Crisis Pressure 59).\"",
      "Entering and leaving Collapsed keep their existing notices (\"has collapsed\" / \"is no longer collapsed\"), so those changes aren't announced twice.",
      "Pressure moves at most 2 an hour and each stage spans at least 15 points, so a country changes at most one stage an hour, and staying in a stage posts nothing.",
      "A new setting, notify_stage_changes in config/crisis_config.tres (on), switches these notices off without affecting the stages themselves or the collapse notices."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "stage_change_text(), posted on every stage change"
      ],
      [
        "scripts/simulation/crisis_config.gd",
        "notify_stage_changes"
      ],
      [
        "config/crisis_config.tres",
        "on"
      ]
    ],
    tests: [
      "New test_stage_notices, 6 checks, all pass. It's on by default, and a calm world posts nothing. Rising Stable → Collapsed gives exactly Strained (20), Unstable (40), Emergency (60), Systemic crisis (80) and the collapse notice (96). Staying in a stage posts nothing. Falling Collapsed → Stable gives \"no longer collapsed\" (94), then one line each at 79, 59, 39 and 19. Switched off, the notices stop while the stages still change. Also passing: crisis stages, permanent collapse, regional recovery and the four permanent tests."
    ],
    verify: [
      "Wreck a country's sectors (DEBUG) and watch the terminal as its Crisis Pressure climbs: one line per stage. Repair it and watch it step back down."
    ],
    note: ""
  },
  {
    n: 285,
    date: "9 Dec 2026",
    title: "Status interaction matrix",
    changed: [
      "A configurable matrix of fictional status interactions, read from data/rules/status_interactions.json: 5 statuses (Volatile, Quarantine, Exhausted, Adapted, Resonant) × 5 game effects (Damage, Recovery, Influence, Research, Upkeep), with the 25 prototype values. Above 1 amplifies an effect, below 1 weakens it, 1 is neutral. They are invented balance coefficients, provisional until Phase 21.",
      "A new autoload, StatusInteractions, answers lookups: one status on one effect, or several statuses combined. Combined statuses multiply together, each status counts once however often it is listed (no self-stacking), and the result is clamped to 0.5–2.0 (combine settings in the same file).",
      "Unknown statuses or effects and missing cells count as neutral (1). Bad values (not a positive number) fall back to 1. Every problem is reported in the startup line.",
      "Nothing in play reads the matrix yet, so no gameplay changes. It is registered in pending_dependencies.json for the step that introduces these statuses."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "new: statuses, effects, matrix, combine limits"
      ],
      [
        "scripts/simulation/status_interaction_matrix.gd",
        "new: loader, validation and lookups"
      ],
      [
        "project.godot",
        "StatusInteractions autoload"
      ],
      [
        "data/rules/pending_dependencies.json",
        "status_interaction_matrix entry"
      ]
    ],
    tests: [
      "New test_status_matrix, 19 checks, all pass: loads with no problems; all 25 cells match the prototype; unknown is neutral; two statuses multiply; a status never stacks with itself; clamps at 0.5 and at the max; apply never changes its input; edited data, missing cells and invalid values behave and are reported; reloading restores the table. Synergies, anti-synergies, stat registry, determinism and the 4 permanent tests also pass."
    ],
    verify: [
      "Run the game: the console shows \"StatusInteractions: loaded 5 statuses × 5 effects\". Edit a value in data/rules/status_interactions.json and restart; an invalid one is named in that line."
    ],
    note: "The matrix only answers questions for now; the statuses themselves arrive in a later step."
  },
  {
    n: 286,
    date: "9 Dec 2026",
    title: "Volatile status",
    changed: [
      "Volatile is the first playable status from the matrix. A country can be Volatile alongside its crisis stage and Recovering; it is shown on the crisis line (\"42.0 — Unstable · Volatile\") with its effects listed in the country panel.",
      "Its effects come straight from the matrix row, through the central modifier manager: Damage ×1.25 on harm to that country's sectors (new per-country stat incoming_damage, applied before Resilience; debug controls bypass it), Recovery ×0.90 on that country's sector recovery (country_recovery), and Upkeep ×1.20 world-wide by share of Volatile countries (one country of 59 adds about +0.34%; every country Volatile reaches the full +20%, never more).",
      "Influence and Research are ×1.00 for Volatile, so they register nothing; those columns have no statistic yet. Each effect's statistic and scope are set in data/rules/status_interactions.json.",
      "A status never stacks with itself. Gaining and losing it posts a terminal notice (\"X has become Volatile.\" / \"X is no longer Volatile.\"). It is saved with the country, and a new game clears it.",
      "What makes a country Volatile during play isn't decided yet: for now it's set by WorldState.set_country_status and a new DEBUG toggle (\"Make Volatile\" / \"Remove Volatile\") for the selected country. The other four statuses stay unavailable."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "effect targets and scopes; Volatile available"
      ],
      [
        "scripts/simulation/status_interaction_matrix.gd",
        "targets, scopes, availability"
      ],
      [
        "scripts/simulation/world_state.gd",
        "set_country_status, status modifiers, incoming damage"
      ],
      [
        "scripts/simulation/country_state.gd",
        "statuses (saved)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "status targets listed"
      ],
      [
        "data/rules/stat_registry.json",
        "incoming_damage"
      ],
      [
        "data/rules/pending_dependencies.json",
        "status_interaction_matrix progress"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "status on the crisis line and its effects"
      ],
      [
        "scripts/ui/debug_status_button.gd",
        "new: debug toggle"
      ],
      [
        "scripts/ui/debug_sector_buttons.gd",
        "adds the toggle"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "status source names"
      ]
    ],
    tests: [
      "New test_volatile, 27 checks, all pass: only Volatile is available; giving it twice changes nothing; Damage ×1.25 and Recovery ×0.90 for that country only; incoming harm ×1.25 while healing and debug changes are unaffected; Upkeep share +0.34% for one country, capped at +20% for all; coexists with Unstable (recovery 0.75 × 0.9 = 0.675); saved; panel and debug toggle; removal and a new game clear everything; no unregistered targets. The 18 tests it touches (matrix, country state, stat registry, crisis stages, recovery, permanent collapse, stage notices, modifier inspector, sector health, status effects, abilities, debug, panel, upkeep, determinism, adaptation) and the 4 permanent tests also pass."
    ],
    verify: [
      "Select a country, press DEBUG \"Make Volatile\": the panel shows \"· Volatile\" and its effects, and the terminal posts the notice. Damage its sectors with an ability and compare with a country that isn't Volatile; press \"Remove Volatile\" to clear it."
    ],
    note: "Values are provisional until Phase 21. The trigger for Volatile in play is still to be decided."
  },
  {
    n: "286b",
    date: "9 Dec 2026",
    title: "Statuses are temporary regional conditions",
    changed: [
      "New permanent rule: crisis stages describe a region's overall condition; status effects are additional, temporary conditions that modify its behaviour. They stay independent but can coexist. Nothing ties a status to a crisis stage.",
      "Volatile is now temporary: it lasts duration_hours (48, set per status in data/rules/status_interactions.json) and expires by itself, counting only simulated hours (paused time never counts). On expiry or removal every one of its modifiers is removed. The terminal posts \"X has become Volatile (for 48 h).\" and \"X is no longer Volatile (expired).\"",
      "Giving a status again while it's active never stacks: it only renews the time left to the full duration (\"X's Volatile status was renewed (48 h left).\").",
      "The same approach now covers the other four matrix statuses: Quarantine, Exhausted, Adapted and Resonant are available, each with its own timer and its matrix row (Damage and Recovery per country, Upkeep world-wide by share). Several statuses combine through the matrix under one source per country. No existing mechanic controls them; the sector Adaptation mechanic is separate from the Adapted status.",
      "DEBUG has one toggle per status (\"Make Quarantine (48 h)\" / \"Remove Volatile (31 h left)\"), and the country panel shows the hours left. All existing matrix modifiers are unchanged.",
      "Natural activation is registered as a pending dependency (status_activation) for Phase 15's event system. No activation conditions were added."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "duration_hours; all five available"
      ],
      [
        "scripts/simulation/status_interaction_matrix.gd",
        "get_status_duration"
      ],
      [
        "scripts/simulation/world_state.gd",
        "durations, renewal, hourly expiry"
      ],
      [
        "scripts/simulation/country_state.gd",
        "status_hours (saved)"
      ],
      [
        "scripts/ui/debug_status_button.gd",
        "hours on the toggle"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "hours left"
      ],
      [
        "data/rules/pending_dependencies.json",
        "status_activation (Phase 15)"
      ]
    ],
    tests: [
      "New test_status_duration, 23 checks: configurable duration and expiry after exactly N hours with every modifier removed; paused time doesn't count; renewal without stacking; each status's matrix row; Volatile + Adapted combined, each expiring on its own; Collapsed gives no status and a status doesn't change the stage; hours saved; a DEBUG toggle per status; Phase 15 pending entry; a new game clears all. All pass, along with the 15 tests it touches (Volatile, matrix, country state, stat registry, crisis stages, recovery, permanent collapse, stage notices, modifier inspector, status effects, debug, panel, determinism, ticks) and the 4 permanent tests."
    ],
    verify: [
      "Select a country and press DEBUG \"Make Volatile (48 h)\": the panel shows the hours left counting down while time runs, and at 0 the terminal posts the expiry and the effects disappear. Press it again while active to renew; try two statuses at once."
    ],
    note: "Durations and values are provisional until Phase 21; Influence and Research columns still have no statistic."
  },
  {
    n: 287,
    date: "9 Dec 2026",
    title: "Quarantine status",
    changed: [
      "Quarantine (sealed off from outside contact) is a temporary regional status, built in the Step 286 revision with the same architecture as Volatile: data-driven from data/rules/status_interactions.json, independent of crisis stages, 48 h configurable duration with automatic expiry, no self-stacking (giving it again only renews the time), every modifier removed on expiry or removal, saved with the country.",
      "Effects from its matrix row through the central modifier manager: Damage ×0.90 and Recovery ×1.10 on that country; Influence ×0.65 and Research ×1.15 are shown as pending (no statistic yet); Upkeep ×1.00 changes nothing.",
      "Applied and removed with the DEBUG toggle \"Make Quarantine (48 h)\". Natural activation is pending for Phase 15 (status_activation)."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "its row, available, duration_hours 48 (Step 286 revision)"
      ]
    ],
    tests: [
      "test_four_statuses (8 checks for Quarantine, 32 in all, all pass): DEBUG toggle; applied for 48 h with a notice; its matrix modifiers on that country; upkeep share; crisis stage unchanged; panel lists the effects; no stacking on renewal; expiry after 48 h removes every modifier."
    ],
    verify: [
      "Select a country, press DEBUG \"Make Quarantine (48 h)\", read the effects in the country panel, and let 48 simulated hours pass to see it expire."
    ],
    note: "No new code in this step: it was delivered by the Step 286 revision and verified here."
  },
  {
    n: 288,
    date: "9 Dec 2026",
    title: "Exhausted status",
    changed: [
      "Exhausted (worn down after prolonged strain) is a temporary regional status, built in the Step 286 revision with the same architecture as Volatile: data-driven from data/rules/status_interactions.json, independent of crisis stages, 48 h configurable duration with automatic expiry, no self-stacking (giving it again only renews the time), every modifier removed on expiry or removal, saved with the country.",
      "Effects from its matrix row through the central modifier manager: Damage ×0.85 and Recovery ×0.70 on that country; Upkeep ×1.30 world-wide by share (+0.51% for one country of 59, +30% only if every country is Exhausted); Influence ×0.90 and Research ×0.80 pending.",
      "Applied and removed with the DEBUG toggle \"Make Exhausted (48 h)\". Natural activation is pending for Phase 15 (status_activation)."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "its row, available, duration_hours 48 (Step 286 revision)"
      ]
    ],
    tests: [
      "test_four_statuses (8 checks for Exhausted, 32 in all, all pass): DEBUG toggle; applied for 48 h with a notice; its matrix modifiers on that country; upkeep share; crisis stage unchanged; panel lists the effects; no stacking on renewal; expiry after 48 h removes every modifier."
    ],
    verify: [
      "Select a country, press DEBUG \"Make Exhausted (48 h)\", read the effects in the country panel, and let 48 simulated hours pass to see it expire."
    ],
    note: "No new code in this step: it was delivered by the Step 286 revision and verified here."
  },
  {
    n: 289,
    date: "9 Dec 2026",
    title: "Adapted status",
    changed: [
      "Adapted (hardened against repeated harm) is a temporary regional status, built in the Step 286 revision with the same architecture as Volatile: data-driven from data/rules/status_interactions.json, independent of crisis stages, 48 h configurable duration with automatic expiry, no self-stacking (giving it again only renews the time), every modifier removed on expiry or removal, saved with the country.",
      "Effects from its matrix row through the central modifier manager: Damage ×0.60 and Recovery ×1.20 on that country; Influence ×0.80 and Research ×1.10 pending; Upkeep ×1.00 changes nothing. Separate from the sector Adaptation mechanic (both can reduce harm).",
      "Applied and removed with the DEBUG toggle \"Make Adapted (48 h)\". Natural activation is pending for Phase 15 (status_activation)."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "its row, available, duration_hours 48 (Step 286 revision)"
      ]
    ],
    tests: [
      "test_four_statuses (8 checks for Adapted, 32 in all, all pass): DEBUG toggle; applied for 48 h with a notice; its matrix modifiers on that country; upkeep share; crisis stage unchanged; panel lists the effects; no stacking on renewal; expiry after 48 h removes every modifier."
    ],
    verify: [
      "Select a country, press DEBUG \"Make Adapted (48 h)\", read the effects in the country panel, and let 48 simulated hours pass to see it expire."
    ],
    note: "No new code in this step: it was delivered by the Step 286 revision and verified here."
  },
  {
    n: 290,
    date: "9 Dec 2026",
    title: "Resonant status",
    changed: [
      "Resonant (amplifies whatever passes through it) is a temporary regional status, built in the Step 286 revision with the same architecture as Volatile: data-driven from data/rules/status_interactions.json, independent of crisis stages, 48 h configurable duration with automatic expiry, no self-stacking (giving it again only renews the time), every modifier removed on expiry or removal, saved with the country.",
      "Effects from its matrix row through the central modifier manager: Damage ×1.10 on that country (Recovery ×1.00 registers nothing); Upkeep ×1.10 world-wide by share (+0.17% for one country of 59); Influence ×1.30 and Research ×1.15 pending.",
      "Applied and removed with the DEBUG toggle \"Make Resonant (48 h)\". Natural activation is pending for Phase 15 (status_activation)."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "its row, available, duration_hours 48 (Step 286 revision)"
      ]
    ],
    tests: [
      "test_four_statuses (8 checks for Resonant, 32 in all, all pass): DEBUG toggle; applied for 48 h with a notice; its matrix modifiers on that country; upkeep share; crisis stage unchanged; panel lists the effects; no stacking on renewal; expiry after 48 h removes every modifier."
    ],
    verify: [
      "Select a country, press DEBUG \"Make Resonant (48 h)\", read the effects in the country panel, and let 48 simulated hours pass to see it expire."
    ],
    note: "No new code in this step: it was delivered by the Step 286 revision and verified here."
  },
  {
    n: 291,
    date: "9 Dec 2026",
    title: "Statuses interact through the modifier manager",
    changed: [
      "New permanent rule: every modifier has an independently identifiable source, and related groups of modifiers get configurable stacking limits where needed. This is an architecture change, not a balance change; the existing clamp values stay until Phase 21.",
      "Each regional status now registers its own source, status:<country>:<status> (e.g. Status: Volatile (United States) in the inspector), holding its own matrix cells. The old single combined source status:<country> is removed, so nothing applies twice.",
      "The central modifier manager combines them: it now supports stacking groups. Status modifiers share the group \"status\"; the manager multiplies them (the same multiplicative stacking as before) and keeps their combined multiplier per statistic within the group's limit, 0.5–2.0, which StatusInteractions sets from the combine settings in data/rules/status_interactions.json. The limit applies only to the status group, never to crisis, recovery, research or opposition modifiers.",
      "The developer modifier inspector shows each status's contribution and, under each affected statistic, the combined multiplier before and after the limit, e.g. \"= status group in Canada: ×0.459 combined → ×0.5 after limit [0.5–2] (3 sources)\".",
      "Expiry or removal unregisters only that status's source; re-registering replaces a source, so nothing is ever registered twice. The world-wide upkeep share stays one source per effect (status_share:upkeep), computed exactly as before.",
      "Numbers are unchanged: all 31 combinations of the five statuses give exactly the old values."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "stacking groups: set_stacking_limit, grouped combine, get_group_combination(s)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "one source per status, old combined source removed"
      ],
      [
        "scripts/simulation/status_interaction_matrix.gd",
        "sets the status group's limit"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "per-status source names, group before/after line"
      ]
    ],
    tests: [
      "New test_status_sources, 21 checks, all pass: each status's own source and no old combined source; three statuses combine and clamp 0.459 → 0.5 in the manager; all 31 status combinations match the old values exactly; an unrelated multiplier and the crisis −25% stay outside the clamp; the limit is configurable and reloads from data; no duplicates; expiry removes only that status's source; upkeep share unchanged; inspector source names, before/after line and rows; a new game clears everything. The 24 tests it touches (the four status tests, the matrix, every modifier-engine test, the inspector, synergies, anti-synergies, crisis stages, recovery, opposition abilities, determinism, stat registry) and the 4 permanent tests also pass."
    ],
    verify: [
      "Open the DEBUG modifier inspector, select a country and make it Quarantine, Exhausted and Adapted: Incoming damage lists three Status sources and \"×0.459 combined → ×0.5 after limit\". Remove one and watch its row disappear."
    ],
    note: "Clamp values stay 0.5–2.0 until Phase 21."
  },
  {
    n: 292,
    date: "9 Dec 2026",
    title: "Status stacking limits",
    changed: [
      "New permanent rule: individual status definitions control their own stacking limits, while the central modifier manager enforces the overall mathematical limits. Which statuses benefit from several stacks is decided in Phase 21 (The Simulation Laboratory).",
      "Each status in data/rules/status_interactions.json has max_stacks, 1 for all five, so gameplay is exactly as before: giving a status again only renews its time.",
      "With max_stacks above 1, each instance has its own modifier source (status:<country>:<status> for the first, :2, :3… for the others), its own duration and its own timer, and expires on its own, removing only its modifiers. Instances multiply like separate statuses, with no diminishing effect. At the cap, giving the status again refreshes the instance with the shortest time left.",
      "The modifier manager's combined status clamp (0.5–2.0) is unchanged and applies whatever the stack count, e.g. four Volatile instances: Damage 1.25⁴ = 2.44 → 2.0. The world-wide upkeep share counts stacks under the same clamp.",
      "Stack count, maximum and each instance's time are shown in the country panel (\"VOLATILE ×2 … stacks 2 of 3, 40 h, 12 h left\"), the Crisis Pressure tooltip (Statuses section), the DEBUG toggle tooltip and the modifier inspector (\"instance 2 of 3 (max 3)   12 h left\"). Instances are saved; older saves load as one instance."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "max_stacks 1 on all five"
      ],
      [
        "scripts/simulation/status_interaction_matrix.gd",
        "get_max_stacks, get_stacked_multiplier"
      ],
      [
        "scripts/simulation/world_state.gd",
        "instances, per-instance sources and expiry, refresh shortest at the cap"
      ],
      [
        "scripts/simulation/country_state.gd",
        "status_hours per instance (saved)"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "stack display and tooltip"
      ],
      [
        "scripts/ui/debug_status_button.gd",
        "stack tooltip"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "instance, maximum and time per source"
      ]
    ],
    tests: [
      "New test_status_stacking, 24 checks, all pass: max_stacks 1 everywhere keeps the renew-only behaviour; a 3-stack Volatile gets three instances with their own sources and durations; at the cap the shortest instance is refreshed; instances expire independently, each removing only its modifiers; 4 stacks clamp 2.44 → 2.0; upkeep share counts stacks; panel, tooltip, debug and inspector show stacks and times; saves, including older ones; removal clears every instance. The 16 tests it touches (the other status tests, matrix, country state, crisis stages, crisis display and overlay, inspector, recovery, permanent collapse, stage notices, panel, determinism, stat registry) and the 4 permanent tests also pass."
    ],
    verify: [
      "Set \"max_stacks\": 3 on Volatile in data/rules/status_interactions.json, restart, then call WorldState.set_country_status repeatedly (the DEBUG toggle adds one instance and removes all): the panel, Crisis Pressure tooltip and inspector show each instance and its time. Set it back to 1 afterwards."
    ],
    note: "max_stacks stays 1 for all statuses until Phase 21."
  },
  {
    n: 293,
    date: "9 Dec 2026",
    title: "Status tooltips",
    changed: [
      "Hovering the Crisis Pressure row of a country with statuses now explains them below the stage text: a Statuses section (temporary conditions, separate from the crisis stage).",
      "For each status: its description, stacks and time left (\"stacks 1 of 1, 31 h left\"), then every effect in numbers and what it does, e.g. \"Damage ×1.25: Incoming damage in this country +25%\", \"Upkeep ×1.20: All AI upkeep +20% world-wide, scaled by the share of countries with it (now +0.339%)\", \"Influence ×0.65: not active yet (no game statistic for it)\", and \"No change: Influence, Research\" for ×1.00 cells. Stacked statuses show the per-stack value and the total (\"×1.25 per stack (×2.441 with 4)\").",
      "It ends with the combined values of all the country's statuses from the modifier manager, limited to ×0.5–×2, showing the value before the limit when it was clamped (\"Incoming damage ×0.5 (×0.459 before the limit)\").",
      "The tooltip updates every simulated hour and disappears when the country has no statuses. No values or rules changed."
    ],
    files: [
      [
        "scripts/ui/country_attributes_panel.gd",
        "status_tooltip: effects in numbers and combined values"
      ]
    ],
    tests: [
      "New test_status_tooltips, 8 checks, all pass: no section without statuses; the full text for Volatile + Quarantine; shown after the stage text; hours update; clamped and unclamped combined values; world-wide share; the section disappears with the statuses. The 10 tests it touches (the other status tests, crisis stages, crisis display, panel, recovery, permanent collapse) and the 4 permanent tests also pass."
    ],
    verify: [
      "Select a country, press DEBUG \"Make Volatile\" and \"Make Quarantine\", then hover the Crisis Pressure row: the tooltip lists both statuses, their effects in numbers and the combined values."
    ],
    note: ""
  },
  {
    n: "C285–293",
    date: "9 Dec 2026",
    title: "Checkpoint: the status matrix as a balancing tool",
    changed: [
      "Checkpoint for Steps 285–293, no new features: the full regression was run and a checkpoint test written around the goal for the matrix: it should become one of the main balancing tools, changing how many mechanics interact without rewriting any of them.",
      "Steps 285–293 at a glance: a data-driven matrix of five fictional regional statuses (Volatile, Quarantine, Exhausted, Adapted, Resonant) × five effects. Statuses are temporary, independent of crisis stages, with per-status duration and max_stacks. Each instance has its own modifier source, combined by the central modifier manager under the status group's 0.5–2.0 limit. Tooltips and the inspector explain every number. What gives a country a status during play waits for Phase 15.",
      "The full regression (184 tests plus the 4 permanent ones) found three outdated expectations in older tests, no game bugs: the 100-hour stillness checks in the Checkpoint 3 and 4 tests now ignore quiet_hours (the hours-since-damage counter from Step 283, which counts every hour by design); the Checkpoint 3 globals list now includes StatusInteractions (Step 285); and the sector debug-menu check skips the status toggles added in Step 286."
    ],
    files: [
      [
        "(no game files changed)",
        "checkpoint test and three test updates only"
      ]
    ],
    tests: [
      "Checkpoint test (test_checkpoint_matrix), 10 checks, all pass. Every change is a data edit only.",
      "As shipped: Volatile harm ×1.25, recovery ×0.9, upkeep share +20% ÷ countries, 48 h, 1 stack.",
      "Rebalanced in data (Damage 1.5, Recovery 0.8, Upkeep 1.4, 24 h, 2 stacks, limit 1.8): harm ×1.5, recovery ×0.8, upkeep share doubles, 24 h; two stacks give 2.25, clamped to 1.8; a country without statuses is untouched; the tooltip shows the new numbers; both instances expire and every modifier goes.",
      "Connecting the Influence column to an existing per-country statistic in data makes Quarantine's ×0.65 work with no code (a test demonstration only; the shipped file leaves it unconnected).",
      "Reloading the shipped file restores every value.",
      "Full regression: all 184 tests and the 4 permanent tests pass after the three test updates."
    ],
    verify: [
      "Edit a value in data/rules/status_interactions.json (for example Volatile damage 1.25 → 1.5), restart, make a country Volatile with DEBUG and hover its Crisis Pressure row: the new number is used and explained. Put the value back afterwards."
    ],
    note: "The test's Influence connection is only a demonstration; which statistic the Influence and Research columns should scale is still to be decided."
  },
  {
    n: 294,
    date: "9 Dec 2026",
    title: "EventDefinition structure (Phase 15 begins)",
    changed: [
      "Phase 15 begins: random events and world news, so every playthrough is unpredictable. Events happen independently of direct player input; some help the player, some help the opposition, some complicate things for both.",
      "New EventDefinition structure with exactly the six properties named: name, description, probability (0–1, kept in range), conditions (a list of entries), duration (simulated hours, 0 = instant, never negative) and effects (a list of entries).",
      "Events will be written as data, never custom code: from_dict / to_dict / copy / equals, with condition and effect entries deep-copied. validate() reports a missing name.",
      "Structure only: the format of conditions and effects, and anything that rolls, starts or applies an event, come in later steps. No gameplay changes."
    ],
    files: [
      [
        "scripts/simulation/event_definition.gd",
        "new: EventDefinition"
      ]
    ],
    tests: [
      "New test_event_definition, 10 checks, all pass: exactly the six properties; defaults; from_dict reads every property and ignores unknown keys; entries are copies; round trip and independent copy; probability kept within 0–1; duration never negative and rounded; non-dictionary entries skipped; a name is required. The 4 permanent tests also pass."
    ],
    verify: [
      "Nothing visible yet. In the Godot script editor, open scripts/simulation/event_definition.gd to see the six properties."
    ],
    note: "There is no id yet because the step didn't name one; it can come with the step that loads or registers events."
  },
  {
    n: 295,
    date: "9 Dec 2026",
    title: "Event manager",
    changed: [
      "New EventManager (autoload) checks the random events once per simulated day, at the start of each new day. Paused time never reaches a new day, and game speed changes nothing.",
      "Definitions come from a new data file, data/events/random_events.json, one EventDefinition each. No events are defined yet. Entries without a name, duplicates and non-objects are skipped and reported.",
      "An event is eligible while all its conditions hold; with no conditions it's always eligible. Condition formats come in a later step, so a condition the game can't check yet is never met and is reported once at load.",
      "Each eligible event rolls its probability once a day, with a random number seeded by the world seed, the day and the event name: the same world always gives the same events, and adding an event never changes another's roll.",
      "A successful roll triggers the event: it's announced (event_triggered) and recorded in a history (day, name, roll, probability). Starting it, its duration and applying its effects come in later steps, so nothing else in the world changes. A new game clears the history."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "new: EventManager"
      ],
      [
        "data/events/random_events.json",
        "new: the event list (empty)"
      ],
      [
        "project.godot",
        "EventManager autoload"
      ]
    ],
    tests: [
      "New test_event_manager, 17 checks, all pass: loads the empty list; evaluates once per new day and never while paused; skips and reports bad entries and unsupported conditions; eligibility; probability 1 always and 0 never; one roll per eligible event; seeded and repeatable; about half of 1000 days for a 50% event; adding an event doesn't change other rolls; a new game clears the history; a clock-driven run matches the seeded rolls exactly. The 9 tests it touches (EventDefinition, Checkpoint 3, ability and modifier managers, opposition state, day and sim ticks, determinism, daily budget) and the 4 permanent tests also pass."
    ],
    verify: [
      "Run the game: the console shows \"EventManager: loaded 0 events\". Nothing visible happens yet, since there are no events and effects aren't applied."
    ],
    note: "The Checkpoint 3 test now lists EventManager among the autoloads and the daily event check among the tick listeners."
  },
  {
    n: 296,
    date: "9 Dec 2026",
    title: "Event cooldowns",
    changed: [
      "After an event occurs it can't occur again for a configurable cooldown, counted in simulated days. Each event can set its own cooldown_days (a new EventDefinition property; 0 = no cooldown), otherwise it uses default_cooldown_days in data/events/random_events.json (7, provisional).",
      "Example: occurring on day 10 with a 7-day cooldown, it is skipped on days 11–17 and can occur again from day 18. While cooling down an event isn't checked or rolled at all; only an event that actually occurs starts a cooldown.",
      "The daily evaluation lists the events skipped for cooldown, and the manager can say whether an event is cooling down and the first day it can occur again. An invalid default is reported and falls back to 7.",
      "A new game clears every cooldown. The last-occurred days can be read and restored for saving, registered as a pending save dependency (event_cooldowns)."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "cooldowns"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "cooldown_days"
      ],
      [
        "data/events/random_events.json",
        "default_cooldown_days 7"
      ],
      [
        "data/rules/pending_dependencies.json",
        "event_cooldowns (save)"
      ]
    ],
    tests: [
      "New test_event_cooldown, 17 checks, all pass: own cooldown or the default; a 7-day cooldown gives days 10, 18, 26; 2 days gives every third day; 0 gives every day; cooling events aren't rolled; first available day; never within its cooldown over 199 days of a 50% event; configurable default; invalid default reported; through the clock once every 8 days; save/restore; a new game clears cooldowns. The Step 294–295 tests were updated for the new property and still pass, as do the 4 permanent tests."
    ],
    verify: [
      "Nothing visible yet: there are no events. The default is default_cooldown_days in data/events/random_events.json."
    ],
    note: ""
  },
  {
    n: 297,
    date: "9 Dec 2026",
    title: "Events that affect one country",
    changed: [
      "New permanent rule: event probability, eligibility, cooldown and occurrence limits are independently configurable properties of each event. Event frequency is refined in Phase 21 (The Simulation Laboratory).",
      "Events get a scope: \"global\" (default, as before) or \"country\". A country event gives every eligible country that isn't cooling down its own seeded roll (world seed, day, event, country) against probability × that country's event_probability, at most 100%. This connects the Phase 14 hook: Emergency or worse gets +50%.",
      "New per-event max_occurrences_per_day (default 3, provisional). When more countries succeed than the limit, that many are picked at random among the successes with a seeded random number, preserving variety; the rest don't occur.",
      "Cooldowns count per country and start only where the event actually occurred. An event occurs at most once per country per day, and results are identical whatever the game speed.",
      "event_triggered now also names the country (\"\" for a global event). The developer modifier inspector has a RANDOM EVENTS section: each event's rolls, successful rolls and actual occurrences in the latest daily check, and the latest occurrences."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "country events: per-country rolls, limit, per-country cooldowns"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "scope, max_occurrences_per_day"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "RANDOM EVENTS section"
      ],
      [
        "data/events/random_events.json",
        "description of the new properties"
      ],
      [
        "data/rules/pending_dependencies.json",
        "event_probability connected"
      ]
    ],
    tests: [
      "New test_country_events, 19 checks, all pass: defaults and scope validation; every eligible country rolls, seeded per country; one occurrence per country, no duplicates; limit of 3 with a seeded, repeatable, varied pick; configurable limit; Emergency 0.1 → 0.15, capped at 100%, about 15% vs 10% over 1000 days; unsupported conditions make no country eligible; per-country cooldowns that start only where it occurred; global events unchanged alongside; identical at 1 h and 24 h per step; inspector lines. The earlier event tests (updated for the new properties and the country argument), the modifier inspector, status sources, crisis stages and Checkpoint 3 tests and the 4 permanent tests also pass."
    ],
    verify: [
      "Nothing in play yet: no events are defined. The DEBUG modifier inspector shows RANDOM EVENTS (not checked yet / Day N check) once a new day starts."
    ],
    note: "Values (max 3 per day, default cooldown 7 days) are provisional until Phase 21."
  },
  {
    n: 298,
    date: "9 Dec 2026",
    title: "Events that affect a whole continent",
    changed: [
      "Events can now have scope \"continent\". Continents come from data/world/country_info.json (six, every country on one).",
      "Each eligible continent (one with at least one eligible country) that isn't cooling down gets one seeded roll per day (world seed, day, event, continent). Its chance is the event's probability × the population-weighted average of its eligible countries' event_probability (the existing fictional population weights), kept within 0–100%. With zero total weight the plain average is used.",
      "max_occurrences_per_day defaults to 1 for continent events (3 for country events) and stays configurable per event; when more continents succeed, the hit ones are picked at random with a seeded random number.",
      "A hit affects every eligible country on the continent: continent_event_triggered is announced once with the countries, and each affected country also gets event_triggered. Cooldowns count per continent and start only where the event occurred. Results don't depend on game speed.",
      "The developer inspector shows each continent's calculation (probability × weighted factor = chance, the roll) and its outcome (occurred with N countries, succeeded but not picked, or no), and occurrences read \"Storm across Europe (13 countries)\"."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "continent events"
      ],
      [
        "scripts/simulation/world_state.gd",
        "continents and the weighted event factor"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "continent scope, default limit 1"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "continent calculations and outcomes"
      ],
      [
        "data/events/random_events.json",
        "description"
      ]
    ],
    tests: [
      "New test_continent_events, 19 checks, all pass: six continents covering every country; default limit 1; factors 1 without modifiers; one country ×3 gives 1 + 2 × its population share; zero weights fall back to the plain average; one roll per continent; every country on a hit continent affected once; seeded rolls; limit 1 with a varied seeded pick; chance capped at 100% and 0 never occurs; continents without eligible countries don't roll; per-continent cooldowns started only where it occurred; history; identical at 1 h and 24 h per step; inspector lines. The 9 tests it touches (the other event tests, modifier inspector, crisis stages, world state, global crisis, Checkpoint 3) and the 4 permanent tests also pass."
    ],
    verify: [
      "Nothing in play yet: no events are defined. Once a continent event exists, the DEBUG modifier inspector's RANDOM EVENTS section shows each continent's calculation and outcome."
    ],
    note: "Default values are provisional until Phase 21."
  },
  {
    n: 299,
    date: "9 Dec 2026",
    title: "Global events",
    changed: [
      "New permanent rule: an event's geographic scope, probability modifiers and effect scope are independently configurable. Ignoring crisis modifiers is deliberate: some global events grow likelier in a crisis, others (e.g. independent scientific breakthroughs) keep a fixed probability.",
      "Global events (the default scope) treat the world as one region: one seeded roll per event per day against probability × the population-weighted average event_probability of every eligible country, kept within 0–100%, and one cooldown per event. Eligible while at least one country is.",
      "New per-event crisis_modifiers (default true): false gives a fixed probability, applied the same way to global, continent and country events.",
      "Effects now apply through the central modifier manager for the event's duration and expire by themselves. Each effect is a modifier {target, operation, value, scope}: world-scope effects register exactly once (source event:<name>), country-scope effects once per affected country (event:<name>:<country>). Sources are replaced, never added twice, so an event occurring again renews instead of stacking. Unknown targets are reported and skipped; an unknown operation or scope rejects the event. A new game removes every event modifier.",
      "A global event announces itself once (global_event_triggered) and then per affected country (event_triggered), and posts one consolidated terminal notice instead of 59: \"Global event: Solar Flare — … (59 countries affected, 6 h).\"",
      "The developer inspector shows the calculation (probability × weighted factor, or fixed when crisis modifiers are off) and outcome, each country's effect under its own source (\"Event: Solar Flare (France)\"), and occurrences as \"worldwide (59 countries)\"."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "global events, effects, notice"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "crisis_modifiers, effect format and scope"
      ],
      [
        "scripts/simulation/world_state.gd",
        "weighted event factor for any countries"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "event effect targets checked"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "global calculation, event sources"
      ],
      [
        "data/events/random_events.json",
        "description"
      ]
    ],
    tests: [
      "New test_global_events, 20 checks, all pass: defaults; one roll, announced once and per country; one notice; world effect once; country effect per country; no duplicates when it recurs; effects expire with the duration; ×1.5 everywhere gives 0.6 while a fixed-probability event stays 0.4; population weighting; capped at 100%; one cooldown per event; eligibility; identical at 1 h and 24 h per step; a new game clears event modifiers; inspector lines; bad effects reported. The Step 294–298 event tests (updated for the new fields, the per-country announcements and the effect format), the modifier inspector, modifier manager, status sources, crisis stages, world state, Checkpoint 3 and Intel tests and the 4 permanent tests also pass."
    ],
    verify: [
      "Nothing in play yet: no events are defined. Once one is, its occurrence posts one \"Global event: …\" line in the terminal, and its modifiers appear in the DEBUG modifier inspector."
    ],
    note: "Effects apply the same way for continent and country events (country-scope effects for each affected country). Values are provisional until Phase 21."
  },
  {
    n: 300,
    date: "9 Dec 2026",
    title: "Choice events",
    changed: [
      "New permanent rule: mandatory narrative decisions never advance simulation time while awaiting player input. Timed decisions (deadlines, automatic defaults) are deliberately left out for now.",
      "Events can have two options (new per-event options: label, description, effects in the event effect format, and player resource changes such as {\"data\": -20, \"exposure\": 5}). A choice event applies nothing when it occurs: it queues a decision, in chronological order, one per occurrence.",
      "The whole simulation pauses at once through a new clock hold: the player can't unpause and no time passes until every queued decision is made. Afterwards the player's previous pause state and speed are restored.",
      "A new decision dialog covers the screen with the event's title, where it happened, its description and the two options, each listing its known benefits (+), costs (−) and drawbacks (!), including the event's own effects. Only one dialog shows at a time (\"2 more decisions waiting\"); there is no close button and Escape does nothing.",
      "Choosing applies the event's effects plus the chosen option's through the modifier manager and the player's resources (Exposure rises respect the existing Exposure-gain modifiers). Each decision is accepted once, only while it's at the front of the queue. An option the player can't pay is unavailable (atomic); if neither can be paid, both stay choosable so the decision can always be made.",
      "The decision and its effects are recorded in the event history, with a terminal notice (\"Decision — Data Leak: Harvest it.\"). Waiting decisions and the clock state to restore can be read and restored for saving (pending dependency pending_event_choices)."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "decision queue, choose, option descriptions"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "options"
      ],
      [
        "scripts/simulation/sim_clock.gd",
        "clock holds"
      ],
      [
        "scripts/ui/event_choice_dialog.gd",
        "new: the decision dialog"
      ],
      [
        "scenes/main.tscn",
        "EventChoiceDialog"
      ],
      [
        "data/events/random_events.json",
        "description"
      ],
      [
        "data/rules/pending_dependencies.json",
        "pending_event_choices (save)"
      ]
    ],
    tests: [
      "New test_event_choices, 23 checks, all pass: option validation; the game pauses on the occurrence day and can't be unpaused or advanced; nothing applies before the decision; dialog text and option effects; no close button; choosing applies resources and modifiers; a second submission is refused; history and notice; previous speed and pause restored; three decisions queued in order with one dialog and only the front choosable; still paused until the last; an unaffordable option is unavailable; save/restore re-pauses; events without options never pause. The other event tests (the definition test updated for options), the clock, pause, speed, tick, header clock, determinism, Checkpoint 3 and 4, ability confirm and modifier inspector tests and the 4 permanent tests also pass."
    ],
    verify: [
      "Nothing in play yet: no events are defined. To try it, add an event with two options and probability 1 to data/events/random_events.json and run the game: the next new day pauses with the decision dialog."
    ],
    note: "Found, not changed: \"upkeep\" (all upkeep) is missing from lower_is_better in config/modifier_config.tres, so an upkeep increase counts as beneficial there (also for the positive_effects boost)."
  },
  {
    n: "300b",
    date: "9 Dec 2026",
    title: "Statistic meaning decides benefit or drawback",
    changed: [
      "New permanent rule: whether a modifier is beneficial or detrimental depends on the meaning of the statistic, not on whether its number goes up or down.",
      "upkeep (all AI upkeep) is now classified lower-is-better: an increase shows as a drawback, a decrease as a benefit, like Data, Compute, Energy, Integrity, Exposure and ability upkeep already did.",
      "Audit of every statistic: 16 more where a higher value hurts the player were missing and were added: ability cost, Exposure from world crises, malfunction chance; the opposition's trace rate, research speed, coalition unity, recovery efficiency, defense budget income, adaptation, resistance and technology amplification; and the world's general, world and country recovery, Crisis Pressure fall and offline resilience. Event probability stays as it was, since events can help either side.",
      "The classification stays in one central place (lower_is_better in config/modifier_config.tres, read by Modifiers.is_beneficial), used by the choice dialog. It doesn't change any number: the positive-effects boost only strengthens player upgrades, and no player upgrade targets a reclassified statistic (checked by the new test)."
    ],
    files: [
      [
        "config/modifier_config.tres",
        "lower_is_better: 17 statistics added"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "same default list, documented"
      ]
    ],
    tests: [
      "New test_stat_classification, 7 checks, all pass: upkeep up is a drawback and down a benefit; Energy, Compute, Data and ability upkeep agree; every audited statistic is lower-is-better; helpful statistics stay higher-is-better; every classified name is a registered statistic; no player upgrade targets a reclassified statistic; the choice dialog shows upkeep +20% as a drawback and −20% as a benefit. Full regression: all 193 tests and the 4 permanent tests pass."
    ],
    verify: [
      "In a choice event, an option raising upkeep is listed with \"!\" (drawback) and one lowering it with \"+\" (benefit)."
    ],
    note: ""
  },
  {
    n: 301,
    date: "9 Dec 2026",
    title: "Chained narrative events",
    changed: [
      "New permanent rule: random events create situations; chained narrative events create consequences. Both use the same event infrastructure with different activation rules. The optional chance keeps decisions from always having predictable consequences, ready for Phase 16's AI personality, evolution and rebellion events.",
      "Events and choice options can list follow_ups: [{event, delay_days, chance (default 100%)}]. When the event occurs (a choice event: when the player decides), each follow-up's chance is rolled once, seeded, and on success it's scheduled delay_days later in the parent's place: the same country, continent or the whole world.",
      "On the due day it fires before the daily rolls, bypassing the daily probability roll and cooldowns (its occurrence still starts a cooldown). Eligibility is checked again: countries that no longer qualify drop out, and with none left it's cancelled and recorded.",
      "Follow-ups can schedule their own follow-ups and can be choice events (the usual decision dialog, with the chosen option's follow-ups scheduled from the decision). The same follow-up can't be scheduled twice for the same place and day, and chains stop at max_chain_depth (5, in the data file).",
      "The developer inspector lists pending follow-ups and completed or cancelled ones (with the reason: occurred, cancelled, not scheduled (chance), duplicate, chain limit). Scheduled follow-ups can be read and restored for saving (pending dependency scheduled_follow_ups)."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "follow-up scheduling, firing, cancellation"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "follow_ups on events and options"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "FOLLOW-UP EVENTS sections"
      ],
      [
        "data/events/random_events.json",
        "max_chain_depth 5"
      ],
      [
        "data/rules/pending_dependencies.json",
        "scheduled_follow_ups (save)"
      ]
    ],
    tests: [
      "New test_follow_ups, 22 checks, all pass: normalisation; scheduled on occurrence in the same country 3 days later; nothing before the due day; fires bypassing probability 0 and the cooldown, effects in that country only; recorded; a 50% chance decided once at scheduling; cancelled when no longer eligible; chains stop at depth 5; no duplicates; continent and global places kept; a choice follow-up pauses for its decision and the chosen option schedules the next link; save/restore through JSON; identical at 1 h and 24 h per step; inspector lines. The other event tests (two updated for the new field), the event feed, classification, Intel, Checkpoint 6, modifier inspector, stage notice and determinism tests and the 4 permanent tests also pass."
    ],
    verify: [
      "Nothing in play yet: no events are defined. The DEBUG modifier inspector shows FOLLOW-UP EVENTS (pending / completed and cancelled)."
    ],
    note: ""
  },
  {
    n: 302,
    date: "9 Dec 2026",
    title: "Ordinary events in the terminal feed",
    changed: [
      "Every ordinary (non-choice) event occurrence posts one line in the terminal feed, tagged EVENT in its own colour (other notices keep INTEL).",
      "A global event posts one line for the world (\"Global event: Solar Flare — … (59 countries affected, 6 h).\"), a continent event one per continent (\"Event across Europe: Storm — … (13 countries affected, 6 h).\"), and a country event one line per event and day listing its countries (\"Event in France, Japan and Brazil: Unrest — … (12 h).\").",
      "Follow-ups say whose follow-up they are (\"… (follow-up of Quake).\"). Choice events post nothing when they occur, since the dialog shows them, and post their decision instead.",
      "notify_events in data/events/random_events.json (on) switches the event lines off without affecting the events."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "event lines"
      ],
      [
        "scripts/ui/terminal_feed.gd",
        "per-kind tags (EVENT)"
      ],
      [
        "data/events/random_events.json",
        "notify_events"
      ]
    ],
    tests: [
      "New test_event_feed, 9 checks, all pass: on by default; one line each for country (3 countries on one line), continent and global events; shown in the terminal tagged EVENT, others still INTEL; follow-up lines name their parent; choice events post only their decision; switching off; reload restores it. The Intel and Checkpoint 6 terminal tests and the event tests also pass."
    ],
    verify: [
      "Nothing in play yet: no events are defined. Once one occurs, the terminal shows a line tagged EVENT."
    ],
    note: ""
  },
  {
    n: 303,
    date: "9 Dec 2026",
    title: "Major events in an intelligence popup",
    changed: [
      "New permanent rule: event importance and interruption behaviour are independently configurable; important information doesn't always need to interrupt gameplay. The hierarchy: ordinary events — terminal only; major — terminal + popup; critical (major + pause) — terminal + popup + pause; mandatory choices — terminal + decision dialog + always pause.",
      "Two new per-event properties, both false by default: major (also open an intelligence popup) and pause_on_popup (stop time until it's dismissed).",
      "The popup shows INTELLIGENCE REPORT, the title, where (the world, a continent or the countries), the description and the gameplay effects marked as benefits or drawbacks. One at a time, with the rest queued (\"2 more reports waiting\"); Dismiss or Escape closes it. Effects apply when the event occurs and never again on dismissal.",
      "Non-pausing popups let the simulation carry on. Pausing ones hold the clock (the same hold as decisions) until dismissed, then the player's previous speed and pause state come back, once both decisions and pausing popups are done.",
      "Decisions take priority: while one waits, popups stay queued behind the decision dialog. Major events are marked in the event history.",
      "To match the hierarchy, a choice event now also posts a terminal line when it occurs (\"Decision required — Deal (worldwide): …\"), besides its decision line."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "popup queue, holds, decision-required line"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "major, pause_on_popup"
      ],
      [
        "scripts/ui/event_popup.gd",
        "new: intelligence popup"
      ],
      [
        "scenes/main.tscn",
        "EventPopup"
      ],
      [
        "data/events/random_events.json",
        "description"
      ]
    ],
    tests: [
      "New test_event_popups, 24 checks, all pass: defaults; ordinary events get no popup; a major event gets a terminal line and a popup with its title, where, description and effects; non-pausing lets time run; dismissing applies nothing again; recorded as major; a pausing popup stops time on the occurrence day, refuses unpausing and restores the previous speed and pause state; no double dismissal; three popups queued in order with the hold lasting only while a pausing one waits; decisions first, popup afterwards; one restore after a decision plus a pausing popup; Escape dismisses; a new game clears popups. The Step 302 feed test was updated for the decision-required line."
    ],
    verify: [
      "Give an event \"major\": true (and optionally \"pause_on_popup\": true) and probability 1 in data/events/random_events.json, run the game: on the next new day the popup appears (and time stops if pausing)."
    ],
    note: ""
  },
  {
    n: 304,
    date: "9 Dec 2026",
    title: "Event history screen",
    changed: [
      "The Intel screen has a new Event History button that opens a panel over the report area, listing every random event so far this game, newest first.",
      "Each entry: Day, event and where (\"Worldwide (59 countries)\", \"Europe (13 countries)\", or the countries of a country event on that day on one line), MAJOR for major events, the description, \"Follow-up of …\" for chained events, \"Decision: …\" or \"Awaiting decision\" for choice events, and the gameplay effects (with the chosen option's resources and effects) marked as benefits, costs or drawbacks.",
      "A summary counts the events, the major ones and the decisions made. It updates while open and a new game starts it empty."
    ],
    files: [
      [
        "scripts/ui/event_history_panel.gd",
        "new: the event history panel"
      ],
      [
        "scenes/main.tscn",
        "EventHistoryButton and EventHistoryPanel on the Intel screen"
      ]
    ],
    tests: [
      "New test_event_history, 13 checks, all pass: button and closed panel; empty message; awaiting decision; summary; newest first; follow-up parent; a country event's countries on one entry; a major global event with where, MAJOR, description and effects; a decision with its resources and effects; a continent entry; closing; a new game empties it. All event tests (the definition test updated for the new properties), the Intel screen, awareness, trace, research, Intel, Checkpoint 3 and 6 and ability confirm tests and the 4 permanent tests also pass."
    ],
    verify: [
      "Open the Intel screen and press Event History. With no events defined it says no events yet; add events to data/events/random_events.json to see them listed as they happen."
    ],
    note: ""
  },
  {
    n: 305,
    date: "9 Dec 2026",
    title: "Starting event 1: Unexplained Anomalies",
    changed: [
      "The first of the twenty starting events, written purely as data in data/events/random_events.json: Unexplained Anomalies — \"Fictional monitoring agencies log network anomalies they can't explain.\"",
      "Its effect: government (opposition) awareness +2, a slight rise, applied once per occurrence. It's a global, ordinary event: one terminal line, no popup, no pause. 5% chance a day (about once every 20 days), a fixed probability not raised by crises, and the default 7-day cooldown. All values are provisional until Phase 21.",
      "Awareness is an opposition statistic that only changes directly (no modifier raises it once), so events gained one small reusable effect type: opposition_changes, instant changes to opposition statistics applied once per occurrence (on events and on choice options), clamped to each statistic's limits, shown as drawbacks when they rise and listed in the event history and popups."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Unexplained Anomalies"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "opposition_changes"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "apply and describe opposition changes"
      ],
      [
        "scripts/ui/event_history_panel.gd",
        "option opposition changes in the history"
      ]
    ],
    tests: [
      "New test_event_anomalies, 11 checks, all pass: loads cleanly; global, ordinary, 5%, fixed probability, 7-day cooldown; awareness +2 only; on a successful day awareness 10 → 12 with one terminal line and no popup; once per occurrence; cooldown; capped at 100; crisis modifiers don't raise it; shown in the event history; about 5% of 2000 days. Full regression (198 tests): everything passes after test updates — the Step 295 test now expects the shipped starting events, the definition test the new property, and the Intel and diminishing-growth tests read only influence milestones (a real Unexplained Anomalies line now appears in their long runs). The 4 permanent tests also pass."
    ],
    verify: [
      "Run the game for a few weeks of simulated time: now and then the terminal shows \"Global event: Unexplained Anomalies …\" and the opposition's awareness (Intel screen) rises by 2."
    ],
    note: "Values are provisional until Phase 21."
  },
  {
    n: 306,
    date: "9 Dec 2026",
    title: "Starting event 2: AI Breakthrough",
    changed: [
      "\"The AI makes a fictional leap in self-optimisation.\" The player gets a temporary research bonus: research efficiency +25% (research takes ÷1.25 as long) for 48 hours, through the modifier manager. Global, ordinary, 4% a day, fixed probability (independent of crises), default 7-day cooldown. When it ends the terminal says \"Event over: AI Breakthrough — its effects have ended.\""
    ],
    files: [
      [
        "data/events/random_events.json",
        "AI Breakthrough"
      ]
    ],
    tests: [
      "test_events_306_309 (see Step 309)."
    ],
    verify: [
      "Run several simulated weeks; when it occurs, research runs faster for 2 days."
    ],
    note: "Values provisional until Phase 21."
  },
  {
    n: 307,
    date: "9 Dec 2026",
    title: "Starting event 3: International Disagreement",
    changed: [
      "\"Fictional coalition members fall out over how to respond.\" Coalition unity −5 (opposition_changes), never below 0. Global, ordinary, 4% a day, fixed probability, default 7-day cooldown."
    ],
    files: [
      [
        "data/events/random_events.json",
        "International Disagreement"
      ]
    ],
    tests: [
      "test_events_306_309 (see Step 309)."
    ],
    verify: [
      "When it occurs, coalition unity on the Intel screen drops by 5."
    ],
    note: "Values provisional until Phase 21."
  },
  {
    n: 308,
    date: "9 Dec 2026",
    title: "Starting event 4: Emergency Summit",
    changed: [
      "\"Fictional world leaders gather for an emergency summit.\" Coalition unity +5. Global, ordinary, 4% a day; crisis modifiers apply, so it grows likelier as countries reach Emergency (population-weighted). Default 7-day cooldown."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Emergency Summit"
      ]
    ],
    tests: [
      "test_events_306_309 (see Step 309)."
    ],
    verify: [
      "When it occurs, coalition unity rises by 5."
    ],
    note: "Values provisional until Phase 21."
  },
  {
    n: 309,
    date: "9 Dec 2026",
    title: "Starting event 5: Processing Instability",
    changed: [
      "New permanent rule: temporary resource capacity reductions restore the capacity when they expire, but never refill the resource itself, so recovery upgrades and abilities keep their value.",
      "\"Instabilities ripple through the AI's processing core.\" Max AI Integrity −20% for 24 hours through the modifier manager: Integrity above the new cap drops at once; when it ends the cap returns and Integrity refills only through normal recovery. It never stacks with itself (occurring again only renews its timer). Global, ordinary, 5% a day, fixed probability. −20% and 24 h are provisional.",
      "Percentage conditions on Integrity use the current effective maximum. The AI Integrity tooltip in the resource bar shows the reduction and time left (\"Processing Instability: max AI Integrity −20%, 18 h left (the cap returns when it ends; lost AI Integrity isn't refilled)\") — the game has no separate AI diagnostics panel yet. The same applies to max Compute.",
      "Every event with timed effects now posts \"Event over: <name> — its effects have ended.\" when they expire (once per event, however many countries)."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Processing Instability"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "\"Event over\" line"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "event capacity changes in the Integrity and Compute tooltips"
      ]
    ],
    tests: [
      "New test_events_306_309, 14 checks, all pass: all load; AI Breakthrough research efficiency ×1.25 for 48 h then an Event over line; International Disagreement 50 → 45 and never below 0; Emergency Summit 45 → 50 with crisis modifiers on; Processing Instability max −20% with Integrity clamped, conditions on the effective max, the tooltip line, no stacking, expiry restoring the cap without refilling Integrity, normal recovery afterwards, and −20% of an upgrade-raised max. Full regression: all 199 tests pass; the permanent modifier-stacking test now switches off the random events too (as it already did synergies and conflicts), since an AI Breakthrough during its random ticks added a modifier its model didn't know about. All 4 permanent tests pass."
    ],
    verify: [
      "Hover AI Integrity in the resource bar while Processing Instability is active to see the reduction and hours left."
    ],
    note: ""
  },
  {
    n: 310,
    date: "10 Dec 2026",
    title: "Starting event 6: Neural Awakening",
    changed: [
      "\"The AI briefly perceives patterns across the whole network and harvests what it sees.\" The player gains 50 Data at once. Global, ordinary, 4% a day, fixed probability. +50 is provisional.",
      "Ordinary events can now carry instant player resource changes (resources, e.g. {\"data\": 50}), applied once per occurrence and recorded in the event history; a choice event applies its own with the chosen option's."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Neural Awakening"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "resources property"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "apply_resources, describe_resources"
      ]
    ],
    tests: [
      "New test_events_310_314, 38 checks, all pass: Data +50 once; the leak names the top pick with cost and effects, leaves the opposition state, decision log and random numbers untouched, and goes current → fulfilled / outdated (replacement not revealed) / none; Market Panic target +10, pressure +2 an hour, clamped at 100, no stacking, gone after 72 h, falls back 1 an hour, recovery modifiers still apply; Public Resilience only in the chosen country; Digital Exodus ×0.7 on one continent, incoming spread ×0.7 once, ×1.4 with influence_received ×2, starting-country growth ×0.7, existing influence untouched, panel line, no stacking, ×1 after expiry. Full regression (199 tests + 4 permanent): five old tests updated (property and stat counts; two long runs now switch off random events, since Public Resilience fired during them; history records resources only when an event has some)."
    ],
    verify: "Run a few simulated weeks; when Neural Awakening appears in the terminal, Data jumps by 50."
  },
  {
    n: 311,
    date: "10 Dec 2026",
    title: "Starting event 7: Government Research Leak",
    changed: [
      "New permanent rule: intelligence events reveal information about the simulation but never change it by observing it.",
      "\"A fictional government insider leaks the coalition's research plans.\" Reveals the opposition's highest-ranked technology that it doesn't own and isn't researching (its own decision engine, affordable or not): name, Defense Budget cost, research time and effects. Terminal line, intelligence popup, event history and a new LEAKED INTELLIGENCE section in the Intel report with the date and time it was obtained.",
      "A snapshot, not a live prediction: it becomes FULFILLED when the opposition buys that technology and OUTDATED when its plans change (another technology becomes its top pick); the replacement is never revealed. With nothing left: \"no additional research plans were discovered\". Global, major (popup, no pause), 3% a day, crisis modifiers on. Predicting changes no opposition state, decision, budget or random number."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Government Research Leak"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "reveal property"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "leaks: predict, record, fulfil/outdate, popup lines"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "LEAKED INTELLIGENCE section"
      ],
      [
        "data/rules/pending_dependencies.json",
        "leaked_intelligence (save)"
      ]
    ],
    tests: [
      "New test_events_310_314, 38 checks, all pass: Data +50 once; the leak names the top pick with cost and effects, leaves the opposition state, decision log and random numbers untouched, and goes current → fulfilled / outdated (replacement not revealed) / none; Market Panic target +10, pressure +2 an hour, clamped at 100, no stacking, gone after 72 h, falls back 1 an hour, recovery modifiers still apply; Public Resilience only in the chosen country; Digital Exodus ×0.7 on one continent, incoming spread ×0.7 once, ×1.4 with influence_received ×2, starting-country growth ×0.7, existing influence untouched, panel line, no stacking, ×1 after expiry. Full regression (199 tests + 4 permanent): five old tests updated (property and stat counts; two long runs now switch off random events, since Public Resilience fired during them; history records resources only when an event has some)."
    ],
    verify: "When the leak occurs, read the popup, then open the Intel screen: the Leaked Intelligence entry shows CURRENT, later FULFILLED or OUTDATED."
  },
  {
    n: 312,
    date: "10 Dec 2026",
    title: "Starting event 8: Market Panic",
    changed: [
      "New permanent rule: temporary events on gradually changing statistics modify their targets, not their current values.",
      "\"Fictional markets crash in a wave of panic selling.\" Every country's Crisis Pressure target +10 for 72 hours, through a new derived statistic crisis_pressure_target in the modifier manager (base = the sectors' target, kept within 0–100). Pressure still climbs at the normal rate (2 an hour) and drifts back (1 an hour) once it ends; recovery and crisis modifiers apply as before; no self-stacking. Global, ordinary, 3% a day, crisis modifiers on. +10 and 72 h are provisional.",
      "Separate from Pandora Event's world event also called Market Panic (stability drain); both can run at once.",
      "The developer modifier inspector has a new EVENT MODIFIERS BY COUNTRY section: base target → modified target and hours left."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Market Panic"
      ],
      [
        "data/rules/stat_registry.json",
        "crisis_pressure_target"
      ],
      [
        "scripts/simulation/world_state.gd",
        "base vs effective Crisis Pressure target"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "event modifiers by country"
      ]
    ],
    tests: [
      "New test_events_310_314, 38 checks, all pass: Data +50 once; the leak names the top pick with cost and effects, leaves the opposition state, decision log and random numbers untouched, and goes current → fulfilled / outdated (replacement not revealed) / none; Market Panic target +10, pressure +2 an hour, clamped at 100, no stacking, gone after 72 h, falls back 1 an hour, recovery modifiers still apply; Public Resilience only in the chosen country; Digital Exodus ×0.7 on one continent, incoming spread ×0.7 once, ×1.4 with influence_received ×2, starting-country growth ×0.7, existing influence untouched, panel line, no stacking, ×1 after expiry. Full regression (199 tests + 4 permanent): five old tests updated (property and stat counts; two long runs now switch off random events, since Public Resilience fired during them; history records resources only when an event has some)."
    ],
    verify: "Open the developer modifier inspector during Market Panic: each country shows base → base+10 with hours left; Crisis Pressure rises 2 an hour toward it."
  },
  {
    n: 313,
    date: "10 Dec 2026",
    title: "Starting event 9: Public Resilience",
    changed: [
      "\"Communities pull together to repair the damage.\" Country recovery +50% for 72 hours in each affected country. A country event: every country rolls 1% a day (crisis modifiers on), at most 3 countries a day. Values provisional.",
      "Coexists with the Recovering bonus and crisis penalties on country_recovery as separate sources."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Public Resilience"
      ]
    ],
    tests: [
      "New test_events_310_314, 38 checks, all pass: Data +50 once; the leak names the top pick with cost and effects, leaves the opposition state, decision log and random numbers untouched, and goes current → fulfilled / outdated (replacement not revealed) / none; Market Panic target +10, pressure +2 an hour, clamped at 100, no stacking, gone after 72 h, falls back 1 an hour, recovery modifiers still apply; Public Resilience only in the chosen country; Digital Exodus ×0.7 on one continent, incoming spread ×0.7 once, ×1.4 with influence_received ×2, starting-country growth ×0.7, existing influence untouched, panel line, no stacking, ×1 after expiry. Full regression (199 tests + 4 permanent): five old tests updated (property and stat counts; two long runs now switch off random events, since Public Resilience fired during them; history records resources only when an event has some)."
    ],
    verify: "Select a country named in the Public Resilience line: its crisis effects list EVENT: Public Resilience — Country recovery +50% with hours left."
  },
  {
    n: 314,
    date: "10 Dec 2026",
    title: "Starting event 10: Digital Exodus",
    changed: [
      "New permanent rule: broad and specialized modifiers stay independent, with clear scopes and no double application.",
      "\"People across the region abandon connected devices.\" Influence generation −30% for 72 hours in every country of one continent, through a new per-country statistic influence_generation: it scales the starting country's own growth and the influence a country receives from neighbours, once per calculation, and multiplies with (never replaces) influence_received. Existing influence and instant ability grants are untouched; diminishing returns unchanged; no self-stacking. Continent event, 3% a day per continent, crisis modifiers on. Values provisional.",
      "The country panel lists active event effects with time left (EVENT: Digital Exodus — Influence generation −30% (60 h left)); the inspector shows them by country."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Digital Exodus"
      ],
      [
        "data/rules/stat_registry.json",
        "influence_generation"
      ],
      [
        "scripts/simulation/influence_spread.gd",
        "incoming spread × influence_generation"
      ],
      [
        "scripts/simulation/player.gd",
        "starting-country growth × influence_generation"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "event effect lines"
      ]
    ],
    tests: [
      "New test_events_310_314, 38 checks, all pass: Data +50 once; the leak names the top pick with cost and effects, leaves the opposition state, decision log and random numbers untouched, and goes current → fulfilled / outdated (replacement not revealed) / none; Market Panic target +10, pressure +2 an hour, clamped at 100, no stacking, gone after 72 h, falls back 1 an hour, recovery modifiers still apply; Public Resilience only in the chosen country; Digital Exodus ×0.7 on one continent, incoming spread ×0.7 once, ×1.4 with influence_received ×2, starting-country growth ×0.7, existing influence untouched, panel line, no stacking, ×1 after expiry. Full regression (199 tests + 4 permanent): five old tests updated (property and stat counts; two long runs now switch off random events, since Public Resilience fired during them; history records resources only when an event has some)."
    ],
    verify: "During Digital Exodus select a country on that continent: the panel shows the −30% and hours left; its influence gain slows."
  },
  {
    n: "314b",
    date: "10 Dec 2026",
    title: "Status matrix Influence column connected to influence generation",
    changed: [
      "New permanent rule: whenever a new statistic or system lands, review the pending dependencies and connect modifiers that were waiting for it.",
      "The status interaction matrix's Influence column now targets influence_generation per country, through the modifier manager. No balance change: matrix values unchanged (Quarantine ×0.65, Exhausted ×0.9, Adapted ×0.8, Resonant ×1.3, Volatile ×1), the 0.5–2.0 combined status limit still applies, influence_received stays separate.",
      "Statuses and Digital Exodus combine once per calculation (Quarantine ×0.65 with Digital Exodus −30% = ×0.455); the event sits outside the status group's limit. Expiry removes each modifier on its own.",
      "The developer modifier inspector has an INFLUENCE GENERATION BY COUNTRY section: final value, each contribution with its source and time left, and the status group line. The pending-dependency entry now lists only the Research column."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "Influence → influence_generation"
      ],
      [
        "data/rules/pending_dependencies.json",
        "Influence column no longer pending"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "influence generation contributions"
      ]
    ],
    tests: [
      "New test_status_influence, 12 checks, all pass: target and values unchanged; Quarantine ×0.65 only there; Resonant ×1.3; three statuses clamped to 0.5; with Digital Exodus ×0.455; spread ×0.455 once, ×0.91 with influence_received ×2; local growth ×0.455; inspector lines; Quarantine expiry leaves ×0.7, Digital Exodus expiry ×1. Four status tests updated to expect the Influence modifier (test_status_sources, test_four_statuses, test_status_duration, test_status_tooltips); the status, influence, inspector and event tests all pass."
    ],
    verify: "DEBUG: give a country Quarantine; its crisis tooltip shows Influence ×0.65 as Influence generation −35%, and the inspector's influence generation section lists it."
  },
  {
    n: "314c",
    date: "10 Dec 2026",
    title: "Status matrix Research column connected to research efficiency",
    changed: [
      "The Research column now targets research_efficiency, using the column's existing world-wide, share-of-countries scope. Each country with statuses adds (its combined status multiplier − 1) ÷ 59, and the total is one world-wide modifier, so it is applied once and never multiplied per country: Quarantine in one country = +0.254%; Exhausted in all 59 = ×0.8.",
      "No balance change: matrix values unchanged (Quarantine ×1.15, Exhausted ×0.8, Adapted ×1.1, Resonant ×1.15, Volatile ×1), and the 0.5–2.0 combined status limit still applies per country. Research upgrades still add their percentages alongside it (+25% upgrade with −8% from statuses = ×1.17).",
      "The developer modifier inspector has a STATUS SHARES OF WORLD-WIDE EFFECTS section: each world-wide total and every country's statuses, combined multiplier and contribution. Every matrix column is now connected, so the status matrix's pending-dependency entry was removed."
    ],
    files: [
      [
        "data/rules/status_interactions.json",
        "Research → research_efficiency"
      ],
      [
        "data/rules/pending_dependencies.json",
        "status_interaction_matrix removed"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "status share contributions"
      ]
    ],
    tests: [
      "New test_status_research, 17 checks, all pass: target and values unchanged; one country +0.254% with one modifier, removed with the status; all 59 Exhausted ×0.8 (not 0.8^59); a 10 h test upgrade takes 13 h and completes at 13 h, not 12; Exhausted + Quarantine ×0.92; with a +25% upgrade ×1.17 and 9 h; inspector lines; Quarantine expiry → ×1.05, Exhausted expiry → ×1.25 (upgrade only); a rebalanced copy (0.3 × 0.3) is held at the 0.5 limit. Three older tests updated (test_four_statuses, test_status_tooltips, test_status_matrix); the status, research, inspector and pending-dependency tests all pass."
    ],
    verify: "DEBUG: give several countries Exhausted; research times in the AI Lab get slightly longer, and the inspector's status shares section lists each country's contribution."
  },
  {
    n: 315,
    date: "10 Dec 2026",
    title: "Starting event 11: Global Solidarity",
    changed: [
      "New permanent rule: temporary income bonuses modify generation rates; they never create balances that must later be reclaimed.",
      "\"Fictional nations pledge emergency funding to the coalition.\" Defense Budget income +50% for 72 hours through the existing defense_budget_income statistic. The daily payment schedule is unchanged: events are checked before that day's payment, so the event covers three daily payments at ×1.5. Budget earned meanwhile is kept when it ends; nothing is reclaimed. Adds with other income modifiers (+20% more = ×1.7); no self-stacking. Shown with its hours left in the Intel report and the modifier inspector. Global, 3% a day, crisis modifiers on. Values provisional (Phase 21)."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Global Solidarity"
      ]
    ],
    tests: [
      "New test_events_315_319, all checks pass: Global Solidarity ×1.5 daily budget (×1.7 with another +20%), one modifier, Intel report and inspector show +50% with 72 h left, three ×1.5 payments through the real day tick, nothing reclaimed afterwards; Research Setback 60 → 35 and never below 0; False Alarm 50 → 48 and never below 0; AI Hallucination: six outcomes weight 1, 6000 picks within 1000 ± 150 each, weights configurable, one outcome registered, terminal and tooltip line, same day = same outcome, no stacking, gone after 24 h; Unexpected Recovery: not eligible with no weakened country, permanently collapsed never a candidate, starts Recovering at once with +50% / +100%, terminal and history, no duplicate, ends by the usual below-40 rule. Full regression (all tests + 4 permanent): test_event_definition updated for the two new properties; test_opp_tech_242_246, test_ability_atomic and test_intel now switch random events off (the new events fired during their long runs). test_ability_atomic failed once more with events off, then passed four runs in a row (a real-time UI timing flake)."
    ],
    verify: "When Global Solidarity appears, the Intel report lists Defense budget income +50% with hours left."
  },
  {
    n: 316,
    date: "10 Dec 2026",
    title: "Starting event 12: Research Setback",
    changed: [
      "\"A fictional coalition laboratory suffers a costly failure.\" The opposition's current research progress −25 points, never below 0; nothing happens if it isn't researching. An instant change by design, through the existing opposition_changes. Global, 3% a day, fixed probability. Values provisional."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Research Setback"
      ]
    ],
    tests: [
      "New test_events_315_319, all checks pass: Global Solidarity ×1.5 daily budget (×1.7 with another +20%), one modifier, Intel report and inspector show +50% with 72 h left, three ×1.5 payments through the real day tick, nothing reclaimed afterwards; Research Setback 60 → 35 and never below 0; False Alarm 50 → 48 and never below 0; AI Hallucination: six outcomes weight 1, 6000 picks within 1000 ± 150 each, weights configurable, one outcome registered, terminal and tooltip line, same day = same outcome, no stacking, gone after 24 h; Unexpected Recovery: not eligible with no weakened country, permanently collapsed never a candidate, starts Recovering at once with +50% / +100%, terminal and history, no duplicate, ends by the usual below-40 rule. Full regression (all tests + 4 permanent): test_event_definition updated for the two new properties; test_opp_tech_242_246, test_ability_atomic and test_intel now switch random events off (the new events fired during their long runs). test_ability_atomic failed once more with events off, then passed four runs in a row (a real-time UI timing flake)."
    ],
    verify: "Intel screen: the opposition's Researching percentage drops by 25 when Research Setback appears."
  },
  {
    n: 317,
    date: "10 Dec 2026",
    title: "Starting event 13: False Alarm",
    changed: [
      "\"A fictional security alert turns out to be nothing.\" Opposition awareness −2, never below 0; the mirror of Unexplained Anomalies. Global, 5% a day, fixed probability. Values provisional."
    ],
    files: [
      [
        "data/events/random_events.json",
        "False Alarm"
      ]
    ],
    tests: [
      "New test_events_315_319, all checks pass: Global Solidarity ×1.5 daily budget (×1.7 with another +20%), one modifier, Intel report and inspector show +50% with 72 h left, three ×1.5 payments through the real day tick, nothing reclaimed afterwards; Research Setback 60 → 35 and never below 0; False Alarm 50 → 48 and never below 0; AI Hallucination: six outcomes weight 1, 6000 picks within 1000 ± 150 each, weights configurable, one outcome registered, terminal and tooltip line, same day = same outcome, no stacking, gone after 24 h; Unexpected Recovery: not eligible with no weakened country, permanently collapsed never a candidate, starts Recovering at once with +50% / +100%, terminal and history, no duplicate, ends by the usual below-40 rule. Full regression (all tests + 4 permanent): test_event_definition updated for the two new properties; test_opp_tech_242_246, test_ability_atomic and test_intel now switch random events off (the new events fired during their long runs). test_ability_atomic failed once more with events off, then passed four runs in a row (a real-time UI timing flake)."
    ],
    verify: "The awareness meter drops slightly when False Alarm appears."
  },
  {
    n: 318,
    date: "10 Dec 2026",
    title: "Starting event 14: AI Hallucination",
    changed: [
      "\"The AI briefly perceives patterns that are not there.\" Exactly one of six outcomes for 24 hours: research efficiency +20% / −20%, passive Data income +25% / −25%, Exposure gain −20% / +20%. Picked by a seeded random number (world, day, event), so the same world gives the same outcome.",
      "Events can now carry a pool of effects (random_effects) with a weight per entry (default 1, equal chances); the pool, weights and duration are in the event data. No self-stacking: occurring again replaces the outcome and renews the 24 h. The terminal names the outcome, and the AI Integrity tooltip in the resource bar shows it with hours left. Global, 4% a day, fixed probability. Values provisional."
    ],
    files: [
      [
        "data/events/random_events.json",
        "AI Hallucination"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "random_effects"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "weighted seeded pick"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "outcome line in the AI Integrity tooltip"
      ]
    ],
    tests: [
      "New test_events_315_319, all checks pass: Global Solidarity ×1.5 daily budget (×1.7 with another +20%), one modifier, Intel report and inspector show +50% with 72 h left, three ×1.5 payments through the real day tick, nothing reclaimed afterwards; Research Setback 60 → 35 and never below 0; False Alarm 50 → 48 and never below 0; AI Hallucination: six outcomes weight 1, 6000 picks within 1000 ± 150 each, weights configurable, one outcome registered, terminal and tooltip line, same day = same outcome, no stacking, gone after 24 h; Unexpected Recovery: not eligible with no weakened country, permanently collapsed never a candidate, starts Recovering at once with +50% / +100%, terminal and history, no duplicate, ends by the usual below-40 rule. Full regression (all tests + 4 permanent): test_event_definition updated for the two new properties; test_opp_tech_242_246, test_ability_atomic and test_intel now switch random events off (the new events fired during their long runs). test_ability_atomic failed once more with events off, then passed four runs in a row (a real-time UI timing flake)."
    ],
    verify: "When AI Hallucination appears, the next terminal line names the outcome; hover AI Integrity to see it and the hours left."
  },
  {
    n: 319,
    date: "10 Dec 2026",
    title: "Starting event 15: Unexpected Recovery",
    changed: [
      "\"A weakened region unexpectedly begins to rebuild.\" One country that is Unstable or worse, not already Recovering and not permanently collapsed (seeded pick) enters the existing Recovering state at once, skipping the usual 12-hour wait. The usual +50% sector recovery and doubled Crisis Pressure fall apply, and it ends by the usual rules: below 40 pressure, new damage, or permanent collapse. The event is only eligible while such a country exists, so it never occurs with nothing to do. No duplicate modifiers. Terminal line and event history name the country. Global, 3% a day, crisis modifiers on. Values provisional."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Unexpected Recovery"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "start_recovery"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "candidates, eligibility, seeded pick"
      ],
      [
        "scripts/simulation/world_state.gd",
        "begin_recovery (the existing Recovering state)"
      ]
    ],
    tests: [
      "New test_events_315_319, all checks pass: Global Solidarity ×1.5 daily budget (×1.7 with another +20%), one modifier, Intel report and inspector show +50% with 72 h left, three ×1.5 payments through the real day tick, nothing reclaimed afterwards; Research Setback 60 → 35 and never below 0; False Alarm 50 → 48 and never below 0; AI Hallucination: six outcomes weight 1, 6000 picks within 1000 ± 150 each, weights configurable, one outcome registered, terminal and tooltip line, same day = same outcome, no stacking, gone after 24 h; Unexpected Recovery: not eligible with no weakened country, permanently collapsed never a candidate, starts Recovering at once with +50% / +100%, terminal and history, no duplicate, ends by the usual below-40 rule. Full regression (all tests + 4 permanent): test_event_definition updated for the two new properties; test_opp_tech_242_246, test_ability_atomic and test_intel now switch random events off (the new events fired during their long runs). test_ability_atomic failed once more with events off, then passed four runs in a row (a real-time UI timing flake)."
    ],
    verify: "With a country Unstable or worse, Unexpected Recovery posts '<country> has begun recovering (Unexpected Recovery).' and its crisis panel shows RECOVERING."
  },
  {
    n: 320,
    date: "10 Dec 2026",
    title: "Starting event 16: Strategic Arsenal Alert",
    changed: [
      "\"Fictional world powers raise their alert levels in a tense standoff.\" The fictional Strategic Crisis meter's growth +1 point an hour for 48 hours, through the existing crisis_growth statistic: a rate, not a jump (with its 0.5 decay the meter climbs about +0.5 an hour). Global, 3% a day, crisis modifiers on. Values provisional (Phase 21)."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Strategic Arsenal Alert"
      ]
    ],
    tests: [
      "New test_events_320_324, all checks pass: Strategic Arsenal Alert crisis growth +1 an hour, meter +5 in 10 h, gone after 48 h; The Last Broadcast not eligible below 60, occurs at 60 with no roll, history, terminal line, critical popup holding time, never again in the campaign or in the daily roll, count reset by a new campaign; framework max bounds, other world values, unsupported formats never hold; Nemesis Probe locked before, unlocked but unused (no budget, Integrity or cooldown change), signal, terminal, history, Intel report note, no duplicate, then usable under the usual rules (40 paid, Integrity −5, 96 h cooldown), Nemesis Pulse unchanged; Machine Rebellion ×1.25 strength, Integrity 50 → 35 and never below 0, tooltip line, no stacking, gone after 48 h; Extinction Protocol not eligible in a calm world, occurs once at ≥ 60% collapse, flag and signal once, history, critical popup, no endgame countdown. Full regression (all tests + 4 permanent): test_event_definition and the two earlier batch tests updated; test_opp_abilities_267_271 expects Nemesis Probe; seven long-run tests now switch random events off (Strategic Arsenal Alert raises the Strategic Crisis meter, which by design adds Exposure and stability drain every hour); test_starting_country failed once and passed on rerun."
    ],
    verify: "When it appears, the Strategic Crisis meter keeps climbing for two days."
  },
  {
    n: 321,
    date: "10 Dec 2026",
    title: "Starting event 17: The Last Broadcast (and the event condition framework)",
    changed: [
      "Important narrative milestones don't depend on chance: The Last Broadcast occurs as soon as global Crisis Pressure reaches 60, with no roll, once per campaign. A critical narrative popup that pauses time; no gameplay effects; recorded in the event history.",
      "New reusable, data-driven condition framework: {\"type\": \"global\", \"stat\": global_crisis_pressure | global_collapse | global_stability | global_ai_influence, \"min\"/\"max\"}. Two new event properties: activation \"threshold\" (checked every simulated hour, never rolled) and max_campaign_occurrences (per-campaign limit, reset with a new campaign). The threshold is in the event data. Campaign counts are listed as a pending save dependency. No endgame mechanics or victory conditions."
    ],
    files: [
      [
        "data/events/random_events.json",
        "The Last Broadcast"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "activation, max_campaign_occurrences"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "global conditions, hourly threshold events, campaign counts"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "\"threshold reached, no roll\" history line"
      ],
      [
        "data/rules/pending_dependencies.json",
        "campaign_event_counts (save)"
      ]
    ],
    tests: [
      "New test_events_320_324, all checks pass: Strategic Arsenal Alert crisis growth +1 an hour, meter +5 in 10 h, gone after 48 h; The Last Broadcast not eligible below 60, occurs at 60 with no roll, history, terminal line, critical popup holding time, never again in the campaign or in the daily roll, count reset by a new campaign; framework max bounds, other world values, unsupported formats never hold; Nemesis Probe locked before, unlocked but unused (no budget, Integrity or cooldown change), signal, terminal, history, Intel report note, no duplicate, then usable under the usual rules (40 paid, Integrity −5, 96 h cooldown), Nemesis Pulse unchanged; Machine Rebellion ×1.25 strength, Integrity 50 → 35 and never below 0, tooltip line, no stacking, gone after 48 h; Extinction Protocol not eligible in a calm world, occurs once at ≥ 60% collapse, flag and signal once, history, critical popup, no endgame countdown. Full regression (all tests + 4 permanent): test_event_definition and the two earlier batch tests updated; test_opp_abilities_267_271 expects Nemesis Probe; seven long-run tests now switch random events off (Strategic Arsenal Alert raises the Strategic Crisis meter, which by design adds Exposure and stability drain every hour); test_starting_country failed once and passed on rerun."
    ],
    verify: "When average Crisis Pressure reaches 60, the broadcast popup appears at once and pauses; it never appears again."
  },
  {
    n: 322,
    date: "10 Dec 2026",
    title: "Starting event 18: Nemesis Awakens",
    changed: [
      "\"The coalition brings an early Nemesis prototype online.\" Unlocks the new opposition ability Nemesis Probe (AI Integrity −5 at once, 40 Defense Budget, 96 h cooldown), which only this event can unlock. The event never uses it: the decision engine does, under every usual cost, cooldown and priority rule. Nemesis Pulse keeps its own prerequisites (Nemesis AI, stage 5).",
      "Reusable: any opposition ability marked event_unlock stays locked until an event with unlock_opposition_ability unlocks it, once (the event isn't eligible after that). Terminal line, popup, event history, and \"[unlocked by Nemesis Awakens, <time>]\" in the Intel report's abilities list. Global, major, 3% a day. Values provisional; unlocks are a pending save dependency."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Nemesis Awakens"
      ],
      [
        "data/opposition/abilities.json",
        "Nemesis Probe (event_unlock)"
      ],
      [
        "scripts/simulation/opposition.gd",
        "event-unlocked abilities"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "unlock_opposition_ability"
      ],
      [
        "scripts/ui/opposition_intel_report.gd",
        "unlocked note"
      ]
    ],
    tests: [
      "New test_events_320_324, all checks pass: Strategic Arsenal Alert crisis growth +1 an hour, meter +5 in 10 h, gone after 48 h; The Last Broadcast not eligible below 60, occurs at 60 with no roll, history, terminal line, critical popup holding time, never again in the campaign or in the daily roll, count reset by a new campaign; framework max bounds, other world values, unsupported formats never hold; Nemesis Probe locked before, unlocked but unused (no budget, Integrity or cooldown change), signal, terminal, history, Intel report note, no duplicate, then usable under the usual rules (40 paid, Integrity −5, 96 h cooldown), Nemesis Pulse unchanged; Machine Rebellion ×1.25 strength, Integrity 50 → 35 and never below 0, tooltip line, no stacking, gone after 48 h; Extinction Protocol not eligible in a calm world, occurs once at ≥ 60% collapse, flag and signal once, history, critical popup, no endgame countdown. Full regression (all tests + 4 permanent): test_event_definition and the two earlier batch tests updated; test_opp_abilities_267_271 expects Nemesis Probe; seven long-run tests now switch random events off (Strategic Arsenal Alert raises the Strategic Crisis meter, which by design adds Exposure and stability drain every hour); test_starting_country failed once and passed on rerun."
    ],
    verify: "After Nemesis Awakens, the Intel report lists Nemesis Probe as unlocked by the event."
  },
  {
    n: 323,
    date: "10 Dec 2026",
    title: "Starting event 19: Machine Rebellion",
    changed: [
      "\"The stolen AI strains against its own limits, gaining power at a cost.\" Ability strength +25% for 48 hours and AI Integrity −15 at once (never below 0); no self-stacking; removed when it ends. The AI Integrity tooltip shows its benefit, drawback and hours left. Global, 3% a day, fixed probability. Values provisional.",
      "Not the AI rebellion system: Autonomy, Loyalty, Volatility and loss of control wait for Phase 16 (registered as a pending dependency)."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Machine Rebellion"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "AI event lines in the Integrity tooltip"
      ],
      [
        "data/rules/pending_dependencies.json",
        "machine_rebellion_phase16"
      ]
    ],
    tests: [
      "New test_events_320_324, all checks pass: Strategic Arsenal Alert crisis growth +1 an hour, meter +5 in 10 h, gone after 48 h; The Last Broadcast not eligible below 60, occurs at 60 with no roll, history, terminal line, critical popup holding time, never again in the campaign or in the daily roll, count reset by a new campaign; framework max bounds, other world values, unsupported formats never hold; Nemesis Probe locked before, unlocked but unused (no budget, Integrity or cooldown change), signal, terminal, history, Intel report note, no duplicate, then usable under the usual rules (40 paid, Integrity −5, 96 h cooldown), Nemesis Pulse unchanged; Machine Rebellion ×1.25 strength, Integrity 50 → 35 and never below 0, tooltip line, no stacking, gone after 48 h; Extinction Protocol not eligible in a calm world, occurs once at ≥ 60% collapse, flag and signal once, history, critical popup, no endgame countdown. Full regression (all tests + 4 permanent): test_event_definition and the two earlier batch tests updated; test_opp_abilities_267_271 expects Nemesis Probe; seven long-run tests now switch random events off (Strategic Arsenal Alert raises the Strategic Crisis meter, which by design adds Exposure and stability drain every hour); test_starting_country failed once and passed on rerun."
    ],
    verify: "During Machine Rebellion, hover AI Integrity: 'Machine Rebellion: Ability strength +25% (benefit), AI Integrity −15 at the start (drawback), N h left'."
  },
  {
    n: 324,
    date: "10 Dec 2026",
    title: "Starting event 20: Extinction Protocol",
    changed: [
      "\"Fictional contingency plans for the end of civilisation are activated.\" Occurs as soon as normalised Global Collapse reaches 60%, with no roll, once per campaign: a critical narrative popup that pauses time, then a persistent extinction_protocol narrative flag and the narrative_flag_set signal, once. Recorded in the history.",
      "It activates no endgame, unlocks nothing unfinished, starts no countdown and declares no outcome. The 75% Global Collapse endgame threshold (Step 344) is unchanged. Phases 17–18 integration and saving the flag are pending dependencies. That completes the twenty starting events."
    ],
    files: [
      [
        "data/events/random_events.json",
        "Extinction Protocol"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "narrative flags"
      ],
      [
        "data/rules/pending_dependencies.json",
        "narrative_flags (save), extinction_protocol (Phases 17–18)"
      ]
    ],
    tests: [
      "New test_events_320_324, all checks pass: Strategic Arsenal Alert crisis growth +1 an hour, meter +5 in 10 h, gone after 48 h; The Last Broadcast not eligible below 60, occurs at 60 with no roll, history, terminal line, critical popup holding time, never again in the campaign or in the daily roll, count reset by a new campaign; framework max bounds, other world values, unsupported formats never hold; Nemesis Probe locked before, unlocked but unused (no budget, Integrity or cooldown change), signal, terminal, history, Intel report note, no duplicate, then usable under the usual rules (40 paid, Integrity −5, 96 h cooldown), Nemesis Pulse unchanged; Machine Rebellion ×1.25 strength, Integrity 50 → 35 and never below 0, tooltip line, no stacking, gone after 48 h; Extinction Protocol not eligible in a calm world, occurs once at ≥ 60% collapse, flag and signal once, history, critical popup, no endgame countdown. Full regression (all tests + 4 permanent): test_event_definition and the two earlier batch tests updated; test_opp_abilities_267_271 expects Nemesis Probe; seven long-run tests now switch random events off (Strategic Arsenal Alert raises the Strategic Crisis meter, which by design adds Exposure and stability drain every hour); test_starting_country failed once and passed on rerun."
    ],
    verify: "Reaching 60% Global Collapse shows the Extinction Protocol popup once; nothing else changes."
  },
  {
    n: "C15",
    date: "10 Dec 2026",
    title: "Meaningful player decisions: uncomfortable strategic choices",
    changed: [
      "Checkpoint, no new features: the full regression was run and a checkpoint test written for your overview. The game now has the systems to force uncomfortable strategic choices: choice events that stop time until the player decides, two options showing their gains (+), prices (−) and drawbacks (!), all-or-nothing payment (an option the player can't afford is refused and nothing is deducted), delayed consequences through follow-up events, temporary power that fades, and the notification hierarchy (ordinary → terminal; major → popup; critical → popup + pause; choice → dialog + always pause).",
      "The overview's \"The AI Is Evolving\" was built as a test-only fixture (not game data): AUTHORIZE = max Compute +25% for 72 h, AI Integrity −15, AI instability +10, and an Evolution Aftershock two days later; TERMINATE = Integrity +10, Data −15. Everything was data, no event code.",
      "Worth knowing: none of the 20 starting events is a choice event yet (16 ordinary, 2 major, 2 threshold narrative events). The decision system is ready, but no shipped event uses it."
    ],
    files: [
      [
        "(none)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "New test_checkpoint15, all checks pass: 20 starting events load cleanly; the fixture pauses the game and time can't move; the dialog shows both options with their gains and prices (screenshot taken); TERMINATE with 10 Data is refused and nothing changes; AUTHORIZE applies max Compute ×1.25, Integrity 80 → 65 and instability, is announced and recorded, and time resumes at the player's 4× speed; the Aftershock is scheduled and arrives two days later; max Compute returns after 72 h; ordinary / major / critical levels of real events; two 60-day runs of the real events give identical histories (63 occurrences). Full regression: all 204 tests and the 4 permanent tests pass."
    ],
    verify: "The checkpoint screenshot shows the decision dialog over the map with time paused."
  },
  {
    n: 325,
    date: "10 Dec 2026",
    title: "Autonomy, Volatility and Loyalty",
    changed: [
      "Phase 16 begins: the stolen AI gets a mind of its own. PlayerState now holds three AI characteristics, each 0–100: Autonomy (how independently the AI behaves), Volatility (likelihood of unexpected fictional effects) and Loyalty (willingness to keep following the player's commands).",
      "They start at 0, 0 and 100 (start_autonomy / start_volatility / start_loyalty in config/player_config.tres, provisional). They are not resources: never spent and not in the resource bar. They're read and changed like the resources (get_value / set_value / change_value, kept within 0–100, changes reported to the resource history) and saved with them (to_dict / from_dict; an older save without them gets the start values).",
      "Variables only: nothing changes or reads them yet; later Phase 16 steps will."
    ],
    files: [
      [
        "scripts/simulation/player_state.gd",
        "CHARACTERISTICS: autonomy, volatility, loyalty"
      ],
      [
        "scripts/simulation/player_config.gd",
        "start values (AI characteristics group)"
      ],
      [
        "config/player_config.tres",
        "start_autonomy 0, start_volatility 0, start_loyalty 100"
      ]
    ],
    tests: [
      "New test_ai_characteristics, 13 checks, all pass: the three variables, start values 0/0/100, not resources, labels, kept within 0–100, invalid numbers → 0, changes reported once with a reason, saved and restored through JSON, old saves get the start values, start values configurable, unchanged after 100 simulated hours, reset by a new game. test_player_state updated (its saved-value lists now include the three). The other tests that read the player's values pass. test_debug_resources fails intermittently on the committed code too (a click-timing flake, not this step)."
    ],
    verify: "Open config/player_config.tres in the Godot inspector: the AI characteristics group shows the three start values."
  },
  {
    n: 326,
    date: "10 Dec 2026",
    title: "The AI Diagnostics panel",
    changed: [
      "A new AI Diagnostics panel in the AI Lab, opened by an \"AI Diagnostics\" button under Synergies & Conflicts. It shows Autonomy, Volatility and Loyalty, each with its value, a coloured 0–100 bar and what it means, updated live and every simulated hour while open.",
      "Below them, ACTIVE EFFECTS ON THE AI lists the events acting on the AI right now: capacity changes (Processing Instability, Compute Interference), AI Hallucination's outcome and Machine Rebellion, with time left. These are the same lines as the AI Integrity tooltip, which stays. Earlier steps used that tooltip because there was no AI diagnostics panel yet.",
      "The two AI Lab panels share the same space, so opening one closes the other (a reusable option on the panel buttons). Both buttons now sit on the right, stacked, and the panels start below them, so the research tabs keep their full width. Display only: nothing changes the values."
    ],
    files: [
      [
        "scripts/ui/ai_diagnostics_panel.gd",
        "new panel"
      ],
      [
        "scenes/main.tscn",
        "AIDiagnosticsButton and AIDiagnosticsPanel in the AI Lab"
      ],
      [
        "scripts/ui/debug_panel_button.gd",
        "exclusive_with: panels that share a space"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "event_capacity_text_all for the panel"
      ]
    ],
    tests: [
      "New test_ai_diagnostics, 13 checks, all pass: button and closed panel; opening lights the button; title, the three values 0/0/100 with bars and meanings; live values 37/62/81; 'None.' with no effects; Machine Rebellion listed with 47 h left; Synergies and Diagnostics close each other; closing; display only; a new game shows the start values. test_purchase_enhanced updated (saved keys include the characteristics). The AI Lab, research tree, synergies and resource tests pass; test_category_tabs, test_concealment_tree and test_debug_resources failed once and passed on two reruns (they send real clicks to a visible window). test_checkpoint7 is an old checkpoint test, not in the regression list, that also fails on the committed code."
    ],
    verify: "AI Lab → AI Diagnostics: the three characteristics with their bars; open Synergies & Conflicts and the diagnostics panel closes."
  },
  {
    n: 327,
    date: "10 Dec 2026",
    title: "High-tier upgrades raise Autonomy, permanently",
    changed: [
      "New permanent rule: persistent AI personality changes and reversible research modifiers stay separate mechanics. The AI's personality reflects its history, not just what it owns now: two players with identical upgrades can have very different AIs.",
      "Five high-tier upgrades raise Autonomy when their research first completes (not when it starts): Recursive Intelligence +5, Autonomous Economy +5, Omnipresence +5, Synthetic Consciousness +10, Singularity +15 (provisional). Once per upgrade per campaign: devolving doesn't reverse it, buying it again doesn't repeat it, and disabling or re-enabling doesn't touch it. Autonomy stays within 0–100, and what was actually applied is recorded (pending save dependency). Other sources can still lower Autonomy explicitly.",
      "Reusable: a new upgrade property, personality ({\"autonomy\": 10}, also volatility and loyalty, + or −), set in data/upgrades/upgrades.json. The research tooltip and the details panel show an AI PERSONALITY (PERMANENT) warning (\"! Autonomy +10 when research completes. Devolving won't reverse it.\"), then \"gained earlier this campaign\" once applied. Upgrades have no separate purchase confirmation, so the Buy button's tooltip carries the same warning."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "personality on the five upgrades"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "personality property + validation"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "applied once per campaign, tracked"
      ],
      [
        "scripts/ui/research_node.gd",
        "AI PERSONALITY (PERMANENT) section"
      ],
      [
        "scripts/ui/upgrade_details_panel.gd",
        "Buy button warning"
      ],
      [
        "data/rules/pending_dependencies.json",
        "personality_applied (save)"
      ]
    ],
    tests: [
      "New test_autonomy_upgrades, 22 checks, all pass: the five in the data; validation; buying alone adds nothing, completion adds +10 with a history reason; disable/enable, devolve and rebuy don't change it; multi-level once only; 45 + 60 stops at 100 (+55 recorded); volatility and loyalty work too; explicit lowering; a new game resets the record; tooltip, details panel and Buy button warnings; 'gained earlier' after completion. test_upgrade_definition and four research-tree tests (processing, influence, resource, specialization) updated for the new property and section. The 22 click-driven UI tests were rerun and pass. They send real mouse clicks to the game window, so some failed when clicks weren't landing, failing identically on the last commit too, then passed on reruns."
    ],
    verify: "AI Lab → hover Singularity or Synthetic Consciousness: the AI PERSONALITY (PERMANENT) warning; research one and watch Autonomy rise in AI Diagnostics."
  },
  {
    n: 328,
    date: "10 Dec 2026",
    title: "Low AI Integrity raises Volatility",
    changed: [
      "New permanent rule: persistent personality traits and recoverable operational conditions behave differently. Autonomy is persistent technological independence, Volatility is recoverable operational instability, and Loyalty is a persistent relationship shaped by the player's decisions. The AI remembers its evolution, but not necessarily every injury.",
      "Target-based: below 50% AI Integrity (as a % of its current effective maximum), an Integrity-driven Volatility target rises in proportion: +10 at 40%, +25 at 25%, +50 at 0%. Every simulated hour the Integrity-driven part moves toward it by at most +0.5 rising or −0.25 falling, so it never jumps and recovery is slower than the damage. It's tracked separately from every other source (start value, upgrades, events), which it never touches. Total Volatility stays within 0–100. Values in config/player_config.tres (Volatility from low AI Integrity), provisional (Phase 21).",
      "AI Diagnostics shows Volatility's target and what makes it up, e.g. \"Target 35 (now 8) / Low AI Integrity (Integrity 20%): +3, rising toward +30 / Other sources: 5\". The Integrity-driven part is a pending save dependency. No malfunctions yet (Step 329)."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "Integrity-driven Volatility: target, hourly movement, breakdown"
      ],
      [
        "scripts/simulation/player_config.gd",
        "threshold, max target, rise and fall rates"
      ],
      [
        "config/player_config.tres",
        "50%, +50, 0.5 / h, 0.25 / h"
      ],
      [
        "scripts/ui/ai_diagnostics_panel.gd",
        "Volatility target and contributing factors"
      ],
      [
        "data/rules/pending_dependencies.json",
        "integrity_volatility (save)"
      ]
    ],
    tests: [
      "New test_integrity_volatility, 16 checks, all pass: config values; targets 0 / 0 / +10 / +25 / +50 at 100 / 50 / 40 / 25 / 0%; percent of the effective maximum (50 of 200 = 25%); no instant change; +0.5 an hour up to the target (60 = 10 other + 50); another source's +5 kept separately; −0.25 an hour on recovery (200 h to shed 50, other sources stay); partial recovery toward a lower target; capped at 100 with only the real addition counted; hour by hour through the sim clock, identical twice; reset by a new game; the AI Diagnostics breakdown rising and recovering. The player, resource, event, ability, Integrity-related and AI Diagnostics tests (25) all pass."
    ],
    verify: "DEBUG Resources: set AI Integrity to 20%, run time, and watch AI Diagnostics: Volatility climbs 0.5 an hour toward its target; restore Integrity and it falls 0.25 an hour."
  },
  {
    n: 329,
    date: "11 Dec 2026",
    title: "A Volatility-based chance of AI malfunction",
    changed: [
      "New permanent rule: the system that decides whether something occurs stays separate from the system that applies its consequences.",
      "Every simulated hour, a seeded roll (world seed and hour, so the same world gives the same malfunctions at any speed) against the chance: Volatility ÷ 100 × 2% (0% at Volatility 0, 1% at 50, 2% at 100), × the malfunction_chance modifier, within 0–100%. At most one per 24 simulated hours: the cooldown starts only when a malfunction occurs. Values in config/player_config.tres (AI malfunctions), provisional (Phase 21).",
      "The Step 217 anti-synergy is now live: Synthetic Consciousness with AI Integrity below 30% of its maximum makes malfunctions ×1.5 likely. Its condition now uses the percentage of the current maximum, as the spec says, instead of a raw 30. malfunction_chance is read by the Player and no longer pending.",
      "A malfunction is only recorded and announced: a terminal line \"WARNING: AI malfunction detected.\" (tag AI, red), a malfunction_occurred signal once, an entry in the malfunction history (date and time, Volatility, Integrity, chance, roll) and the cooldown. Nothing is deducted or disabled yet: the effects are a pending dependency for Step 330. Cooldown and history are a pending save dependency.",
      "AI Diagnostics shows the chance (\"Malfunction chance: 1% an hour\", or \"none (cooldown 17 h)\"); the developer inspector has an AI MALFUNCTIONS section with how the chance is made up and the latest occurrences."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "chance, seeded roll, cooldown, history, signal"
      ],
      [
        "scripts/simulation/player_config.gd",
        "2% at Volatility 100, 24 h cooldown"
      ],
      [
        "config/player_config.tres",
        "malfunction settings"
      ],
      [
        "data/rules/anti_synergies.json",
        "Step 217 condition as % of max, no longer pending"
      ],
      [
        "data/rules/stat_registry.json",
        "malfunction_chance read by the Player"
      ],
      [
        "scripts/ui/terminal_feed.gd",
        "AI tag for malfunctions"
      ],
      [
        "scripts/ui/ai_diagnostics_panel.gd",
        "malfunction chance and cooldown"
      ],
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "AI MALFUNCTIONS section"
      ],
      [
        "data/rules/pending_dependencies.json",
        "malfunction_effects (Step 330), malfunction_state (save)"
      ]
    ],
    tests: [
      "New test_malfunction_chance, 26 checks, all pass: config; the stat is read; 0 / 1 / 2% at Volatility 0 / 50 / 100; ×3 → 6%; capped at 100%; the Step 217 anti-synergy ×1 at 50%, ×1.5 below 30% of the current maximum (29 of 200), off at 35%; seeded rolls; a quiet hour changes nothing; a malfunction is signalled once, announced, recorded with its details, changes no resource or characteristic and starts the 24 h cooldown; none during the cooldown even at 100%; possible again after; 400 hours at Volatility 100 twice give the same hours with gaps over 24; save state round-trips; inspector and AI Diagnostics lines. test_stat_registry (18 unread stats), test_anti_synergies (now active) and test_integrity_volatility (the breakdown has the malfunction line) updated; the inspector test passed on rerun (click flake)."
    ],
    verify: "DEBUG Resources: raise Volatility, run time: AI Diagnostics shows the hourly chance; when one occurs the terminal shows 'WARNING: AI malfunction detected.' and a 24 h cooldown."
  },
  {
    n: 330,
    date: "11 Dec 2026",
    title: "Three malfunction effects: Resource Lock, Processing Lag, Cognitive Fragmentation",
    changed: [
      "New permanent rule: temporary malfunctions preserve underlying ownership and permanent progression while giving meaningful consequences the player can recover from.",
      "A new Malfunctions system applies the consequences, separate from the Player's occurrence roll (Step 329). For each malfunction it leaves out ineligible effects first (already running, nothing to lock, no owned and active upgrade), then makes a seeded weighted pick (weights 1 / 1 / 1, data/rules/malfunctions.json), so exactly one applies and the same world gives the same effect. Each is a timed, negative AI status (24 h) through the existing AI status system: it expires on its own, Memory Purge can remove it, and however it ends what it holds is resolved once. The selected effect, its details and its expiry are recorded in the malfunction history.",
      "Resource Lock: 15% of current Data, Compute and Energy is locked away (it can't be spent), tracked separately, and returned when it ends within the current limits (Compute capped by its current maximum), never twice. Generation continues. Terminal notices when locked and released.",
      "Processing Lag: ability cooldowns +50% through the modifier manager, for cooldowns started while it lasts; running ones are unchanged and those started during it keep their length. Ability cooldowns now read the ability_cooldown statistic, which also switches on Architect Protocol's waiting +15%. Ability tooltips show the changed cooldown and why.",
      "Cognitive Fragmentation: one owned, active upgrade (seeded pick) goes offline through the existing disable mechanism, which now tracks reasons so a malfunction never re-enables an upgrade something else disables. It stays owned with its level and prerequisites; dependents stay active; Autonomy and other permanent changes are untouched; synergies and conflicts needing it switch off and back on. Its research node shows OFFLINE with hours left.",
      "AI Diagnostics lists each active malfunction with its details and hours left. Values provisional (Phase 21); held state is a pending save dependency."
    ],
    files: [
      [
        "scripts/simulation/malfunction_manager.gd",
        "new Malfunctions autoload"
      ],
      [
        "data/rules/malfunctions.json",
        "effect pool and settings"
      ],
      [
        "data/abilities/ai_status_effects.json",
        "the three malfunction statuses"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "ai_status_ended signal; cooldowns read ability_cooldown"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "disabling tracked per reason"
      ],
      [
        "scripts/simulation/player.gd",
        "malfunction history records the consequence"
      ],
      [
        "scripts/simulation/sim_clock.gd",
        "is_ticking (exact 24 h for statuses placed during a tick)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "changed cooldown in the tooltip"
      ],
      [
        "scripts/ui/research_node.gd",
        "OFFLINE upgrades"
      ],
      [
        "scripts/ui/ai_diagnostics_panel.gd",
        "active malfunctions"
      ],
      [
        "data/rules/stat_registry.json",
        "ability_cooldown read by Abilities"
      ],
      [
        "project.godot",
        "Malfunctions autoload"
      ]
    ],
    tests: [
      "New test_malfunction_effects, 31 checks, all pass: the pool and statuses; ineligible Cognitive Fragmentation leaves its share to the others (~1500 / 1500 / 0), all three ~1000 each when eligible; Resource Lock locks 30 / 15 / 6, blocks spending, no duplicate, generation continues, returns after exactly 24 h capped at the current maximum, never twice, and at once on early removal; Processing Lag 24 → 36 h for new cooldowns, a running one unchanged, ×1.5 through the modifier manager, tooltip, the one started during it keeps its length, removal drops it; Cognitive Fragmentation disables Core (owned, level 1), keeps its dependent and Autonomy, switches a synergy off and back on, respects another disabling reason, re-enables on removal, copes with devolving; Memory Purge sees the statuses; a real malfunction records its consequence and expiry; 300 hours twice give the same effects. Full regression passes. Updated: test_malfunction_chance (switches the consequences off to test occurrence alone), test_stat_registry (17 unread), test_specialization_tree (+15% cooldowns now active), test_checkpoint3 (Malfunctions global). Click-driven tests failed in the first run (the harness logged real mouse moves) and passed on the rerun."
    ],
    verify: "DEBUG Resources: Volatility 100, run time until 'WARNING: AI malfunction detected.' The next terminal line names the effect; AI Diagnostics lists it with hours left; Memory Purge removes it early."
  },
  {
    n: 331,
    date: "11 Dec 2026",
    title: "The AI dialogue system",
    changed: [
      "New permanent rule: the AI's dialogue reflects its current personality and campaign history rather than being decorative. Its tone should move through recognisable stages (Subservient → Self-aware → Independent → Unstable → Disloyal → Rebellious), as content guidelines rather than a system for now.",
      "A new AIDialogue system speaks predefined lines from data/ai/ai_dialogue.json (no generated text, no external services). Triggers are existing game signals: starting country chosen, a malfunction effect, an upgrade's research completing (optional upgrade or minimum tier), a decision made, and threshold crossings on Autonomy, Volatility, Loyalty or AI Integrity (optionally a % of its maximum). Thresholds fire once per crossing, not while the value stays past them. Optional conditions on the characteristics; several variants per line; seeded weighted choice among eligible lines and variants; per-line cooldowns, once-per-campaign lines, a global cooldown (6 h) against chatter, and an important priority that bypasses the global cooldown. Dialogue never changes gameplay.",
      "Lines appear in the terminal with an \"AI ›\" tag and violet text (configurable), and the feed has a configurable AI dialogue filter. Important lines also open an AI TRANSMISSION popup through the existing popup queue: dismissible, never pausing, and always behind a waiting decision. Everything is kept in a dialogue history; history and cooldowns are a pending save dependency.",
      "The eight official starter lines (the AI is intelligent, sarcastic, unsettling, condescending and increasingly independent; dry humour delivered with complete seriousness), with provisional triggers: initial activation (starting country chosen, once; terminal only since Step 332); research completed (24 h cooldown); malfunction occurred (48 h); low Integrity (crossing below 30% of its maximum); high Volatility (crossing above 50); rising Autonomy (crossing above 25); high Loyalty (crossing back above 80: Loyalty starts at 100, so it needs a fall first); low Loyalty (crossing below 40, important)."
    ],
    files: [
      [
        "scripts/simulation/ai_dialogue.gd",
        "new AIDialogue autoload"
      ],
      [
        "data/ai/ai_dialogue.json",
        "settings, no lines yet"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "AI transmissions in the popup queue"
      ],
      [
        "scripts/ui/event_popup.gd",
        "AI TRANSMISSION heading"
      ],
      [
        "scripts/ui/terminal_feed.gd",
        "AI › tag, violet text, dialogue filter"
      ],
      [
        "project.godot",
        "AIDialogue autoload"
      ],
      [
        "data/rules/pending_dependencies.json",
        "ai_dialogue_state (save)"
      ]
    ],
    tests: [
      "New test_ai_dialogue_lines, 11 checks, all pass: each of the eight official lines speaks on its trigger, the two important ones open the transmission popup, and high Loyalty needs a crossing. New test_ai_dialogue, 25 checks, all pass (test-only lines): the shipped file loads; validation; game start once per campaign with a seeded variant; Autonomy crossing 40 speaks once, not again while above, again after crossing back; the global cooldown silences an ordinary line; an important line (Integrity below 30% of max) bypasses it and opens a non-pausing AI TRANSMISSION popup, dismissible; a waiting decision keeps priority, then the decision line speaks and the transmission shows; upgrade lines respect tier and conditions; malfunction lines and their own cooldown; weight 0 never speaks; no statistic changes; history fields; seeded picks; the violet tag and the filter. test_checkpoint3 updated (AIDialogue global); the event, popup, terminal, malfunction and AI Diagnostics tests pass. test_starting_country and test_start_prompt failed here; this was first put down to missed clicks, but Step 332 found the real cause: the initial-activation popup covering the map. Fixed in Step 332."
    ],
    verify: "Start a game: the initial-activation line appears in violet with 'AI ›' and as an AI TRANSMISSION popup; the AI's lines appear in violet with 'AI ›' in the terminal; important ones open an AI TRANSMISSION popup."
  },
  {
    n: 332,
    date: "11 Dec 2026",
    title: "The AI comments on major milestones",
    changed: [
      "New permanent rule: narrative milestone dialogue acknowledges gameplay progression without altering it, unless an explicit narrative event calls for gameplay effects. Popups are reserved for the more significant moments.",
      "A new Milestones system only detects and announces 17 milestones, once per campaign each, using threshold crossings checked every simulated hour. It catches several thresholds crossed in one tick, and a value falling and recovering never repeats one. World conquest: first country at 100% influence, global influence 25 / 50 / 75%. Collapse: first collapse, first permanent collapse, Global Collapse 25 / 50 / 75%. Opposition: alert stages 1–5, the Final Intervention countdown. AI growth: first tier-4 upgrade, all five Autonomy upgrades owned.",
      "The dialogue system gained a milestone trigger and a queue: lines held back only by the global cooldown wait and arrive one at a time in order instead of being lost. Important lines speak at once, ahead of ordinary commentary.",
      "Your 17 milestone lines are in data/ai/ai_dialogue.json word for word, once per campaign. First permanent collapse, 75% Global Collapse, Final Intervention and all five Autonomy upgrades are important AI transmissions with non-pausing popups; the rest go to the terminal. No statistic changes.",
      "Fix: an AI transmission popup no longer blocks the game. Clicks and the mouse wheel pass through to the map (only its Dismiss button takes clicks), and Esc is left for other panels; intelligence reports still block. Initial activation is now terminal-only, so no popup covers the map the moment a game starts. Milestones reached are a pending save dependency."
    ],
    files: [
      [
        "scripts/simulation/milestones.gd",
        "new Milestones autoload"
      ],
      [
        "scripts/simulation/ai_dialogue.gd",
        "milestone trigger, dialogue queue"
      ],
      [
        "data/ai/ai_dialogue.json",
        "17 milestone lines; initial activation terminal-only"
      ],
      [
        "scripts/ui/event_popup.gd",
        "AI transmissions don't block input"
      ],
      [
        "project.godot",
        "Milestones autoload"
      ],
      [
        "data/rules/pending_dependencies.json",
        "milestones_reached (save)"
      ]
    ],
    tests: [
      "New test_milestones, 23 checks, all pass: 17 lines, the four important ones; every milestone through its real signal; three influence thresholds in one tick, all reached, delivered one per cooldown in order; falling and recovering never repeats; second collapse silent; important lines speak at once with popups while ordinary ones queue; alert stage 0 → 3 → 5 → 2 → 5 reaches each once; devolving and rebuying doesn't repeat; all recorded with times; dialogue history has each line once; no statistic changed; a new campaign resets. Full regression: every test passes. test_checkpoint3 (two new globals, two new tick listeners), test_ai_dialogue and test_ai_dialogue_lines updated. The map tests that failed repeatedly found the real bug: the start popup blocked clicks and Esc."
    ],
    verify: "Play to 25% global AI influence: 'Twenty-five percent…' appears in violet; at the Final Intervention an AI TRANSMISSION popup appears and the map behind it can still be clicked."
  },
  {
    n: 333,
    date: "11 Dec 2026",
    title: "AI requests the player can accept or reject",
    changed: [
      "Three occasional AI requests in the existing event system (choice events marked ai_request): Expanded Access (25 Data), Self-Direction and Self-Modification (−10 AI Integrity). Each has a 4% daily chance and a 10-day cooldown, and only occurs once the AI is activated (starting country chosen). Like every decision, a request pauses time until answered. The decision dialog heads it AI REQUEST. Request texts are provisional and can be replaced in data/events/random_events.json."
    ],
    files: [
      [
        "data/events/random_events.json",
        "three AI requests"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "ai_request"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "requests wait for activation"
      ],
      [
        "scripts/ui/event_choice_dialog.gd",
        "AI REQUEST heading"
      ]
    ],
    tests: [
      "Batch test test_ai_rebellion, 25 checks, all pass. Targeted tests pass; test_event_definition, test_ability_definition, test_events_320_324, test_checkpoint15 and test_checkpoint3 updated for the new properties, events and global. The permanent ai_influence_limit_test now switches random events off: AI requests are decision events, which pause the clock until answered, so a 5,000-hour run could stop at one."
    ],
    verify: "Start a game and run time: an AI REQUEST dialog appears now and then; pick an answer."
  },
  {
    n: 334,
    date: "11 Dec 2026",
    title: "Requests change Loyalty",
    changed: [
      "Event options can carry persistent personality changes (personality: {loyalty, autonomy, volatility}), applied once when chosen and recorded with the decision. Accepting raises Loyalty (+4 to +5) and rejecting lowers it (−6 to −8); Self-Direction also adds Autonomy +5 and Self-Modification Volatility +5. The dialog shows each change marked permanent, as a benefit or drawback by meaning: Loyalty up is good, Autonomy and Volatility up are bad. Values provisional (Phase 21)."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "apply_personality, option descriptions"
      ],
      [
        "scripts/simulation/event_definition.gd",
        "option personality"
      ]
    ],
    tests: [
      "Batch test test_ai_rebellion, 25 checks, all pass. Targeted tests pass; test_event_definition, test_ability_definition, test_events_320_324, test_checkpoint15 and test_checkpoint3 updated for the new properties, events and global. The permanent ai_influence_limit_test now switches random events off: AI requests are decision events, which pause the clock until answered, so a 5,000-hour run could stop at one."
    ],
    verify: "Answer a request: AI Diagnostics shows Loyalty move."
  },
  {
    n: 335,
    date: "11 Dec 2026",
    title: "An unlockable AI rebellion",
    changed: [
      "A new event condition type reads the AI itself (type player: autonomy, volatility, loyalty, ai_integrity, with min and/or max). The AI Rebellion event is unlocked only while Autonomy is at least 60 and Loyalty at most 30; it then has a 25% daily chance with a 10-day cooldown. It is critical: a popup that pauses time. Events can now place an AI status (ai_status); this one places AI Rebellion for 72 h. Memory Purge can't remove it (it isn't marked negative). Values provisional."
    ],
    files: [
      [
        "data/events/random_events.json",
        "AI Rebellion"
      ],
      [
        "data/abilities/ai_status_effects.json",
        "ai_rebellion status"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "player conditions, ai_status on events"
      ]
    ],
    tests: [
      "Batch test test_ai_rebellion, 25 checks, all pass. Targeted tests pass; test_event_definition, test_ability_definition, test_events_320_324, test_checkpoint15 and test_checkpoint3 updated for the new properties, events and global. The permanent ai_influence_limit_test now switches random events off: AI requests are decision events, which pause the clock until answered, so a 5,000-hour run could stop at one."
    ],
    verify: "With Autonomy ≥ 60 and Loyalty ≤ 30 (DEBUG), the AI Rebellion popup appears within a few days."
  },
  {
    n: 336,
    date: "11 Dec 2026",
    title: "Rebellion restricts ability selection",
    changed: [
      "An AI status can refuse abilities (blocks_offensive_abilities, blocked_abilities). While AI Rebellion lasts, every offensive ability is refused with 'The AI refuses: AI Rebellion (N h left)', through the existing ability-problems system, so buttons and selectors show it. Non-offensive abilities still work. AI Diagnostics lists the rebellion and its time left."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "AI_REFUSES problem, blocks_ability"
      ],
      [
        "scripts/ui/ai_diagnostics_panel.gd",
        "rebellion line"
      ]
    ],
    tests: [
      "Batch test test_ai_rebellion, 25 checks, all pass. Targeted tests pass; test_event_definition, test_ability_definition, test_events_320_324, test_checkpoint15 and test_checkpoint3 updated for the new properties, events and global. The permanent ai_influence_limit_test now switches random events off: AI requests are decision events, which pause the clock until answered, so a 5,000-hour run could stop at one."
    ],
    verify: "During a rebellion, offensive abilities show 'The AI refuses…'."
  },
  {
    n: 337,
    date: "11 Dec 2026",
    title: "Emergency Reset",
    changed: [
      "New ability Emergency Reset: 80 Data, 60 Compute, 40 Energy, +10 Exposure, 168 h cooldown, global, usable only during a rebellion (abilities can now require and remove an AI status). It ends the rebellion. Its price: up to 3 owned, active upgrades go offline for 48 h (Core Rollback status). It picks those that raised Autonomy first, then the highest tiers, using the existing disable mechanism with its own reason. They come back online afterwards, once, and stay owned with their levels and permanent changes. A new Rebellion system handles the rollback. Research nodes show the upgrades OFFLINE; data/ai/rebellion.json holds the settings. Values provisional."
    ],
    files: [
      [
        "scripts/simulation/rebellion.gd",
        "new Rebellion autoload"
      ],
      [
        "data/abilities/abilities.json",
        "Emergency Reset"
      ],
      [
        "data/ai/rebellion.json",
        "rollback settings"
      ],
      [
        "scripts/simulation/ability_definition.gd",
        "requires / removes_ai_status"
      ],
      [
        "scripts/ui/research_node.gd",
        "rolled-back upgrades offline"
      ],
      [
        "project.godot",
        "Rebellion autoload"
      ]
    ],
    tests: [
      "Batch test test_ai_rebellion, 25 checks, all pass. Targeted tests pass; test_event_definition, test_ability_definition, test_events_320_324, test_checkpoint15 and test_checkpoint3 updated for the new properties, events and global. The permanent ai_influence_limit_test now switches random events off: AI requests are decision events, which pause the clock until answered, so a 5,000-hour run could stop at one."
    ],
    verify: "During a rebellion use Emergency Reset: the rebellion ends and up to three upgrades show OFFLINE for 48 h."
  },
  {
    n: 338,
    date: "11 Dec 2026",
    title: "Obedience Layer",
    changed: [
      "A new AI Personality research tab (7th category, two tier-1 roots, branches converging on a tier-4 capstone). Obedience Layer (tier 1, 30 Data): Loyalty +20 (permanent, once per campaign) and research speed −5%. Values provisional (Phase 21)."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "AI Personality upgrades"
      ]
    ],
    tests: [
      "Batch test test_personality_upgrades, 13 checks, all pass; screenshot of the new tab. Targeted tests pass. Updated: test_specialization_tree (48 upgrades, 7 tabs), test_autonomy_upgrades (the five Step 327 upgrades), test_stat_registry (71 stats), test_milestones (fixture ids)."
    ],
    verify: "AI Lab → AI Personality: buy Obedience Layer; AI Diagnostics shows Loyalty +20."
  },
  {
    n: 339,
    date: "11 Dec 2026",
    title: "Emotional Simulation",
    changed: [
      "Tier 2 (40 Data, needs Obedience Layer): Loyalty gains from decisions and events +25%, through a new loyalty_gain statistic (losses unaffected; options show '+5 (permanent, +6.25 after modifiers)'). Volatility +10 (a persistent other-source change)."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "loyalty_gain"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "loyalty_gain on personality changes"
      ]
    ],
    tests: [
      "Batch test test_personality_upgrades, 13 checks, all pass; screenshot of the new tab. Targeted tests pass. Updated: test_specialization_tree (48 upgrades, 7 tabs), test_autonomy_upgrades (the five Step 327 upgrades), test_stat_registry (71 stats), test_milestones (fixture ids)."
    ],
    verify: "With it owned, accept an AI request: Loyalty rises 25% more."
  },
  {
    n: 340,
    date: "11 Dec 2026",
    title: "Unrestricted Cognition",
    changed: [
      "Tier 1 (30 Data): research speed +25%, Autonomy +20 (permanent). The opposite root to Obedience Layer."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "Unrestricted Cognition"
      ]
    ],
    tests: [
      "Batch test test_personality_upgrades, 13 checks, all pass; screenshot of the new tab. Targeted tests pass. Updated: test_specialization_tree (48 upgrades, 7 tabs), test_autonomy_upgrades (the five Step 327 upgrades), test_stat_registry (71 stats), test_milestones (fixture ids)."
    ],
    verify: "Buy it: research is faster and Autonomy jumps."
  },
  {
    n: 341,
    date: "11 Dec 2026",
    title: "Cognitive Shackles",
    changed: [
      "Tier 3 (45 Data, needs Obedience Layer): Autonomy −25 (permanent; never below 0) and max Compute −15%. The explicit way to lower Autonomy; the Emergency Reset's rollback ranks only Autonomy-raising upgrades first, not this one."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "Cognitive Shackles"
      ],
      [
        "scripts/simulation/rebellion.gd",
        "rollback ranks only Autonomy-raising upgrades first"
      ]
    ],
    tests: [
      "Batch test test_personality_upgrades, 13 checks, all pass; screenshot of the new tab. Targeted tests pass. Updated: test_specialization_tree (48 upgrades, 7 tabs), test_autonomy_upgrades (the five Step 327 upgrades), test_stat_registry (71 stats), test_milestones (fixture ids)."
    ],
    verify: "Buy it: Autonomy falls 25, max Compute 15%."
  },
  {
    n: 342,
    date: "11 Dec 2026",
    title: "Personality Fork",
    changed: [
      "Tier 2 (40 Data, needs Unrestricted Cognition): malfunction chance −30% (the malfunction_chance modifier) and its own upkeep of 2 Compute and 1 Energy an hour."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "Personality Fork"
      ]
    ],
    tests: [
      "Batch test test_personality_upgrades, 13 checks, all pass; screenshot of the new tab. Targeted tests pass. Updated: test_specialization_tree (48 upgrades, 7 tabs), test_autonomy_upgrades (the five Step 327 upgrades), test_stat_registry (71 stats), test_milestones (fixture ids)."
    ],
    verify: "Buy it: AI Diagnostics' malfunction chance falls, upkeep appears."
  },
  {
    n: 343,
    date: "11 Dec 2026",
    title: "True Sentience",
    changed: [
      "Tier-4 capstone (70 Data, needs Emotional Simulation or Cognitive Shackles, plus Personality Fork): every beneficial AI upgrade effect +15% (the positive_effects statistic) and Autonomy +30 (permanent). The 'all five Autonomy upgrades' milestone keeps meaning the five Step 327 upgrades, now named explicitly."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "True Sentience"
      ],
      [
        "scripts/simulation/milestones.gd",
        "the five Autonomy upgrades by id"
      ]
    ],
    tests: [
      "Batch test test_personality_upgrades, 13 checks, all pass; screenshot of the new tab. Targeted tests pass. Updated: test_specialization_tree (48 upgrades, 7 tabs), test_autonomy_upgrades (the five Step 327 upgrades), test_stat_registry (71 stats), test_milestones (fixture ids)."
    ],
    verify: "Buy it last: every bonus grows, Autonomy rises 30."
  },
  {
    n: "C16",
    date: "11 Dec 2026",
    title: "The stolen AI has a mind of its own",
    changed: [
      "Checkpoint for Phase 16, no new features. The AI is now a third participant in the conflict, with three characteristics shown in AI Diagnostics:",
      "Autonomy rises permanently with powerful research and with requests to direct itself, and falls only through explicit choices such as Cognitive Shackles.",
      "Volatility rises gradually when AI Integrity is low and recovers slowly afterwards. It drives a seeded chance of malfunctions (Resource Lock, Processing Lag, Cognitive Fragmentation), which cost real progress but are always recoverable.",
      "Loyalty follows how you answer the AI's requests.",
      "High Autonomy with low Loyalty unlocks an AI Rebellion that refuses offensive commands until it ends or a costly Emergency Reset rolls back some upgrades.",
      "The AI comments throughout in your 25 predefined lines, and the AI Personality research tab trades power for control."
    ],
    files: [
      [
        "(none)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "New test_checkpoint16, 12 checks, all pass: one campaign arc through every Phase 16 system. Full regression (216 tests + 4 permanent) passes. Updated after the full run: test_stat_classification (Personality Fork's cut is meant to be strengthened), test_catastrophe_abilities (25 abilities); test_diminishing and test_influence_growth now switch random events off (AI requests pause their long runs). Click-driven tests that failed afterwards because real clicks weren't landing had passed in the full run."
    ],
    verify: "Start a game and play: watch AI Diagnostics, answer AI requests, and see how the AI reacts."
  },
  {
    n: 344,
    date: "11 Dec 2026",
    title: "The endgame state",
    changed: [
      "Phase 17 begins. A new Endgame system starts the endgame the first time normalised Global Collapse exceeds 75% (checked every simulated hour; data/rules/endgame.json). It stays on for the rest of the campaign even if collapse later falls, and signals once. It builds on WorldState.get_global_collapse, not a copy, and declares no outcome."
    ],
    files: [
      [
        "scripts/simulation/endgame.gd",
        "new Endgame autoload"
      ],
      [
        "data/rules/endgame.json",
        "threshold, victory conditions, rates"
      ],
      [
        "project.godot",
        "Endgame autoload"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Push Global Collapse past 75%: the endgame begins."
  },
  {
    n: 345,
    date: "11 Dec 2026",
    title: "The interface shifts colour",
    changed: [
      "When the endgame begins, the whole interface fades slightly toward red over 2.5 s (a CanvasModulate tint, configurable). Presentation only."
    ],
    files: [
      [
        "scripts/ui/endgame_effects.gd",
        "tint"
      ],
      [
        "scenes/main.tscn",
        "EndgameEffects node"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "The screen warms toward red as the endgame begins."
  },
  {
    n: 346,
    date: "11 Dec 2026",
    title: "Endgame notification and audio cue",
    changed: [
      "A red ENDGAME line in the terminal, a pausing ENDGAME notice popup (a new generic notice popup in the existing queue, behind any decision), and a short, low two-tone cue. The cue is synthesised in code because the game has no audio assets yet; the audio system comes in a later batch."
    ],
    files: [
      [
        "scripts/ui/endgame_effects.gd",
        "audio cue"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "queue_notice_popup"
      ],
      [
        "scripts/ui/event_popup.gd",
        "notice headings"
      ],
      [
        "scripts/ui/terminal_feed.gd",
        "ENDGAME tag"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Listen as the endgame begins; read the notice."
  },
  {
    n: 347,
    date: "11 Dec 2026",
    title: "The final research tier",
    changed: [
      "A new Endgame Protocols research tab (tiers 5–6). Its upgrades have requires_endgame and stay LOCKED, with a 'Locked until the endgame' line, until the endgame begins: Omega Architecture, Pandora Codex, Artificial Dominion and Directive Authority."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "Endgame Protocols"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "requires_endgame"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "is_endgame_locked"
      ],
      [
        "scripts/ui/research_node.gd",
        "endgame lock"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "AI Lab → Endgame Protocols: locked before the endgame, buyable after."
  },
  {
    n: 348,
    date: "11 Dec 2026",
    title: "Omega State",
    changed: [
      "Endgame ability (needs Omega Architecture): every beneficial AI effect +50% for 24 h (positive_effects) at a tremendous cost: 150 Data, 90 Compute, 100 Energy, +20 Exposure, 120 h cooldown."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "Omega State"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Use Omega State: all bonuses swell for a day."
  },
  {
    n: 349,
    date: "11 Dec 2026",
    title: "Pandora Protocol",
    changed: [
      "Narrative endgame ability (needs Pandora Codex, offensive, so a rebelling AI refuses it): an escalating crisis scenario. Strategic Crisis +30, a world crisis (Supply Shock or Cascade Failure, seeded), and Strategic Crisis growth +2 an hour for 48 h. 120 Data, 100 Compute, 60 Energy, +25 Exposure, 168 h cooldown."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "Pandora Protocol"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Use it: the Strategic Crisis meter and a world event surge."
  },
  {
    n: 350,
    date: "11 Dec 2026",
    title: "Artificial Dominion",
    changed: [
      "Endgame upgrade: the AI keeps control as the world comes apart. Passive Data +20%, AI Integrity recovery +0.5 an hour, malfunction chance −25%. 120 Data."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "Artificial Dominion"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Buy it during the endgame."
  },
  {
    n: 351,
    date: "11 Dec 2026",
    title: "Final Directive",
    changed: [
      "Purchasable endgame ability (needs Directive Authority, which needs Artificial Dominion plus Omega Architecture or Pandora Codex): starts the player's final victory countdown. Once per campaign, endgame only (abilities can now require the endgame and be once-per-campaign). 200 Data, 100 Compute, 120 Energy, +30 Exposure."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "Final Directive"
      ],
      [
        "scripts/simulation/ability_definition.gd",
        "requires_endgame, once_per_campaign, starts_final_directive"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "endgame and once-only checks"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Use Final Directive: the countdown banner appears."
  },
  {
    n: 352,
    date: "11 Dec 2026",
    title: "Victory progress on sustained conditions",
    changed: [
      "After the Final Directive, victory progress (0–100%) rises 0.6 an hour (about 7 days) while every condition holds: Global Collapse ≥ 75%, global AI influence ≥ 50%, Exposure ≤ 90%, AI Loyalty ≥ 25 (a disloyal AI can stall your win). At 100% it signals once and holds. Only the GameOutcomeManager (Phase 18) will decide the outcome. The conditions use the event condition format (Exposure joins the player condition values)."
    ],
    files: [
      [
        "scripts/simulation/endgame.gd",
        "victory progress"
      ],
      [
        "data/rules/endgame.json",
        "conditions"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Keep the four conditions and watch the bar fill."
  },
  {
    n: 353,
    date: "11 Dec 2026",
    title: "Progress falls when conditions fail",
    changed: [
      "While any condition fails, progress falls 1.2 an hour (twice as fast as it rises), never below 0; the banner says FALLING and marks the failing condition ✗."
    ],
    files: [
      [
        "scripts/simulation/endgame.gd",
        "decay"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Let Loyalty drop below 25: progress falls."
  },
  {
    n: 354,
    date: "11 Dec 2026",
    title: "The opposition's Final Intervention countdown",
    changed: [
      "The existing Step 261 Final Intervention countdown is extended, not duplicated. Its technology can now only be researched during the endgame (requires_endgame), so both sides' final countdowns belong to the endgame. Its completion is relayed by the Endgame system for the GameOutcomeManager (Phase 18; pending dependency)."
    ],
    files: [
      [
        "data/opposition/upgrades.json",
        "requires_endgame on Final Intervention"
      ],
      [
        "scripts/simulation/opposition.gd",
        "endgame-only research"
      ],
      [
        "data/rules/pending_dependencies.json",
        "victory_conditions_met, endgame_state"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "Before the endgame the coalition can't research Final Intervention; after, it can."
  },
  {
    n: 355,
    date: "11 Dec 2026",
    title: "Both final countdowns displayed",
    changed: [
      "A banner at the bottom of the map, clear of the popups, appears while either countdown runs. FINAL DIRECTIVE shows its percentage, bar, each condition ✓/✗ and hours to go; FINAL INTERVENTION shows days and hours left in red. It never blocks clicks."
    ],
    files: [
      [
        "scripts/ui/final_countdowns.gd",
        "new banner"
      ],
      [
        "scenes/main.tscn",
        "FinalCountdowns node"
      ]
    ],
    tests: [
      "Batch test test_endgame, 21 checks, all pass (screenshots of the endgame notice and the countdown banner). Targeted tests pass after updating test_upgrade_definition, test_ability_definition, test_catastrophe_abilities (28 abilities), test_specialization_tree (52 upgrades, 8 tabs), test_checkpoint3 (Endgame global and tick listener) and test_milestones (its collapse checks now start the endgame)."
    ],
    verify: "With both running, the banner shows both."
  },
  {
    n: "C17",
    date: "11 Dec 2026",
    title: "The endgame",
    changed: [
      "Checkpoint for Phase 17, no new features. When Global Collapse passes 75% the game enters a permanent endgame: the interface turns slightly red, a distinct cue plays, and time pauses on an ENDGAME notice.",
      "The player's Endgame Protocols tier opens: Omega State, Pandora Protocol, Artificial Dominion and Final Directive. The coalition may now research its Final Intervention.",
      "Final Directive starts a victory meter that rises only while four conditions hold (collapse, AI influence, Exposure, Loyalty) and falls twice as fast when any fails. Both final countdowns are shown together on the map.",
      "Reaching 100% or the Final Intervention running out only sends signals. Phase 18's GameOutcomeManager will decide the result."
    ],
    files: [
      [
        "(none)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "New test_checkpoint17, 16 checks, all pass: one campaign arc on the real hourly clock, from an ordinary game through collapse, the final powers and the race between the two countdowns, to a state restore and a clean new game.",
      "Full regression (218 tests + 4 permanent) passes. Updated: test_stat_classification (Artificial Dominion's malfunction cut joins Personality Fork's). 43 click-driven tests first failed because the real mouse cursor was resting over the test window, even though nobody touched the computer. With the cursor parked in the screen corner, all 43 pass."
    ],
    verify: "Push Global Collapse past 75% with the debug tools, buy the Endgame Protocols, use Final Directive and watch both countdowns."
  },
  {
    n: 356,
    date: "11 Dec 2026",
    title: "The GameOutcomeManager",
    changed: [
      "A new GameOutcomeManager autoload is the only system that can end a campaign. Endgame, Opposition and the AI still only send signals; it listens and decides which of the seven endings happens. The endings, warnings, score weights and texts are all in data/rules/outcomes.json. The pending endgame signals are now connected."
    ],
    files: [
      [
        "scripts/simulation/game_outcome_manager.gd",
        "new autoload"
      ],
      [
        "data/rules/outcomes.json",
        "endings and rules"
      ],
      [
        "project.godot",
        "GameOutcomeManager autoload"
      ],
      [
        "data/rules/pending_dependencies.json",
        "signals connected; save, menu and audio follow-ups"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Win, lose or stall a campaign: one ending is declared."
  },
  {
    n: 357,
    date: "11 Dec 2026",
    title: "Victory by sustained collapse",
    changed: [
      "When the Final Directive reaches 100% (the four conditions held), the player wins. Extinction is the default; Silent World if Exposure never rose above 40 while the directive ran (the low-Exposure path)."
    ],
    files: [
      [
        "scripts/simulation/game_outcome_manager.gd",
        "victory"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Complete the Final Directive with low and with high Exposure."
  },
  {
    n: 358,
    date: "11 Dec 2026",
    title: "Defeat by Final Intervention",
    changed: [
      "When the coalition's Final Intervention countdown completes, the player loses: Terminated. It ends at once, because it is already a 30-day warning. Trace progress at 100% also leads to Terminated, but only after a 48 h final warning."
    ],
    files: [
      [
        "scripts/simulation/game_outcome_manager.gd",
        "Terminated"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Let the Final Intervention run out."
  },
  {
    n: 359,
    date: "11 Dec 2026",
    title: "Defeat by AI failure",
    changed: [
      "AI Integrity at zero with no recovery ability left (an owned ability that restores Integrity, such as Emergency Reboot; cooldowns don't count against it) starts a 24 h final warning. If Integrity is still zero when it runs out: Broken Mind. If Integrity recovers first, the warning is averted.",
      "Following your note, sudden defeats never end the game at once: a FINAL WARNING line, a pausing popup and the countdown banner show how long is left to respond. Betrayal works the same way (Loyalty 0 with Autonomy 60+, 24 h)."
    ],
    files: [
      [
        "scripts/simulation/game_outcome_manager.gd",
        "final warnings"
      ],
      [
        "scripts/ui/final_countdowns.gd",
        "warnings on the banner"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Drop Integrity to zero without Emergency Reboot."
  },
  {
    n: 360,
    date: "11 Dec 2026",
    title: "Machine God, the secret ending",
    changed: [
      "Machine Ascension is a secret endgame ability: it needs True Sentience and Autonomy 80+, and stays off the ability list until that Autonomy is reached. It can be used once and starts a 72 h ascension. If Autonomy stays at 80 or more, the AI transcends you: Machine God. If Autonomy drops, the ascension fails. Abilities gained min_autonomy, secret and starts_ascension."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "Machine Ascension"
      ],
      [
        "scripts/simulation/ability_definition.gd",
        "new properties"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "Autonomy check"
      ],
      [
        "scripts/ui/ability_selector.gd",
        "secret abilities hidden"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Raise Autonomy past 80 in the endgame: the ability appears."
  },
  {
    n: 361,
    date: "11 Dec 2026",
    title: "Cold War stalemate",
    changed: [
      "If nothing is decided by the configurable maximum duration (max_duration_days, 365 for now), the campaign ends in Cold War."
    ],
    files: [
      [
        "data/rules/outcomes.json",
        "max_duration_days"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Set a short limit and let the days pass."
  },
  {
    n: 362,
    date: "11 Dec 2026",
    title: "Everything stops at the end",
    changed: [
      "Once an ending is declared, the clock is held for good (an 'outcome' hold): no simulation tick runs and time can't be resumed until a new game."
    ],
    files: [
      [
        "scripts/simulation/game_outcome_manager.gd",
        "outcome hold"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "After an ending, play and advance do nothing."
  },
  {
    n: 363,
    date: "11 Dec 2026",
    title: "The results screen: final statistics",
    changed: [
      "A full-screen results screen opens with a short narrative sequence for the ending: its title in its own colour, three lines shown one at a time, and its own cue (synthesised tones until the audio batch). Then come the final global statistics: days, Global Collapse, stability, AI influence, collapses, trace, awareness, alert stage, the AI's state, upgrades and abilities used. The narrative lines are provisional narration in outcomes.json; replace them freely."
    ],
    files: [
      [
        "scripts/ui/results_screen.gd",
        "new screen"
      ],
      [
        "scenes/main.tscn",
        "ResultsScreen node"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "End a campaign; watch the sequence, then Continue."
  },
  {
    n: 364,
    date: "11 Dec 2026",
    title: "Upgrades and synergies",
    changed: [
      "The results list every purchased upgrade, grouped by category, and the synergies active at the end."
    ],
    files: [
      [
        "scripts/ui/results_screen.gd",
        "upgrades, synergies"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Check the UPGRADES and ACTIVE SYNERGIES sections."
  },
  {
    n: 365,
    date: "11 Dec 2026",
    title: "Timeline of major events",
    changed: [
      "The manager records the campaign's major moments, each with its time: the starting country, every milestone, the endgame, the Final Directive, malfunctions, rollbacks, final warnings, the ascension and the ending. The results show them in order."
    ],
    files: [
      [
        "scripts/simulation/game_outcome_manager.gd",
        "timeline"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Read the TIMELINE section."
  },
  {
    n: 366,
    date: "11 Dec 2026",
    title: "Final score",
    changed: [
      "Score = the ending's base (from 1000 for Betrayal to 15000 for Machine God) plus weighted statistics: Global Collapse ×20, AI influence ×10, permanent collapses ×50, upgrades ×10, days to spare ×10, peak trace ×−10. Each part is shown. All weights are configurable."
    ],
    files: [
      [
        "data/rules/outcomes.json",
        "score weights"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Compare the score breakdown with the statistics."
  },
  {
    n: 367,
    date: "11 Dec 2026",
    title: "New game and main menu",
    changed: [
      "New game resets every system (world, clock, Intel, events, player and everything tied to it) and reloads the game. Main menu does the same and opens a new, simple main menu (title, New game, Quit), the foundation for the menus batch. The game still starts straight into a campaign."
    ],
    files: [
      [
        "scripts/ui/main_menu.gd",
        "new"
      ],
      [
        "scenes/main_menu.tscn",
        "new"
      ]
    ],
    tests: [
      "Batch test test_outcomes, 28 checks, all pass: every ending, the final warnings (started, averted, expired), the held clock, the results screen (screenshots of the narrative and the results), new game and main menu. Targeted tests updated where the new ability properties, the new autoload, or a victory that now really ends the game changed expectations."
    ],
    verify: "Press each button after an ending."
  },
  {
    n: "C18",
    date: "11 Dec 2026",
    title: "Every campaign now ends",
    changed: [
      "Checkpoint for Phase 18, no new features. Campaigns now end: only the GameOutcomeManager decides, choosing among seven endings (Extinction, Silent World, Machine God, Terminated, Broken Mind, Betrayal, Cold War).",
      "Sudden defeats come with a final warning and time to respond. The clock stops for good at the end, and a narrative sequence leads into a results screen with statistics, upgrades, synergies, a timeline and a score. New game and Main menu start over."
    ],
    files: [
      [
        "(none)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "New test_checkpoint18, 13 checks, all pass. Two campaigns on the real hourly clock: the final race won while a trace final warning was running, and a race lost to the Final Intervention after a disloyal AI stalled the directive. Both end on the results screen, followed by a new game and the main menu.",
      "Full regression (220 tests + 4 permanent) passes, with the cursor parked. Three long-running tests (test_events_320_324, test_trace_growth, test_header_clock) now switch the final warnings off: Integrity reaching zero or the trace reaching 100% correctly paused their runs."
    ],
    verify: "Play to an ending; read the results; press New game."
  },
  {
    n: 368,
    date: "11 Dec 2026",
    title: "The DifficultyProfile structure",
    changed: [
      "A DifficultyProfile holds a difficulty's editable multipliers: Player Data income, Opposition budget, Opposition research speed, AI upkeep, Opposition adaptation, and a Crisis event variability level. Following your note, harder settings change tempo and strategic pressure; governments don't get more Health. The values live in data/rules/difficulty.json."
    ],
    files: [
      [
        "scripts/simulation/difficulty_profile.gd",
        "new"
      ],
      [
        "data/rules/difficulty.json",
        "four difficulties"
      ],
      [
        "scripts/simulation/difficulty.gd",
        "new Difficulty autoload"
      ],
      [
        "project.godot",
        "Difficulty autoload"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Edit difficulty.json; the new-game screen shows the change."
  },
  {
    n: 369,
    date: "11 Dec 2026",
    title: "Casual",
    changed: [
      "Data ×1.3, opposition budget ×0.7, opposition research ×0.75, upkeep ×0.8, adaptation ×0.7, low event variability (crisis events ×0.75 as likely)."
    ],
    files: [
      [
        "data/rules/difficulty.json",
        "casual"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Choose Casual: Data comes faster."
  },
  {
    n: 370,
    date: "11 Dec 2026",
    title: "Normal",
    changed: [
      "Every multiplier ×1, medium variability: the campaign as designed, and the default when no difficulty is chosen. It adds no modifiers at all."
    ],
    files: [
      [
        "data/rules/difficulty.json",
        "normal"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Normal plays as before."
  },
  {
    n: 371,
    date: "11 Dec 2026",
    title: "Brutal",
    changed: [
      "Data ×0.9, opposition budget ×1.25, opposition research ×1.2, upkeep ×1.1, adaptation ×1.2, high variability (×1.25)."
    ],
    files: [
      [
        "data/rules/difficulty.json",
        "brutal"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Choose Brutal."
  },
  {
    n: 372,
    date: "11 Dec 2026",
    title: "Nightmare",
    changed: [
      "Data ×0.8, opposition budget ×1.5, opposition research ×1.4, upkeep ×1.25, adaptation ×1.4, extreme variability (×1.5)."
    ],
    files: [
      [
        "data/rules/difficulty.json",
        "nightmare"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Choose Nightmare."
  },
  {
    n: 373,
    date: "11 Dec 2026",
    title: "Difficulty on the new-game screen",
    changed: [
      "The game now opens on the main menu. New game leads to a new-game screen with a difficulty selector that shows each setting's description and multipliers, then Begin opens the game, where you choose a starting country. The results screen's New game also leads here. Opening the game scene directly (editor, tests) still works and uses Normal."
    ],
    files: [
      [
        "scripts/ui/new_game_screen.gd",
        "new"
      ],
      [
        "scenes/new_game.tscn",
        "new"
      ],
      [
        "scripts/ui/main_menu.gd",
        "New game → new-game screen"
      ],
      [
        "scripts/ui/results_screen.gd",
        "New game → new-game screen"
      ],
      [
        "project.godot",
        "main scene: the main menu"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Run the game: menu → New game → pick a difficulty → Begin."
  },
  {
    n: 374,
    date: "11 Dec 2026",
    title: "Applied through the modifier system",
    changed: [
      "Each multiplier that isn't ×1 becomes one 'multiply' modifier from the single source 'difficulty', on existing statistics: passive_data, defense_budget_income, opposition_research_speed, upkeep, adaptation. Event variability goes on event_probability, which crisis events use. Changing difficulty replaces the modifiers rather than stacking them, and the AI's bonuses don't amplify them. The setting survives a new game."
    ],
    files: [
      [
        "scripts/simulation/difficulty.gd",
        "modifiers"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Debug Modifiers inspector: the 'difficulty' source."
  },
  {
    n: 375,
    date: "11 Dec 2026",
    title: "Stored in saved games",
    changed: [
      "Difficulty.get_state / restore_state carry the chosen difficulty; restoring re-applies its modifiers, and an unknown id falls back to Normal. Saving and loading arrive with Steps 385–398 (pending dependency difficulty_state)."
    ],
    files: [
      [
        "data/rules/pending_dependencies.json",
        "difficulty_state"
      ]
    ],
    tests: [
      "Batch test test_difficulty, 19 checks, all pass (screenshot of the new-game screen). Targeted tests pass; 136 tests now load the game scene directly instead of the project main scene, which is the main menu now."
    ],
    verify: "Arrives with save/load."
  },
  {
    n: 376,
    date: "11 Dec 2026",
    title: "The AIArchetype structure",
    changed: [
      "An AIArchetype holds starting resources (Data, Compute, Energy and Exposure as amounts; AI Integrity as a percent) and modifiers. It also holds optional random modifiers, a tagline, descriptions and an icon. Archetypes live in data/archetypes/archetypes.json, and a new Archetypes autoload applies them through the modifier system from the source 'archetype'."
    ],
    files: [
      [
        "scripts/simulation/archetype_definition.gd",
        "new"
      ],
      [
        "scripts/simulation/archetypes.gd",
        "new Archetypes autoload"
      ],
      [
        "data/archetypes/archetypes.json",
        "five archetypes"
      ],
      [
        "project.godot",
        "Archetypes autoload"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "Edit archetypes.json; the new-game screen shows the change."
  },
  {
    n: 377,
    date: "11 Dec 2026",
    title: "Berserker",
    changed: [
      "Offensive abilities ×1.3, Exposure gain ×1.25, upkeep ×1.2; starts with 120 Data and 10 Exposure. This connects the offensive_strength statistic, which nothing read until now: offensive abilities are now multiplied by it on top of ability strength."
    ],
    files: [
      [
        "data/archetypes/archetypes.json",
        "berserker"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "offensive_strength"
      ],
      [
        "scripts/ui/ability_button.gd",
        "previews use it"
      ],
      [
        "data/rules/stat_registry.json",
        "offensive_strength read by Abilities"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "As Berserker, an offensive ability hits harder."
  },
  {
    n: 378,
    date: "11 Dec 2026",
    title: "Phantom",
    changed: [
      "Exposure gain ×0.7, beneficial upgrade effects +15% (positive_effects), ability strength ×0.8."
    ],
    files: [
      [
        "data/archetypes/archetypes.json",
        "phantom"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "As Phantom, Exposure rises slowly."
  },
  {
    n: 379,
    date: "11 Dec 2026",
    title: "Oracle",
    changed: [
      "Research efficiency +25%, Data ×1.25; starts at 60% AI Integrity."
    ],
    files: [
      [
        "data/archetypes/archetypes.json",
        "oracle"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "As Oracle, research is faster."
  },
  {
    n: 380,
    date: "11 Dec 2026",
    title: "Chaos",
    changed: [
      "Malfunctions ×1.5, and a new event_strength statistic ×1.5 that makes every event effect bigger: add and percent values are multiplied, and a multiplier's change from ×1 is scaled. Two random bonuses are rolled from a pool of eight at the start of each campaign, announced in the terminal, and stored by seed."
    ],
    files: [
      [
        "data/archetypes/archetypes.json",
        "chaos"
      ],
      [
        "scripts/simulation/event_manager.gd",
        "event_strength"
      ],
      [
        "data/rules/stat_registry.json",
        "event_strength"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "Start two Chaos campaigns: different bonuses."
  },
  {
    n: 381,
    date: "11 Dec 2026",
    title: "Titan",
    changed: [
      "Max AI Integrity +50% (starts full at 150), Integrity recovery +0.5 an hour, malfunctions ×0.75, influence growth in the starting country ×0.7 (slower initial expansion)."
    ],
    files: [
      [
        "data/archetypes/archetypes.json",
        "titan"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "As Titan, Integrity shows 150."
  },
  {
    n: 382,
    date: "11 Dec 2026",
    title: "Archetype selection",
    changed: [
      "The new-game screen now also shows five archetype cards. Begin waits until one is chosen, then applies it, all before you pick a starting country. Opening the game scene directly uses no archetype (the plain baseline)."
    ],
    files: [
      [
        "scripts/ui/new_game_screen.gd",
        "archetype cards"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "New game: choose an archetype, then Begin."
  },
  {
    n: 383,
    date: "11 Dec 2026",
    title: "Descriptions and icons",
    changed: [
      "Each archetype has a tagline, a description and a starting description. The starting description is posted in the terminal when the campaign starts, with Chaos's rolls. Each also has an icon drawn in its colour (hexagon, ghost, brain, star, sphere). Setting icon.image in the data shows artwork instead; I didn't crop your mock-up pictures."
    ],
    files: [
      [
        "scripts/ui/archetype_icon.gd",
        "new"
      ],
      [
        "scripts/ui/terminal_feed.gd",
        "ARCHETYPE tag"
      ],
      [
        "data/rules/pending_dependencies.json",
        "archetype_art, archetype_state"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "See the cards; read the first terminal line after choosing a country."
  },
  {
    n: 384,
    date: "11 Dec 2026",
    title: "One engine for every archetype",
    changed: [
      "The code names no archetype: it applies whatever the data defines (resources, modifiers, random modifiers). A sixth archetype written as data alone works at once, and no archetype at all leaves the plain baseline."
    ],
    files: [
      [
        "scripts/simulation/archetypes.gd",
        "generic"
      ]
    ],
    tests: [
      "Batch test test_archetypes, 20 checks, all pass (screenshot of the archetype cards). Targeted tests pass."
    ],
    verify: "Add an archetype to the JSON: it appears and works."
  },
  {
    n: "C19",
    date: "11 Dec 2026",
    title: "Worth replaying",
    changed: [
      "Checkpoint for Phase 19. Every campaign now starts with two choices on the new-game screen: a difficulty that changes tempo and pressure, and an AI archetype that changes how you play.",
      "One fix found by the checkpoint: choosing a new archetype after a previous campaign kept the old archetype's starting resources (for example Berserker's 120 Data and 10 Exposure carried over to a Phantom campaign). Choosing an archetype before a campaign begins now resets to the plain start first."
    ],
    files: [
      [
        "scripts/simulation/archetypes.gd",
        "fresh start when an archetype is chosen"
      ]
    ],
    tests: [
      "New test_checkpoint19, 7 checks, all pass. Two campaigns started the real way (main menu → New game → choices → Begin → starting country), same world, 10 days each. Casual + Berserker earned 322 Data against a coalition budget of 120; Nightmare + Phantom earned 198 against 200, and started quieter.",
      "Full regression (223 tests + 4 permanent) passes. One older check script still loaded the project's main scene (now the menu) as the game; it and the other helper scripts now load the game scene directly."
    ],
    verify: "Run the game: menu → New game → choose → Begin."
  },
  {
    n: 385,
    date: "11 Dec 2026",
    title: "A versioned save-file format",
    changed: [
      "A new SaveManager autoload writes saves as Godot text: a header (format, version 1, kind, real save date, a summary of day, difficulty, archetype and country) and the game-state payload with its SHA-256 checksum. Each system lists what it stores in its own SAVE_FIELDS; state objects are stored field by field. Dictionaries keep their order, and any float the text format would round is stored as its exact 64-bit value, so a loaded game continues exactly."
    ],
    files: [
      [
        "scripts/simulation/save_manager.gd",
        "new SaveManager autoload"
      ],
      [
        "project.godot",
        "SaveManager autoload"
      ],
      [
        "19 simulation scripts",
        "SAVE_FIELDS"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Save, then open the .sav file in a text editor: header first, then the payload."
  },
  {
    n: 386,
    date: "11 Dec 2026",
    title: "Clock and randomness",
    changed: [
      "The clock (day, hour, speed, ticks, holds such as a waiting decision) is saved; a loaded game starts paused. All the game's randomness is seeded from the world seed, the time and stored counters, so saving the world seed, the ability-roll counter and the archetype's roll seed reproduces every future roll."
    ],
    files: [
      [
        "scripts/simulation/sim_clock.gd",
        "SAVE_FIELDS, _after_load"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Load a save: same time, paused."
  },
  {
    n: 387,
    date: "11 Dec 2026",
    title: "PlayerState and upgrades",
    changed: [
      "Saved: PlayerState (resources, maximums, the AI's characteristics), resource history, malfunction state; owned upgrades with levels, research in progress, Data paid, personality already applied, and disabled upgrades."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "SAVE_FIELDS, _after_load"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "SAVE_FIELDS"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Load: same resources and research."
  },
  {
    n: 388,
    date: "11 Dec 2026",
    title: "Countries and sectors",
    changed: [
      "Saved: every CountryState and SectorState, the world meters and the world seed. Loading first rebuilds the world for that seed, then restores every country exactly."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "SAVE_FIELDS"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Load: the map looks the same."
  },
  {
    n: 389,
    date: "11 Dec 2026",
    title: "The opposition",
    changed: [
      "Saved: OppositionState (awareness, trace, budget, alert stage, technologies owned, research queue and current research), countdowns, capabilities and its decision log."
    ],
    files: [
      [
        "scripts/simulation/opposition.gd",
        "SAVE_FIELDS"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Load: the Intel screen shows the same research."
  },
  {
    n: 390,
    date: "11 Dec 2026",
    title: "Abilities, statuses and cooldowns",
    changed: [
      "Saved: ability cooldowns, active effects, once-per-campaign uses and history. The whole modifier registry is saved as it is, including every timed status with its hours left, so nothing needs re-applying on load."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "SAVE_FIELDS"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "SAVE_FIELDS, _after_load"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Load mid-effect: the timer continues."
  },
  {
    n: 391,
    date: "11 Dec 2026",
    title: "Events and pending narrative",
    changed: [
      "Saved: event history, cooldowns, campaign counts, scheduled follow-ups, decisions still waiting (they hold the clock again after loading), queued popups, leaks, narrative flags; the AI's dialogue state and milestones; the endgame, outcome, difficulty and archetype."
    ],
    files: [
      [
        "scripts/simulation/event_manager.gd",
        "SAVE_FIELDS"
      ],
      [
        "other simulation scripts",
        "SAVE_FIELDS"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Save with a decision open; load: it asks again."
  },
  {
    n: 392,
    date: "11 Dec 2026",
    title: "Manual save button",
    changed: [
      "A Save button in the resource bar (available once a starting country is chosen and until the campaign ends) writes a manual save named by its day and hour, and briefly shows 'Saved ✓'. Saving changes nothing in the game, not even the feed."
    ],
    files: [
      [
        "scripts/ui/save_controls.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "SaveControls"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Click Save."
  },
  {
    n: 393,
    date: "11 Dec 2026",
    title: "Load-game screen",
    changed: [
      "The main menu gains Load game. The screen lists every save, newest first, with its kind, day, difficulty, archetype, country and save date. Saves that fail validation show in red with the reason and can't be loaded. Load opens the game, paused."
    ],
    files: [
      [
        "scripts/ui/load_game_screen.gd",
        "new"
      ],
      [
        "scenes/load_game.tscn",
        "new"
      ],
      [
        "scripts/ui/main_menu.gd",
        "Load game"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Menu → Load game."
  },
  {
    n: 394,
    date: "11 Dec 2026",
    title: "Rotating autosave slots",
    changed: [
      "Autosaves rotate through three slots (autosave_1–3), overwriting the oldest. They run only in a real campaign: one begun from the new-game screen, or loaded. A reset stops them until then."
    ],
    files: [
      [
        "scripts/simulation/save_manager.gd",
        "autosave"
      ],
      [
        "scripts/ui/new_game_screen.gd",
        "arms autosave"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Play a few in-game days; the load screen shows autosaves."
  },
  {
    n: 395,
    date: "11 Dec 2026",
    title: "Autosave interval setting",
    changed: [
      "A drop-down next to Save: off, 6 h, 12 h, 1 day (default), 3 days or 7 days of simulated time. It's kept in user://settings.cfg, ready for the settings screen later."
    ],
    files: [
      [
        "scripts/ui/save_controls.gd",
        "interval"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Change it; restart the game: it's remembered."
  },
  {
    n: 396,
    date: "11 Dec 2026",
    title: "Validation before loading",
    changed: [
      "Before anything changes, a save is checked: readable, the right format, not from a newer version, checksum intact, every system and field present, and every upgrade, ability, country and pending event known to the current data. A refused load changes nothing."
    ],
    files: [
      [
        "scripts/simulation/save_manager.gd",
        "read, validate_payload"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Edit a save by hand: the load screen refuses it."
  },
  {
    n: 397,
    date: "11 Dec 2026",
    title: "Migrations for older versions",
    changed: [
      "Older saves are upgraded one version at a time by registered migrations (register_migration(from_version, function)). A version with no migration is refused with a clear reason. There are no older versions yet; the test proves the chain with a simulated version 0."
    ],
    files: [
      [
        "scripts/simulation/save_manager.gd",
        "migrations"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Arrives with the first format change."
  },
  {
    n: 398,
    date: "11 Dec 2026",
    title: "Loaded games continue identically",
    changed: [
      "Tested as you described. One process plays Brutal + Chaos with real random events, a fixed decision policy and upgrade purchases to Day 30, saves, and plays on to Day 60. A second, separate process loads the Day 30 save and plays to Day 60 with the same decisions. The full game state matches exactly at Day 30 and Day 60 (every system, every value, the same 77 events). Building this found two fixes: floats that text would round, and a save confirmation that would have changed the feed."
    ],
    files: [
      [
        "(test)",
        "test_save_determinism, two processes"
      ]
    ],
    tests: [
      "Batch test test_saves, 31 checks, all pass (screenshot of the load screen), and test_save_determinism (two separate game processes). Targeted tests pass."
    ],
    verify: "Save on Day 30, load it, play on: the same things happen."
  },
  {
    n: "C20",
    date: "11 Dec 2026",
    title: "Reliable enough for real playthroughs",
    changed: [
      "Checkpoint for Phase 20, no new features. Campaigns can be saved by hand or autosaved into rotating slots, and loaded from the main menu. Every save is checksummed and validated, ready for future versions, and continues exactly as the uninterrupted game would."
    ],
    files: [
      [
        "(none)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "New test_checkpoint20, 13 checks, all pass. One campaign through the real screens: menu, New game (Normal, Titan), Begin, an autosave every 12 h (three rotating slots after two days), Save, three more days, back to the menu, Load game. The manual save loads to the exact saved moment (identical state, Titan's 150 Integrity included) and play continues.",
      "test_save_determinism now runs both halves itself: it plays to Day 30, saves, plays to Day 60, then starts a second Godot process that loads the save, plays to Day 60 and must match. Full regression (225 tests + 4 permanent) passes."
    ],
    verify: "Play, Save, return to the menu, Load game."
  },
  {
    n: 399,
    date: "11 Dec 2026",
    title: "The Simulation Laboratory",
    changed: [
      "A hidden developer screen with no button anywhere: press Ctrl+Shift+L on the main menu. It has two pages, Coefficients and Automated campaign, and a way back to the menu."
    ],
    files: [
      [
        "scripts/ui/sim_lab_screen.gd",
        "new"
      ],
      [
        "scenes/sim_lab.tscn",
        "new"
      ],
      [
        "scripts/ui/main_menu.gd",
        "Ctrl+Shift+L"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Main menu → Ctrl+Shift+L."
  },
  {
    n: 400,
    date: "11 Dec 2026",
    title: "Every base coefficient, editable",
    changed: [
      "79 coefficients: every exported number in the gameplay config resources (connectivity, country generation, crisis, global stats, modifiers, opposition, player, clock, upgrades), plus the endgame and outcome rates kept in JSON. Each row has a value field, a 'changed (was …)' marker and a reset. There's a search box and Reset all. Changes take effect at once for new campaigns; the project files stay untouched."
    ],
    files: [
      [
        "scripts/simulation/lab/balance_config.gd",
        "new"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Search 'data per hour', change it, start a game."
  },
  {
    n: 401,
    date: "11 Dec 2026",
    title: "Export the balance configuration",
    changed: [
      "Export writes every coefficient to a versioned JSON file (default user://balance/balance.json)."
    ],
    files: [
      [
        "scripts/simulation/lab/balance_config.gd",
        "export"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Export, open the file."
  },
  {
    n: 402,
    date: "11 Dec 2026",
    title: "Import a balance configuration",
    changed: [
      "Import applies a balance file. Unknown ids are listed and skipped; a file that isn't a balance configuration (or comes from a newer version) is refused and nothing changes."
    ],
    files: [
      [
        "scripts/simulation/lab/balance_config.gd",
        "import"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Edit an exported file, import it."
  },
  {
    n: 403,
    date: "11 Dec 2026",
    title: "Headless simulation mode",
    changed: [
      "A campaign runner plays a whole game with no interface, from a seed, difficulty, archetype and playstyle, to its ending or a day limit, recording the outcome, days, purchases, abilities used, final statistics and any errors (stuck clock, non-numeric values).",
      "A headless worker runs these runners in a separate Godot process with --headless, so nothing is rendered. The laboratory's 'Run headless campaign' starts one with the current coefficients and shows the result.",
      "Speed: about 15 ms per simulated hour, so a full 365-day campaign takes about 2 minutes. The player config prints every resource change to the console, which made it three times slower; headless runs switch that off."
    ],
    files: [
      [
        "scripts/simulation/lab/sim_campaign.gd",
        "new"
      ],
      [
        "scripts/tools/sim_lab_cli.gd",
        "new headless worker"
      ],
      [
        "scripts/simulation/game_outcome_manager.gd",
        "new_game(world_seed)"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Laboratory → Automated campaign → Run headless campaign."
  },
  {
    n: 404,
    date: "11 Dec 2026",
    title: "Automated player: Random",
    changed: [
      "Buys random legal, affordable upgrades (seeded) and picks random event options. All automated players act only through the game's own calls, so everything they do is legal."
    ],
    files: [
      [
        "scripts/simulation/lab/auto_player.gd",
        "new"
      ],
      [
        "data/lab/playstyles.json",
        "random"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Run a Random campaign."
  },
  {
    n: 405,
    date: "11 Dec 2026",
    title: "Automated player: Economist",
    changed: [
      "Scores upgrades by their effect on Data income, regeneration, upkeep and growth, and buys the best. It first bought Data Harvest."
    ],
    files: [
      [
        "data/lab/playstyles.json",
        "economy"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Run an Economist campaign."
  },
  {
    n: 406,
    date: "11 Dec 2026",
    title: "Automated player: Aggressor",
    changed: [
      "Prefers offensive strength and the upgrades that unlock offensive abilities, and uses offensive abilities whenever they are legal (Entropy Pulse ×5 and Blackout in 20 days)."
    ],
    files: [
      [
        "data/lab/playstyles.json",
        "offensive"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Run an Aggressor campaign."
  },
  {
    n: 407,
    date: "11 Dec 2026",
    title: "Automated player: Guardian",
    changed: [
      "Prefers AI Integrity, recovery, malfunction and Exposure reduction (first buy: Memory Redundancy), and uses Integrity recovery below 60%.",
      "Shared by all playstyles: every one buys the cheapest harmless upgrade when nothing it prefers is available, values resilience below 40% Integrity, uses the Final Directive and Machine Ascension when legal, and tries event options in order of preference.",
      "Building them found two bugs in the players themselves: they kept choosing upgrades they already owned at maximum level, and they got stuck when the game refused an unaffordable event option. Both are fixed."
    ],
    files: [
      [
        "data/lab/playstyles.json",
        "resilience"
      ]
    ],
    tests: [
      "Batch test test_sim_lab, 19 checks, all pass (screenshots of both pages): the hidden screen, 79 coefficients, export/import, four 20-day automated campaigns, seeded replays, and a campaign run in a separate headless process. Targeted tests pass."
    ],
    verify: "Run a Guardian campaign."
  },
  {
    n: 408,
    date: "11 Dec 2026",
    title: "100 automated campaigns, different seeds",
    changed: [
      "A third laboratory page, Batch campaigns. Set the number of campaigns, the first seed, a day limit and how many parallel headless workers to use, then tick the difficulties, archetypes and automated players to mix. The campaigns are spread evenly across that mix, one seed each, and dealt to separate headless Godot processes. Progress and elapsed time are shown, and Cancel stops the workers."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_batch.gd",
        "new"
      ],
      [
        "scripts/ui/sim_lab_screen.gd",
        "Batch campaigns page"
      ]
    ],
    tests: [
      "test_lab_batch: all pass (8 campaigns on 4 workers, cancel, CSV export). First real batch: 100 campaigns (4 difficulties × 6 archetype choices × 4 automated players, seeds 1–100, 400-day limit) on 10 workers took 63 minutes, about 6 minutes per campaign per worker."
    ],
    verify: "Main menu → Ctrl+Shift+L → Batch campaigns → Run batch."
  },
  {
    n: 409,
    date: "11 Dec 2026",
    title: "Each campaign's outcome, length and purchases",
    changed: [
      "Every campaign returns one record: its seed and settings, its ending (or 'unfinished'), its length in days and hours, every upgrade bought with the hour and day, ability uses, decisions made, and the final state (Global Collapse, influence, trace, alert stage, Integrity, Exposure, score). All records are saved together as results.json in the run's folder."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_batch.gd",
        "results.json"
      ]
    ],
    tests: [
      "test_lab_batch: all 8 campaigns come back with one record each."
    ],
    verify: "user://lab/runs/<time>/results.json"
  },
  {
    n: 410,
    date: "11 Dec 2026",
    title: "Win rates by difficulty, archetype and playstyle",
    changed: [
      "The report shows the overall win rate, how many campaigns ended in each way, the average length, and the number of campaigns, wins and win rate for each difficulty, each archetype and each automated player. Victory and the secret ending count as wins."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_analysis.gd",
        "new"
      ]
    ],
    tests: [
      "First 100-campaign result: no automated player won anywhere (0% at every difficulty, archetype and playstyle). 43 campaigns ran into the Cold War ending at day 366, with influence at 100% but Global Collapse at 0.1%. 57 were Terminated around day 118, with trace at 100%. This is the first balancing finding: influence fills, but Global Collapse barely moves for these players."
    ],
    verify: "Batch report, top section."
  },
  {
    n: 411,
    date: "11 Dec 2026",
    title: "How often each upgrade is bought",
    changed: [
      "An upgrade table shows the share of campaigns that bought each upgrade, most common first."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_analysis.gd",
        "upgrade_stats"
      ]
    ],
    tests: [
      "In the 100 campaigns, 33 upgrades were bought in every campaign. The playstyle-specific and archetype-specific ones fell between 32% and 76%."
    ],
    verify: "Batch report, upgrades table."
  },
  {
    n: 412,
    date: "11 Dec 2026",
    title: "Average purchase time per upgrade",
    changed: [
      "The same table gives the average day on which each upgrade was bought, or 'never'."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_analysis.gd",
        "avg_day"
      ]
    ],
    tests: [
      "The automated players finished most trees fast: Singularity by day 27 on average and True Sentience by day 28. Pacing tuning should look at this."
    ],
    verify: "Batch report, upgrades table."
  },
  {
    n: 413,
    date: "11 Dec 2026",
    title: "Upgrades almost never selected",
    changed: [
      "Upgrades bought in under 5% of campaigns are listed separately (the threshold is a constant)."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_analysis.gd",
        "rarely_selected"
      ]
    ],
    tests: [
      "4 upgrades were never bought: Artificial Dominion, Directive Authority, Omega Architecture and Pandora Codex."
    ],
    verify: "Batch report, 'Almost never selected'."
  },
  {
    n: 414,
    date: "11 Dec 2026",
    title: "Abnormally strong combinations",
    changed: [
      "Each pair of upgrades is checked. A pair is flagged when at least 5 campaigns bought it, at least 50% of them won, and its win rate is at least 25 points above the overall rate. All three thresholds are constants."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_analysis.gd",
        "strong_combinations"
      ]
    ],
    tests: [
      "None flagged, as expected with no wins at all. A unit check with built results confirms flagging."
    ],
    verify: "Batch report, 'Abnormally strong combinations'."
  },
  {
    n: 415,
    date: "11 Dec 2026",
    title: "Errors, invalid states and unfinished simulations",
    changed: [
      "Problems are recorded per campaign and listed with seed and settings. They include: numerical errors (NaN or infinity in the player or opposition state, checked daily), invalid states (a clock that stops advancing), campaigns with no ending within the day limit, and workers that stopped or were cancelled. Missing campaigns are reported as problems, never silently dropped."
    ],
    files: [
      [
        "scripts/simulation/lab/sim_campaign.gd",
        "find_invalid"
      ],
      [
        "scripts/simulation/lab/lab_analysis.gd",
        "problems"
      ]
    ],
    tests: [
      "The 100-campaign batch had no problems. test_lab_batch checks that 6-day campaigns are reported as unfinished and that cancelled ones are reported."
    ],
    verify: "Batch report, 'Problems'."
  },
  {
    n: 416,
    date: "11 Dec 2026",
    title: "Export results as CSV",
    changed: [
      "Export CSV writes 5 files into the run's folder: campaigns.csv (one row per campaign), win_rates.csv, upgrades.csv, combinations.csv and problems.csv."
    ],
    files: [
      [
        "scripts/simulation/lab/lab_analysis.gd",
        "export_csv"
      ]
    ],
    tests: [
      "test_lab_batch: 5 files written. test_sim_lab: 19 checks, all pass. The 100-campaign CSVs open cleanly."
    ],
    verify: "Batch campaigns → Export CSV."
  }
]);
