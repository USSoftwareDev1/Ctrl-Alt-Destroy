// Build log data: Steps 100–199 and their checkpoints
// Loaded by index.html, in order; each file adds its entries to window.STEPS.
window.STEPS = (window.STEPS || []).concat([
  {
    n: "106–112",
    date: "8 Dec 2026",
    title: "Tree D: Abstract Concealment (7 upgrades)",
    changed: [
      "Fourth research tree, in its own tab: Tree D, Abstract Concealment. It only changes fictional detection scores (Exposure), as your note says, with your table's 7 upgrades at your prices: Phantom Presence (8), Quiet Mode (12), False Echo (16), Spectral Core (22), Null Signature (30), Disappearing Act (38), Event Horizon (50). All values are editable in data/upgrades/upgrades.json.",
      "Branching layout (my proposal, editable). Phantom Presence opens three branches: Quiet Mode (dampening), False Echo (deception) and Spectral Core (ability concealment). Quiet Mode leads to Null Signature. Disappearing Act needs False Echo and Spectral Core. Event Horizon needs Null Signature and Disappearing Act.",
      "Now working: Exposure gain (−20%, −35%) shrinks every rise in Exposure, and Passive Exposure gain (−10%) shrinks rises that happen on their own. Today the only such rise is Exposure upkeep, so both apply there; future Exposure sources will use the same effects.",
      "Now working: Passive Exposure decay. Null Signature lowers Exposure by 0.15 every tick, never below 0, logged as \"Exposure decay\". Pausing stops it.",
      "Quiet Mode's Data income −10% uses the same passive Data effect as Tree A, so it nets against Autonomous Learning's +20%. Event Horizon's available Compute −20% lowers Max Compute, so Compute drops with it (80 / 80 on its own).",
      "Stored and shown as \"(not active yet)\": False Echo's trace-meter debuff and Disappearing Act's trace suppression (both unlocks), and Spectral Core's Exposure from abilities −15%. Abilities don't exist yet.",
      "New generic effect types: exposure_gain, passive_exposure_gain and exposure_decay, with names in config/modifier_config.tres."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited (Tree D's 7 upgrades)"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (Exposure decay each tick)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (Exposure gain effects on Exposure upkeep)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "edited"
      ],
      [
        "config/modifier_config.tres",
        "edited (new effect names, inactive effects)"
      ]
    ],
    tests: [
      "New test, 27 checks, all pass, with no engine errors. Tree D holds the table's 7 names, costs, category and branching prerequisites, in a fourth tab, and all four tabs fit. Tier rows 1–4 with the converging nodes centred, and the whole tree on screen. Effects read as in the table, including two unlocks and one inactive effect.",
      "Bought all 7 with real clicks through the panel. Phantom Presence: passive gain ×0.9. Quiet Mode: Exposure gain ×0.8 and an hour's Data income 0.9 instead of 1. False Echo and Disappearing Act: their abilities unlocked. Spectral Core: stored.",
      "Null Signature: Exposure 10 → 9.85 after one tick (logged \"Exposure decay\"), 0.1 → 0 and never below, and no decay while paused. Event Horizon: Exposure gain ×0.45, Max Compute 80 with Compute lowered to it, and the bar reading \"80 / 80\".",
      "Devolved all 7 newest-first (Phantom Presence refused while its branches were owned). Refunds were 50% of each cost (25, 19, 15, 11, 8, 6, 4). Every effect was gone, with Max Compute 100 again and the unlocks locked, and without Null Signature there was no decay.",
      "With a test-only 2 Exposure/h upkeep: ×0.9 → 1.8, then ×0.8 → 1.44, then with Event Horizon 0.81. Over 10 hours with decay, Exposure reached exactly 6.75 (decay runs before upkeep each hour, so hour 1 had nothing to decay).",
      "Phase 8 tests (Trees A–D and the tier layout) all pass, as do the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5), click AI Lab and open the Abstract Concealment tab.",
      "Give yourself Data (DEBUG Resources), buy down to Null Signature, set Exposure to 10 and start the clock: Exposure falls 0.15 an hour.",
      "Buy Event Horizon: Compute shows 80 / 80. Devolve to get half back."
    ],
    note: "Second screenshot: shots/tree_d_start.png (Tree D at the start of a game)."
  },
  {
    n: "113–119",
    date: "8 Dec 2026",
    title: "Tree E: Resource Generation (7 upgrades)",
    changed: [
      "Fifth research tree, in its own tab: Tree E, Resource Generation, with your table's 7 upgrades at your prices: Data Harvest (8), Efficient Allocation (12), Resource Recycling (16), Energy Optimization (22), Virtual Foundry (28), Autonomous Economy (38), Infinity Engine (55). All values are editable in data/upgrades/upgrades.json.",
      "Branching layout (my proposal, editable). Data Harvest opens three branches: Efficient Allocation, Resource Recycling and Energy Optimization. Energy Optimization leads to Virtual Foundry. Autonomous Economy needs Efficient Allocation and Resource Recycling. Infinity Engine needs Virtual Foundry and Autonomous Economy.",
      "Now working: Passive Data +10% and Data generation +30% use the passive Data effect, so all Data bonuses and penalties from every tree add together.",
      "Now working: Upgrade costs −5%. Every upgrade's price drops 5% on the node, in the tooltip and on the Buy button, and that lower price is what you pay. Refunds are now worked out from the price actually paid for each level.",
      "Now working: Devolution refund increases to 65%. The refund share rises from 50% to 65% (+15, editable), with the tooltip previewing \"Devolution refund %: 50 → 65\". Energy consumption −20% applies to Energy upkeep today and to any future Energy use.",
      "Interpretations: \"Exposure +10%\" is Exposure gain +10%, a drawback that partly cancels Tree D's reductions. \"Integrity upkeep increases\" gave no amount, so it's a +10% placeholder on AI Integrity upkeep; change it in the data.",
      "Stored and shown as \"(not active yet)\": Compute regeneration +25% and Energy regeneration +50%, since nothing regenerates Compute or Energy yet.",
      "New generic effect types: upgrade_cost, refund_percent and energy_consumption. Upgrades gained get_cost() and get_refund_percent()."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited (Tree E's 7 upgrades)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (price effect, refund on price paid, refund share effect, Energy consumption)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (preview base for the refund share)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "edited"
      ],
      [
        "config/modifier_config.tres",
        "edited (new effect names, inactive effects)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (shows the current price)"
      ],
      [
        "scripts/ui/upgrade_details_panel.gd",
        "edited (Buy shows the current price)"
      ]
    ],
    tests: [
      "New test, 24 checks, all pass, with no engine errors. Tree E holds the table's 7 names, costs, category and branching prerequisites, in a fifth tab, and all five tabs fit. Tier rows 1–4 with the converging nodes centred, and the whole tree on screen. Effects read as in the table, including the refund preview 50 → 65 and the two inactive effects.",
      "Bought all 7 with real clicks through the panel. Data Harvest: an hour's income 1.1. Efficient Allocation: paid its full 12, then every price ×0.95 (Resource Recycling 15.2, Infinity Engine 52.25), shown on the node, in the tooltip and on the Buy button (\"Buy 15.2 Data\") and actually charged.",
      "Resource Recycling: refund share 65%, so Data Harvest refunds 5.2 of 8 and Resource Recycling 9.88 of 15.2. Energy Optimization: Energy ×0.8. Autonomous Economy: income 1.4, Exposure gain ×1.1. Infinity Engine: AI Integrity upkeep ×1.1. Regeneration stored.",
      "Devolved all 7 newest-first. Refunds were 65% of the prices paid (33.9625, 23.465, 17.29, 13.585, 9.88), then 50% once Resource Recycling was gone (6, 4). Every effect was gone, prices back to the table, and nodes reset.",
      "With test-only upkeep: Energy 5 → 4, AI Integrity 2 → 2.2, Exposure 1 → 1.1.",
      "Phase 8 tests (Trees A–E and the tier layout) all pass, as do the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5), click AI Lab and open the Resource Generation tab.",
      "Give yourself Data (DEBUG Resources) and buy Data Harvest, then Efficient Allocation: every other node's price drops 5% (e.g. Resource Recycling 15.2).",
      "Buy Resource Recycling, then devolve something: you get 65% of what you paid back instead of 50%."
    ],
    note: "Second screenshot: shots/tree_e_all.png (all 7 bought)."
  },
  {
    n: "120–126",
    date: "8 Dec 2026",
    title: "Tree F: AI Specializations (7 upgrades) + AND / OR / EXCLUSIVE prerequisites",
    changed: [
      "Sixth and last research tree, in its own tab: Tree F, AI Specializations, with your table's 7 upgrades at your prices: Predator, Phantom and Architect Protocol (20 each), Leviathan, Wraith and Oracle (45 each), Singularity (75). This completes Phase 8's 42 upgrades, 7 per tree.",
      "Layout as in your reference: each Protocol leads straight down to its final specialization (Predator → Leviathan, Phantom → Wraith, Architect → Oracle), and Singularity sits below all three. The three Protocols can all be owned together.",
      "EXCLUSIVE: Leviathan, Wraith and Oracle are mutually exclusive, so you can only have one final specialization at a time. The others read EXCLUDED with \"Excluded by: …\" in the tooltip, each lists \"Can't be combined with: …\", and the row is captioned \"MUTUALLY EXCLUSIVE\".",
      "OR: Singularity, the ultimate evolution of the AI whichever path you took, needs any one of Leviathan, Wraith or Oracle. Its lines are dashed, it's captioned \"ANY ONE REQUIRED\", and its tooltip reads \"Requires any one of: Leviathan or Wraith or Oracle\".",
      "Your design decision, enforced: you can't devolve your final specialization while Singularity is owned (\"Needed by Singularity; devolve that first.\"). To switch, devolve Singularity, then your specialization, then pick another.",
      "Engine (new permanent rule, all in the data file and reusable by any tree):",
      "AND: every entry in \"prerequisites\" must be owned.",
      "OR: an entry like \"leviathan|wraith|oracle\" is met by owning any one of them.",
      "EXCLUSIVE: upgrades sharing an \"exclusive_group\" name (a new optional upgrade property) can't be owned together; pairwise \"exclusions\" still work too.",
      "Devolving protects an OR option only while it's the last owned option in that entry. The loader reports misspelt options.",
      "Effects that work now: Exposure gain, resource income −10% (passive Data, the only income so far), Research efficiency +25% (divides research time), Research cost −20% (the upgrade-cost effect, stacking with Tree E's −5%), Maximum Compute +20%, and All positive modifiers +10% (the same boost as Recursive Intelligence, so the two stack).",
      "Stored and shown as \"(not active yet)\": offensive ability strength and ability cooldowns (no abilities yet), and AI instability. \"Increases sharply\" gave no amount, so it's a +50% placeholder; change it in the data."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited (Tree F's 7 upgrades; 42 in total)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (AND/OR prerequisites, exclusive groups, research efficiency)"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "edited (exclusive_group property, OR-aware checks)"
      ],
      [
        "scripts/ui/research_tree.gd",
        "edited (dashed OR lines, ANY ONE REQUIRED / MUTUALLY EXCLUSIVE captions, OR-aware layout)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (\"Requires any one of\" tooltips)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "edited"
      ],
      [
        "config/modifier_config.tres",
        "edited (new effect names, inactive effects)"
      ]
    ],
    tests: [
      "New test, 38 checks, all pass, with no engine errors. 42 upgrades with no problems, and Tree F's names, costs and relationships come from the data. Six tabs, all fitting. The layout matches the reference (finals under their protocols, Singularity centred), with 3 solid and 3 dashed lines and both captions placed correctly. Effects and relationship tooltips read as in the table.",
      "With real clicks through the panel: all three Protocols owned together, with income ×0.9, Exposure gain ×0.75 and research efficiency ×1.25. Singularity stayed locked until a final was owned. Leviathan excluded Wraith and Oracle (refused even in code), and its dashed line to Singularity turned green.",
      "Singularity gave boost ×1.1, which strengthens Phantom's −25% but not Leviathan's +30% drawback. Devolving Leviathan was refused (\"Needed by Singularity; devolve that first.\").",
      "Switching: devolving Singularity then Leviathan refunded 60, after which Oracle was buyable (prices ×0.8, Max Compute 120) and Singularity bought via Oracle. Then the same via Wraith (Exposure gain ×0.35). Devolving everything reset every effect.",
      "Reusable engine, with test-only data: a misspelt OR option is reported. X needing \"A and (B or C)\" unlocked only with A plus one of B and C. With both B and C owned C could be devolved, but then B was protected. An exclusive group of three blocked the other two. Research efficiency +25% turned 10 h into 8 h.",
      "Phase 8 tests (all six trees and the tier layout) pass, as do the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5), click AI Lab and open the AI Specializations tab. Hover Singularity: \"Requires any one of: Leviathan or Wraith or Oracle\".",
      "Give yourself Data (DEBUG Resources), buy a Protocol and its final specialization: the other two finals turn EXCLUDED. Buy Singularity.",
      "Try to devolve your specialization: refused until you devolve Singularity first. Then devolve it and pick a different one."
    ],
    note: "Phase 8 complete: 42 upgrades across six trees. Second screenshot: shots/tree_f_start.png (Tree F at the start of a game)."
  },
  {
    n: "C8",
    date: "8 Dec 2026",
    title: "Different upgrade combinations already produce different playstyles",
    changed: [
      "No new features: this checkpoint verifies Phase 8 as a whole. The full regression was run, and only test expectations needed updating.",
      "The same 60-day game (same world, South Asia start, Data reset to 0 after buying) was played with six different builds. Each ended in a clearly different state:",
      "Baseline (no upgrades): global influence 14.5%, 27 countries reached, 1,799 Data earned.",
      "Expansion (Tree B): 39.0% global influence (2.7× baseline) and 44 countries, the furthest spread, with 2,495 Data thanks to Digital Echo.",
      "Processing (Tree A): Max Compute 160.5, research ×0.835, 25.0% influence (AI growth) and 2,469 Data.",
      "Economy (Tree E + Oracle): the most Data (2,519) with prices at ×0.75 and research ×0.8, but spreads no further than baseline and is 10% more noticeable.",
      "Stealth (Tree D + Wraith): Exposure gain ×0 and Max Compute 80, earning less Data (1,620).",
      "Predator (Leviathan + Singularity): Exposure gain ×1.3 (loud), less Data, with its offensive strength waiting for abilities.",
      "Balance note for later: the full stealth build's Exposure gain reductions add up to −120%, so they stop at −100% and the AI becomes completely undetectable. You may want smaller values, or a minimum Exposure gain, once Exposure matters.",
      "The game is deterministic: replaying the Expansion build gave exactly the same result."
    ],
    files: [],
    tests: [
      "Checkpoint test, 9 checks, all pass (81 s). Expansion spreads furthest (more than 25% above baseline), Economy earns the most Data with the cheapest prices, Processing has the biggest Max Compute and faster research, Stealth has the lowest Exposure gain but less Data and Compute, and Predator is louder and earns less. All six builds end in different states, and a replay is identical.",
      "Full regression (every scratch test plus the three permanent tests): all pass after updating six older tests for this phase's two engine additions. Max Integrity adds a seventh saved player value and shows Integrity as \"100% / 100%\" in the bar; exclusive_group adds a fifteenth upgrade property. One click retry in the map outline test came from real mouse movement over the window."
    ],
    verify: [
      "Start two games with different builds: give yourself Data (DEBUG Resources), buy all of Influence and Expansion in one game, and all of Abstract Concealment in another. Pick the same starting country and let them run: the first spreads far faster, the second earns less Data with Compute at 80."
    ],
    note: "Phase 8 complete."
  },
  {
    n: 127,
    date: "8 Dec 2026",
    title: "Generic SectorState data structure",
    changed: [
      "Phase 9 begins: the universal infrastructure simulation. Each country will get 12 fictional sectors (Power, Water, Communications, Finance, Shipping, Logistics, Food, Healthcare, Industry, Transportation, Defense, Government) in place of its single infrastructure health number.",
      "New SectorState class (scripts/simulation/sector_state.gd): one generic data structure for every sector, identified by sector_id (e.g. power). Pure simulation data, with no interface code.",
      "It can be saved to a Dictionary or JSON and loaded back, copied and compared. Every value later steps add is listed once in its FIELDS list and is then saved, copied and compared automatically.",
      "Structure only, by our rule for structure steps: Health, Resilience, Recovery, Adaptation, Stress, Status and Active effects come in the steps that name them. Nothing in the game uses SectorState yet, and countries still have their single infrastructure health number for now."
    ],
    files: [
      [
        "scripts/simulation/sector_state.gd",
        "new"
      ]
    ],
    tests: [
      "New test, 11 checks, all pass, with no engine errors. SectorState is plain data (not a node), and one class serves any sector via sector_id. It has no values yet. It round-trips through JSON, copies independently, tells different sectors apart and ignores unknown keys. No game script uses it yet, and countries keep their infrastructure health."
    ],
    verify: [
      "Open scripts/simulation/sector_state.gd: a generic SectorState with sector_id and the save, copy and compare helpers. Nothing visible changes in the game yet."
    ],
    note: "The screen looks the same as Checkpoint 8."
  },
  {
    n: 128,
    date: "8 Dec 2026",
    title: "Every country gets a Power sector",
    changed: [
      "Every one of the 59 countries now has one SectorState named Power, its own independent object, never shared between countries.",
      "The sector list is data, not code: data/world/sectors.json lists each sector's id and display name, and currently holds only Power. Every country gets one sector per entry, in that order, so the other eleven can be added there later without code changes. Repeated or missing ids are skipped with an error.",
      "CountryState holds its sectors (add_sector, get_sector, get_sector_ids). A country's sectors are saved, copied and compared with it. WorldState builds them on every reset and gives their names (get_sector_list, get_sector_name).",
      "Nothing else changes: the 14 country attributes and the world checksum are the same, countries keep their single infrastructure health number for now, and nothing is shown in the interface yet."
    ],
    files: [
      [
        "data/world/sectors.json",
        "new"
      ],
      [
        "scripts/simulation/country_state.gd",
        "edited (sectors)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (builds a Power sector per country)"
      ]
    ],
    tests: [
      "New test, 13 checks, all pass. The sector list holds only Power. All 59 countries have exactly one sector, Power, a SectorState, and 59 separate objects (none shared). An unknown sector returns nothing.",
      "A country's to_dict includes its sectors, and it round-trips and copies with its own Power object. A world reset gives fresh sectors. The world checksum is unchanged (2236409288), and infrastructure health is kept. The loader reads any list and skips repeats and missing ids.",
      "The Step 127 test was updated: SectorState is now used by the country states. The permanent country isolation test passes, as do the other two permanent tests.",
      "Noticed along the way, not changed: a country's attributes don't survive a JSON text round trip exactly (one value changes in its last digit). Copies and saves within the game are exact. This only matters if save files are later written as JSON text."
    ],
    verify: [
      "Nothing visible changes yet. Open data/world/sectors.json to see the sector list with Power; every country gets one Power sector from it when the game starts."
    ],
    note: "The screen looks the same as Checkpoint 8."
  },
  {
    n: 129,
    date: "8 Dec 2026",
    title: "Power starts with Health 100",
    changed: [
      "SectorState has its first value, Health (current operational condition). It's kept within 0–100, an invalid number becomes 0, and it's saved, copied and compared with the sector.",
      "Power's starting Health is 100, set per sector in data/world/sectors.json (\"start_health\": 100), so it's editable without code; a sector without one starts at 100. Every country's Power starts at Health 100 and returns to it when the world resets.",
      "Nothing uses Health yet, and nothing is shown in the interface. Countries keep their single infrastructure health number for now."
    ],
    files: [
      [
        "scripts/simulation/sector_state.gd",
        "edited (health)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (start_health)"
      ],
      [
        "data/world/sectors.json",
        "edited (Power start_health 100)"
      ]
    ],
    tests: [
      "New test, 11 checks, all pass. Every country's Power starts at Health 100, read from the data file. Changing one country's Power leaves the others at 100, and a reset restores it.",
      "Health stays within 0–100 (150 → 100, −20 → 0, invalid → 0). It's saved, round-trips through JSON and copies, and different Health means not equal. start_health is read from the file (85 in a test file) and defaults to 100. The world checksum is unchanged.",
      "The two earlier Phase 9 tests were updated for the new value, and all Phase 9 tests and the three permanent tests pass."
    ],
    verify: [
      "Nothing visible changes yet. In data/world/sectors.json, Power now has \"start_health\": 100."
    ],
    note: "The screen looks the same as Checkpoint 8."
  },
  {
    n: 130,
    date: "8 Dec 2026",
    title: "Power health bar on the Systems screen",
    changed: [
      "The Systems screen's first content: a Power health bar at its top-left, showing the sector's name, whose Health it is, a bar from 0 to 100 and the value rounded down. Hover the bar for the exact value.",
      "It shows the country selected on the world map; with no country selected it shows the World average, every country's Power Health weighted by population like the global stats. It updates every frame, so changes show at once, even while paused.",
      "Generic: the bar script (scripts/ui/sector_health_bar.gd) takes any sector id, so other sectors can reuse it. WorldState gained get_sector_average().",
      "Placeholder rule: the \"Systems\" placeholder label is removed, as its screen now has real content.",
      "Fix found while testing: Godot's progress bars round to whole numbers by default, so the bar's step is set to 0.01 to show the exact Health."
    ],
    files: [
      [
        "scripts/ui/sector_health_bar.gd",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (get_sector_average)"
      ],
      [
        "scenes/main.tscn",
        "edited (PowerHealth on the Systems screen; placeholder removed)"
      ]
    ],
    tests: [
      "New test, 13 checks, all pass. The placeholder is gone, and the bar is hidden on World and visible on Systems at its top-left, 24 px in. With no country selected it reads Power, World average, 100 and a full bar.",
      "Zeroing Power in 10 countries made the world average exactly the population-weighted 83.21 on screen. Selecting South Asia on the map showed its name and Power Health (42.7 → \"42\", tooltip \"Power Health: 42.7 / 100\"), followed a change to 5 at once, and deselecting went back to the world average. It fits inside the screen at 1280×720 and 2400×900.",
      "Phase 9 tests and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click Systems: \"Power\", \"World average\", a full bar at 100.",
      "Go back to World, click a country (or pick your starting country), then Systems again: the bar now shows that country's Power Health (100 for now, since nothing lowers it yet)."
    ],
    note: "Second screenshot: shots/step130_world.png (no country selected: World average 100)."
  },
  {
    n: 131,
    date: "8 Dec 2026",
    title: "Debug: Power health −10",
    changed: [
      "The DEBUG Resources menu has a new \"Selected country\" section with a \"Power health −10\" button. Each click lowers the selected country's Power Health by 10, and the Systems bar shows it at once.",
      "Like the existing Infrastructure −10 debug button, it acts on the country selected on the map. It is greyed out when no country is selected, or when Power is already 0. Health never goes below 0. A world reset puts Power back to 100.",
      "Simulation stays separate: the button only asks WorldState.change_sector_health(), the new single way to change a sector's Health. It keeps Health within 0–100 and announces each change with a sector_changed signal.",
      "Generic: the button's sector and amount are editable settings in the Inspector, and any debug button placed under the DEBUG Resources panel in the scene is listed in that section."
    ],
    files: [
      [
        "scripts/ui/debug_sector_button.gd",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (change_sector_health, sector_changed)"
      ],
      [
        "scripts/ui/debug_resource_panel.gd",
        "edited (lists extra debug items)"
      ],
      [
        "scenes/main.tscn",
        "edited (DebugPowerButton in the DEBUG Resources panel)"
      ]
    ],
    tests: [
      "New test, 18 checks, all pass. The button sits below the five resource fields, which still work, and is shown only when the menu is open. It is disabled with no country selected.",
      "With South Asia selected, one click took its Power from 100 to 90 and left other countries at 100. The Systems bar read 90 at once and the world average fell. Repeated clicks stopped at 0 and disabled the button. Unknown countries and sectors are refused, a reset restores 100, and the panel fits on screen.",
      "Phase 9 tests, the existing DEBUG Resources test and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload, then press Play (F5) and pick a starting country (or click one on the map).",
      "Click Systems, then \"DEBUG Resources\" at the right of the resource bar. Click \"Power health −10\": the Power bar drops 100 → 90 → 80…, stops at 0, and the button greys out.",
      "Deselect the country (or select none): the button greys out and the bar shows the World average, now a little lower."
    ],
    note: ""
  },
  {
    n: 132,
    date: "8 Dec 2026",
    title: "Power recovers each tick",
    changed: [
      "Power now recovers on its own. Every simulated hour (each sim tick), each country's Power below 100 regains 0.5 Health, stopping exactly at 100. A −10 hit is back to full in 20 hours: 20 seconds at 1×, 5 seconds at 4×.",
      "Simulation-only, following the timing rules: recovery runs in WorldState on SimClock's tick. Paused = no recovery, and N hours give the same result at 1×, 2× or 4×. Each country recovers on its own, and countries already at 100 are left alone.",
      "Editable: the rate is \"recovery_per_tick\" for each sector in data/world/sectors.json (Power: 0.5). 0 or a missing value means no recovery.",
      "Each recovery step goes through change_sector_health, the same path as the debug button, so the Systems bar and debug button react to it."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (recovery_per_tick: 0.5)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (recover_sectors on each sim tick; reads recovery_per_tick)"
      ]
    ],
    tests: [
      "New test, 16 checks, all pass. Paused = no recovery. Ticks took Power 90 → 90.5 → 92 → 99.5 → exactly 100 in 20 ticks, and never past it; 99.8 stops at 100.",
      "Two countries recovered on their own (0 → 5, 70 → 75), and only recovering sectors announce a change. 8 hours gave the same 64.0 at 1× and 4×. The rate is read from the file (missing or negative = 0), a rate of 0 stops recovery, and the Systems bar climbed 70 → 76 over 12 ticks.",
      "Phase 9 tests, the determinism test and the three permanent tests pass. The Step 128 test's expected sector list now includes the new value."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5), pick a starting country and stay paused. Click Systems, open DEBUG Resources and click \"Power health −10\" three times: the bar reads 70 and stays there while paused.",
      "Unpause (1×): the bar climbs about 1 point every 2 seconds, back to 100 after 60 simulated hours. At 4× it climbs four times as fast.",
      "Change \"recovery_per_tick\" in data/world/sectors.json (e.g. 5) and play again to see faster recovery."
    ],
    note: ""
  },
  {
    n: 133,
    date: "8 Dec 2026",
    title: "Sector Resilience",
    changed: [
      "Sectors now have Resilience, a value from 0 to 100: the percent by which every incoming negative effect on Health is weakened. Power starts with 20 in every country, so a −10 hit lands as −8. 50 halves hits, and 100 makes the sector immune.",
      "Only negative effects are weakened; recovery and other positive changes land in full. Each country's sector has its own Resilience, which is saved, copied and compared with the sector. A world reset restores the starting value.",
      "Simulation-only: the rule is SectorState.apply_resilience(). WorldState.change_sector_health applies it to every negative change, so any future source of sector damage is weakened automatically. Tools and tests can pass ignore_resilience to apply an exact amount.",
      "Editable: \"start_resilience\" for each sector in data/world/sectors.json (Power: 20; missing = 0; kept within 0–100).",
      "Visible result: the DEBUG \"Power health −10\" button now takes 8 (100 → 92 → 84 …), and its tooltip says the hit is weakened by Resilience."
    ],
    files: [
      [
        "scripts/simulation/sector_state.gd",
        "edited (resilience, apply_resilience)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (negative changes weakened; reads start_resilience)"
      ],
      [
        "data/world/sectors.json",
        "edited (start_resilience: 20)"
      ],
      [
        "scripts/ui/debug_sector_button.gd",
        "edited (tooltip)"
      ]
    ],
    tests: [
      "New test, 18 checks, all pass. Resilience 20 turns −10 into −8 and −25 into −20; resilience 0 / 50 / 100 gives −10 / −5 / 0. Positive changes, recovery and ignore_resilience are unaffected. Each country's own Resilience counts. The value is clamped and survives save, copy and compare, and reset restores 20. It is read from the file, and the debug button shows 92 on the Systems bar.",
      "The earlier Phase 9 tests were updated for the new value: SectorState fields and saved data now include resilience, the debug button expects −8 per click, and the recovery test sets up exact damage with ignore_resilience. All pass, as do the determinism test and the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5), pick a starting country and stay paused.",
      "Click Systems, open DEBUG Resources and click \"Power health −10\": the bar reads 92, then 84, 76 … (8 per click instead of 10). Hover the button to see \"(weakened by its Resilience)\".",
      "Set \"start_resilience\" in data/world/sectors.json to 50 (or 0) and play again: each click now takes 5 (or 10)."
    ],
    note: "No new screenshot: the screen looks as in Step 132; only the size of each hit changed."
  },
  {
    n: 134,
    date: "8 Dec 2026",
    title: "Sector status thresholds",
    changed: [
      "Sectors now have a Status from their Health, with thresholds at 75, 50 and 25: 75 or more is Operational, 50–74.99 Strained, 25–49.99 Critical, and below 25 Collapsed.",
      "Status is worked out from Health whenever it is read, never stored separately, so it can never disagree with Health. It changes automatically as Health falls or recovers, separately in every country.",
      "Editable: \"status_thresholds\" in data/world/sectors.json lists each status's id, display name and minimum Health. The list can be reordered, renamed or extended; it is sorted highest first. If it is missing, the 75 / 50 / 25 defaults apply.",
      "Visible: hovering the Power bar on the Systems screen now also shows the selected country's status, e.g. \"Status: Critical\". The World average has no status line, since status belongs to one country."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (status_thresholds)"
      ],
      [
        "scripts/simulation/sector_state.gd",
        "edited (status, get_status_name, default thresholds)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (load_status_thresholds, get_status_thresholds)"
      ],
      [
        "scripts/ui/sector_health_bar.gd",
        "edited (status in tooltip)"
      ]
    ],
    tests: [
      "New test, 16 checks, all pass. The thresholds come from the file, and status is right at every boundary (75 / 74.99 / 50 / 49.99 / 25 / 24.99 / 0). Every country starts Operational. Repeated −8 hits walk one country through all four statuses while others stay Operational.",
      "Status isn't saved but copies keep it. A bare sector uses the defaults. Custom thresholds are read and sorted, with repeats and blanks skipped (with an error), and a missing list falls back to the defaults. The bar tooltip shows \"Status: Critical\" at 42.7, and the world average shows no status.",
      "Phase 9 tests and the three permanent tests pass. The Step 130 bar test's expected tooltip now includes the status line."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5), pick a starting country and stay paused. Click Systems and hover the Power bar: \"Status: Operational\".",
      "Open DEBUG Resources and click \"Power health −10\" (−8 each): hover again at 68 → Strained, 44 → Critical, 20 → Collapsed.",
      "Unpause: as Power recovers, the status climbs back to Operational once Health reaches 75."
    ],
    note: "No new screenshot: the change shows in the bar's tooltip."
  },
  {
    n: 135,
    date: "8 Dec 2026",
    title: "Generic timed status-effect system",
    changed: [
      "A generic engine for timed buffs and debuffs on sectors. An effect is placed on one sector of one country, runs for a set number of simulation ticks (simulated hours), acts on every tick, and then expires. All effects use the same engine, with no per-effect code.",
      "Definitions are data: data/world/status_effects.json gives each effect an id, name, duration_ticks and health_per_tick. Harmful changes are weakened by the sector's Resilience; helpful ones are not. The file starts with no effects; later steps add them.",
      "Rules: placing an effect the sector already has restarts its timer (never two copies). Several effects can be active at once and act in the order placed. Effects can be removed early. Each tick runs effects first, then recovery. Paused = timers don't run down, and results are the same at 1×, 2× and 4×.",
      "Each sector now has Active effects, the last value in the Phase 9 sector spec. They are saved, copied and compared with the sector; a sector with none saves exactly as before. A world reset clears all effects.",
      "WorldState gained apply_status_effect, remove_status_effect, get_active_effects, effect definitions, and the signals status_effect_applied and status_effect_ended (expired or removed)."
    ],
    files: [
      [
        "scripts/simulation/status_effect.gd",
        "new"
      ],
      [
        "data/world/status_effects.json",
        "new (empty list)"
      ],
      [
        "scripts/simulation/sector_state.gd",
        "edited (active_effects)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (effect engine; ticks effects before recovery)"
      ]
    ],
    tests: [
      "New test, 28 checks, all pass, using test-only effects from a temporary file. A 3-tick −5 effect at Resilience 20 took Power 100 → 96.5 → 93 → 89.5 (with recovery) and then expired, with both signals fired. It doesn't run while paused, and other countries are untouched.",
      "Re-placing restarts the timer, two effects stack in order, early removal works, and unknown effects, countries and sectors are refused. A 0-change effect only counts down. Effects survive save, JSON, copy and compare. 8 hours at 1× equals 8 hours at 4×, and reset clears everything.",
      "Phase 9 tests, the determinism test and the three permanent tests pass."
    ],
    verify: [
      "Nothing changes on screen yet: there are no effects in the game until a later step defines one. In the open editor, click Reload and press Play (F5): the game runs as before, with Power behaving as in Step 134.",
      "Open data/world/status_effects.json to see the format; the first real effect will go in its \"effects\" list."
    ],
    note: "No new screenshot: engine only, nothing visible yet."
  },
  {
    n: 136,
    date: "8 Dec 2026",
    title: "Temporary recovery modifiers",
    changed: [
      "Status effects can now temporarily speed up or slow down a sector's recovery for exactly their duration, then the normal rate returns. Two new definition values in data/world/status_effects.json: recovery_add (Health per tick added; negative slows) and recovery_percent (+100 = twice as fast, −50 = half, −100 = stopped).",
      "They combine like upgrade modifiers: rate = (recovery_per_tick + all adds) × (1 + all percents / 100), never below 0. A negative modifier can slow or stop recovery but never turns it into damage.",
      "Negative recovery modifiers are incoming negative effects, so Resilience weakens them: −50% counts as −40% at Resilience 20. Positive ones count in full.",
      "Tick order is refined so an N-tick effect affects exactly N recoveries: effects change Health, then recovery runs with all modifiers still active, then effects count down and expire. Step 135's numbers are unchanged.",
      "WorldState.get_recovery_rate(country, sector) gives any sector's current rate. Still no effects in the game file; a later step adds the first."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "edited (get_recovery_rate; recovery uses it; tick split into apply / recover / count down)"
      ],
      [
        "data/world/status_effects.json",
        "edited (format notes for the two modifiers)"
      ]
    ],
    tests: [
      "New test, 19 checks, all pass, with test-only effects. +100% gives 1.0 and +1.5 gives 2.0; both together give (0.5+1.5)×2 = 4.0. −50% gives 0.3 and −100% gives 0.1 at Resilience 20, or 0 at Resilience 0. −1 on a 0.5 base clamps at 0, not damage. Only the affected country changes.",
      "In play, +100% for 3 ticks gave 90 → 91 → 92 → 93, then 93.5 and 94 as the normal rate returned; a −100% effect gave +0.1 for 3 ticks, then +0.5. Paused = nothing moves, sectors at 100 stay at 100, and 1× equals 4×.",
      "Phase 9 tests (including Step 135's effects test with the refined tick order), the determinism test and the three permanent tests pass."
    ],
    verify: [
      "Nothing changes on screen yet: no effects exist in the game until a later step adds one. In the open editor, click Reload and press Play (F5): Power recovers at 0.5 per tick as before.",
      "Open data/world/status_effects.json to see the new recovery_add / recovery_percent notes in its \"about\" text."
    ],
    note: "No new screenshot: engine only, nothing visible yet."
  },
  {
    n: 137,
    date: "8 Dec 2026",
    title: "Sector Adaptation",
    changed: [
      "Sectors now build up Adaptation, 0–100, to status effects that hit them repeatedly. It is kept separately for each effect, since it measures getting used to the same effect.",
      "The first time an effect is placed on a sector it is only recorded (0). Every repeat of that same effect raises the sector's Adaptation to it by adaptation_per_repeat (Power: 10), up to 100. Repeats count whether the effect is still active or expired long ago. Different effects, and different countries, have separate values.",
      "Editable: adaptation_per_repeat for each sector in data/world/sectors.json (0 = never adapts).",
      "In this step Adaptation only rises: it doesn't yet weaken effects or fade over time. Saved, copied and compared with the sector; a sector that never had an effect saves exactly as before; a world reset clears it.",
      "This is separate from the country attribute also called Adaptation (shown in the country panel), which is unchanged."
    ],
    files: [
      [
        "scripts/simulation/sector_state.gd",
        "edited (adaptation, get_adaptation, set_adaptation, has_seen_effect)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (apply_status_effect raises Adaptation on repeats; reads adaptation_per_repeat)"
      ],
      [
        "data/world/sectors.json",
        "edited (adaptation_per_repeat: 10)"
      ]
    ],
    tests: [
      "New test, 20 checks, all pass, with test-only effects. First placement records 0; a repeat while active gives 10; after expiry it stays 10 and another repeat gives 20. A different effect starts at 0, other countries are separate, and repeats cap at 100. Refused placements change nothing.",
      "Values are clamped, and survive save, JSON, copy and compare. The rate is read from the file (missing or negative = 0), and 0 means never adapting. Reset clears everything, and country attributes are untouched. At Adaptation 100 an effect still hits in full, since Adaptation does nothing else yet.",
      "Phase 9 tests (Step 128's sector list now includes the new value), the determinism test and the three permanent tests pass."
    ],
    verify: [
      "Nothing changes on screen yet: no effects exist in the game until a later step adds one. In the open editor, click Reload and press Play (F5): the game runs as before.",
      "Open data/world/sectors.json: Power now has \"adaptation_per_repeat\": 10."
    ],
    note: "No new screenshot: engine only, nothing visible yet."
  },
  {
    n: 138,
    date: "8 Dec 2026",
    title: "Adaptation fades when left alone",
    changed: [
      "Adaptation now slowly fades when a sector is left alone, meaning no status effects are active on it. Every simulated hour each of its Adaptation values falls by adaptation_decay_per_tick (Power: 0.5), down to 0, so one repeat's worth (10) fades in 20 quiet hours.",
      "While any effect is active on the sector nothing fades. On the tick the last effect expires it doesn't fade yet; it starts the following tick. Each country's sectors fade on their own. Paused = no fading, and the result is the same at any speed.",
      "At 0 the sector still remembers it met the effect, so placing it again still counts as a repeat (0 → 10).",
      "Each tick now runs: effects change Health → recovery → Adaptation fades on sectors left alone → effects count down and expire.",
      "Editable: adaptation_decay_per_tick for each sector in data/world/sectors.json (0 = never fades)."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "edited (decay_adaptation each tick; reads adaptation_decay_per_tick)"
      ],
      [
        "data/world/sectors.json",
        "edited (adaptation_decay_per_tick: 0.5)"
      ],
      [
        "scripts/simulation/sector_state.gd",
        "edited (comment)"
      ]
    ],
    tests: [
      "New test, 17 checks, all pass, with test-only effects. Nothing fades while paused or while any effect is active, nor on the expiry tick. Left alone, values fade 0.5 per tick (20 → 19.5, 10 → 9.5); 20 quiet ticks take off 10, and fading stops at exactly 0 (0.3 → 0).",
      "The record stays, so a re-placement still counts as a repeat, and a newly active effect stops the fading. Countries are separate, a rate of 0 means never fading, values are read from the file (missing or negative = 0), and 1× equals 4×.",
      "Phase 9 tests, the determinism test and the three permanent tests pass. Step 137's test now switches fading off, as it checks only the rise, and Step 128's sector list includes the new value."
    ],
    verify: [
      "Nothing changes on screen yet: no effects exist in the game until a later step adds one. In the open editor, click Reload and press Play (F5): the game runs as before.",
      "Open data/world/sectors.json: Power now has \"adaptation_decay_per_tick\": 0.5."
    ],
    note: "No new screenshot: engine only, nothing visible yet."
  },
  {
    n: 139,
    date: "8 Dec 2026",
    title: "Water sector",
    changed: [
      "Every country now has a second, fully independent sector, Water. It was added purely as a new entry in data/world/sectors.json, with no new code. Water has its own Health, Resilience, Status, status effects, recovery modifiers and Adaptation, all working exactly as for Power.",
      "Water starts with the same values as Power: Health 100, Resilience 20, recovery 0.5 per tick, Adaptation +10 per repeat and −0.5 per quiet tick. Each can be changed separately in the data file.",
      "Systems screen: a Water bar below the Power bar, using the same bar script, showing the selected country or the World average, with the status in its tooltip.",
      "Debug menu (as you asked): DEBUG Resources → Selected country now also has \"Water health −10\", using the same button script as Power's."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Water entry)"
      ],
      [
        "scenes/main.tscn",
        "edited (WaterHealth bar, DebugWaterButton)"
      ]
    ],
    tests: [
      "New test, 25 checks, all pass. Every country has Power and Water as separate objects, with Water's values from the file. A hit on one leaves the other alone, and each has its own status. Water recovers, takes status effects, recovery modifiers and Adaptation (which fades) independently, and works in world averages, saves and reset.",
      "On screen: the Water bar sits below Power in the same style, and the Water debug item sits below Power's. Two clicks took South Asia's Water 100 → 84, with the bar showing 84 and \"Status: Operational\", while Power stayed 100. The Power item still changes only Power, and everything fits on screen.",
      "Phase 9 tests and the three permanent tests pass. Step 128's test, which checked that Power was the only sector, now checks that Power is present and first."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5), pick a starting country and stay paused. Click Systems: Power and Water bars, both 100.",
      "Open DEBUG Resources and click \"Water health −10\": only the Water bar drops (92, 84 …); \"Power health −10\" still drops only Power. Unpause and both recover on their own."
    ],
    note: "Test run: South Asia with Power hit once (92) and Water twice (84)."
  },
  {
    n: 140,
    date: "8 Dec 2026",
    title: "Communications sector",
    changed: [
      "Every country now has a Communications sector: the existing SectorState structure, added purely as a new entry in data/world/sectors.json, with no new code. It has its own Health, Resilience, Status, status effects, recovery modifiers and Adaptation.",
      "Starts with the same values as Power and Water (Health 100, Resilience 20, recovery 0.5 per tick, Adaptation +10 per repeat, −0.5 per quiet tick); each can be changed separately in the data file.",
      "To fit all the sectors you sent (140–149), the Systems bars and the debug items now build themselves from the sector list. Any sector in data/world/sectors.json automatically gets a bar and a \"<Sector> health −10\" debug item. The Systems screen shows the bars in a 3-column grid; the DEBUG Resources menu lists the items under \"Selected country\".",
      "Placeholder rule: the hand-placed Power and Water bars and debug buttons from Steps 130, 131 and 139 are replaced by these lists. They look and work the same, using the same bar and button scripts."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Communications; 141–149 below)"
      ],
      [
        "scripts/ui/sector_health_grid.gd",
        "new (one bar per sector)"
      ],
      [
        "scripts/ui/debug_sector_buttons.gd",
        "new (one debug item per sector)"
      ],
      [
        "scenes/main.tscn",
        "edited (SectorBars and SectorDebugButtons replace the hand-placed Power/Water bars and buttons)"
      ]
    ],
    tests: [
      "One test covers Steps 140–149 (test_all_sectors, 24 checks, all pass): 12 sectors in the order of your Phase 9 list, in all 59 countries, each a separate SectorState starting at Health 100, Resilience 20, Operational.",
      "A −10 hit on any one of the 12 lands as −8 on that one only. Each has its own status; all recover, take effects, recovery modifiers and Adaptation (which fades), are saved with the country, and leave country attributes untouched.",
      "On screen: 12 bars in order in 3 columns × 4 rows, starting top-left; 12 debug items in order. Clicking each item 0–3 times changed only its own sector, and each bar showed its own value. Everything fits at 1280×720, 1920×1080 and 2400×900.",
      "All Phase 9 tests pass, after updating paths to the bars and the older two-sector checks (Water now sits beside Power in the grid). The DEBUG Resources test and the three permanent tests also pass."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5), pick a starting country and stay paused. Click Systems: 12 bars, Power to Government, all 100.",
      "Open DEBUG Resources: an item per sector. \"Communications health −10\" drops only the Communications bar (92, 84 …)."
    ],
    note: ""
  },
  {
    n: 141,
    date: "8 Dec 2026",
    title: "Finance sector",
    changed: [
      "Every country now has a Finance sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Finance health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Finance entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Finance exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Finance bar. DEBUG Resources → \"Finance health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 142,
    date: "8 Dec 2026",
    title: "Shipping sector",
    changed: [
      "Every country now has a Shipping sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Shipping health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Shipping entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Shipping exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Shipping bar. DEBUG Resources → \"Shipping health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 143,
    date: "8 Dec 2026",
    title: "Logistics sector",
    changed: [
      "Every country now has a Logistics sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Logistics health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Logistics entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Logistics exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Logistics bar. DEBUG Resources → \"Logistics health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 144,
    date: "8 Dec 2026",
    title: "Food sector",
    changed: [
      "Every country now has a Food sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Food health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Food entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Food exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Food bar. DEBUG Resources → \"Food health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 145,
    date: "8 Dec 2026",
    title: "Healthcare sector",
    changed: [
      "Every country now has a Healthcare sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Healthcare health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Healthcare entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Healthcare exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Healthcare bar. DEBUG Resources → \"Healthcare health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 146,
    date: "8 Dec 2026",
    title: "Industry sector",
    changed: [
      "Every country now has a Industry sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Industry health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Industry entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Industry exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Industry bar. DEBUG Resources → \"Industry health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 147,
    date: "8 Dec 2026",
    title: "Transportation sector",
    changed: [
      "Every country now has a Transportation sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Transportation health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Transportation entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Transportation exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Transportation bar. DEBUG Resources → \"Transportation health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 148,
    date: "8 Dec 2026",
    title: "Defense sector",
    changed: [
      "Every country now has a Defense sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Defense health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Defense entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Defense exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Defense bar. DEBUG Resources → \"Defense health −10\" drops only that bar."
    ],
    note: ""
  },
  {
    n: 149,
    date: "8 Dec 2026",
    title: "Government sector",
    changed: [
      "Every country now has a Government sector: a new entry in data/world/sectors.json using the existing SectorState structure, with the same starting values as Power. It gets its Systems bar and its \"Government health −10\" debug item automatically (see Step 140)."
    ],
    files: [
      [
        "data/world/sectors.json",
        "edited (Government entry)"
      ]
    ],
    tests: [
      "Covered by the Step 140–149 test: Government exists in every country, is independent of the other 11, has all the sector mechanics, and its bar and debug item work."
    ],
    verify: [
      "Play, click Systems: a Government bar. DEBUG Resources → \"Government health −10\" drops only that bar."
    ],
    note: "Test run: all 12 sectors for South Asia, each debug item clicked 0–3 times (−8 per click after Resilience), with the DEBUG Resources menu open."
  },
  {
    n: 150,
    date: "8 Dec 2026",
    title: "General infrastructure health",
    changed: [
      "Each country now has a general infrastructure health calculated from its sectors: the weighted average of all twelve sectors' Health, Σ(weight × Health) / Σ weight. It is worked out fresh each time it is read, so it always follows hits, recovery and effects at once.",
      "Weights are data: infrastructure_weight for each sector in data/world/sectors.json. All twelve start at 1, so every sector counts equally until you tune them (2 = counts twice as much; 0 = left out; all 0 = plain average).",
      "Available to other systems as WorldState.get_infrastructure_health(country).",
      "Not changed yet: the old generated country attribute \"Infrastructure health\" (the placeholder that sectors are meant to replace) still exists and is still what the country panel, map overlays, influence-spread resistance and the \"DEBUG Infrastructure health −10\" button use. Switching those over is a separate decision."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "edited (get_infrastructure_health; reads infrastructure_weight)"
      ],
      [
        "data/world/sectors.json",
        "edited (infrastructure_weight: 1 for every sector)"
      ]
    ],
    tests: [
      "New test, 14 checks, all pass. All 12 at 100 give 100 everywhere; twelve different values with equal weights give their plain average (50). Power ×3 and Defense ×0 give the correct weighted 61.54, and all weights 0 fall back to the plain average.",
      "A −8 hit on one sector moves it by 8/12, and recovery moves it back. It stays within 0–100 (0 when everything has collapsed), other countries are unaffected, and an unknown country gives −1. Weights are read from the file (missing = 1, negative = 0), and the old country attribute and world checksum are untouched.",
      "Phase 9 tests (sector-list checks now include the weight), the determinism test and the three permanent tests pass."
    ],
    verify: [
      "Nothing new on screen yet: the value isn't displayed anywhere. In the open editor, click Reload and press Play (F5): the game runs as before.",
      "Open data/world/sectors.json: every sector now has \"infrastructure_weight\": 1."
    ],
    note: "No new screenshot: calculation only."
  },
  {
    n: "150b",
    date: "8 Dec 2026",
    title: "Sectors replace the old infrastructure number",
    changed: [
      "Follow-up to Step 150, as you chose (\"Yes, replace it\"). The country attribute \"Infrastructure health\" is now the official sector-based value: always the weighted average of the country's 12 sectors, kept up to date by WorldState whenever a sector changes through a hit, recovery or effect. Every change is announced like any attribute change.",
      "Placeholder rule: the old randomly generated value (35–90) is removed. It has no generation range, is no longer drawn by the country generator and is no longer part of the starting-value fairness balancing. The \"DEBUG Infrastructure health −10\" button and its script are removed too; the per-sector debug items replace it.",
      "What stays: the attribute itself, so the country panel still lists \"Infrastructure health\" (now 100 at the start, falling as sectors are hit), and saves still include it. Its tooltip now says it comes from the 12 sectors. It can no longer be changed directly: change_attribute refuses it; change a sector instead.",
      "Side effect: without the old value in the fairness balancing, the other generated starting attributes shift slightly (every country still has the same balanced resistance total), so the world checksum changes from 2236409288 to 3312344330."
    ],
    files: [
      [
        "scripts/simulation/country_state.gd",
        "edited (DERIVED_ATTRIBUTES)"
      ],
      [
        "scripts/simulation/country_generator.gd",
        "edited (skips derived attributes)"
      ],
      [
        "scripts/simulation/country_generation_config.gd",
        "edited (default fairness list)"
      ],
      [
        "config/country_generation_config.tres",
        "edited (range and fairness entry removed)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (keeps the attribute equal to the sector average; refuses direct changes)"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "edited (tooltip)"
      ],
      [
        "scenes/main.tscn",
        "edited (old debug button removed)"
      ],
      [
        "scripts/ui/debug_attribute_button.gd",
        "deleted"
      ],
      [
        "tests/country_isolation_test.gd",
        "edited (derived attribute; uses the Power debug item)"
      ]
    ],
    tests: [
      "New test, 19 checks, all pass. The attribute is derived and no longer generated, and fairness still holds for every country. It starts at the sector average (100) and follows a hit, recovery and an effect at once, with country_changed fired. Direct changes are refused while other attributes still change. It is saved, the seed is deterministic, the old button and script are gone, and the country panel shows 92.5 for a country with Food −30 and Defense −60, with the new tooltip.",
      "Permanent isolation test updated: change_attribute skips the derived attribute and checks it is refused, and the Power debug item on each country changed only that country's infrastructure health.",
      "Because this reaches back into Phase 4 generation, the full regression was run, not just Phase 9. It needed: test_generation and Checkpoint 4 skipping the derived attribute (Checkpoint 4 now uses the Power debug item); the header test expecting global stability 60.7 instead of 56.8 (other starting values shifted slightly); the new world checksum in 12 tests; and Checkpoint 3 accepting WorldState as a tick listener. That last check had been failing unnoticed since Step 132 (sector recovery), outside the Phase 9 set. After these updates every test passes, including the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5) and pick a starting country: the country panel's \"Infrastructure health\" now reads 100.0. The old \"DEBUG Infrastructure health −10\" button is gone from the bottom of the panel.",
      "Open DEBUG Resources and click a few sector items: the country panel's Infrastructure health drops with them (each −8 hit lowers it by 0.67), and climbs back as the sectors recover."
    ],
    note: "No new screenshot: the country panel looks the same, with a different value."
  },
  {
    n: 151,
    date: "8 Dec 2026",
    title: "Systems screen: all twelve sector bars",
    changed: [
      "Already in place from Steps 130 and 140 (logged here as its own step, as you asked): the Systems screen shows a health bar for each of the twelve sectors, Power to Government, in a 3-column grid.",
      "Each bar shows the sector's name, the country selected on the world map, a 0–100 bar and the Health rounded down. Hover for the exact value and the sector's status (Operational, Strained, Critical or Collapsed). With no country selected, the bars show the population-weighted World average.",
      "Bars update every frame, so hits, recovery and effects show at once, even while paused. They are built from data/world/sectors.json, so every sector added there gets its bar automatically.",
      "No code changes in this step."
    ],
    files: [
      [
        "(none: built in Steps 130, 134 and 140)",
        "scripts/ui/sector_health_grid.gd, scripts/ui/sector_health_bar.gd"
      ]
    ],
    tests: [
      "Rechecked on the current build (after the infrastructure replacement): the all-sectors test (24 checks) and the Power bar test (13 checks) pass. Together they cover 12 bars in order in 3 columns × 4 rows, the selected country's values on each bar, the World average with nothing selected, status in the tooltip, updates at once, and fitting at 1280×720, 1920×1080 and 2400×900."
    ],
    verify: [
      "Press Play (F5), pick a starting country, click Systems: twelve bars for that country, all 100.",
      "Click another country on the World map and return to Systems: the bars now name that country. Use DEBUG Resources to knock sectors down and watch their bars drop."
    ],
    note: "Screenshot: see Step 149 (all twelve bars for South Asia)."
  },
  {
    n: 152,
    date: "8 Dec 2026",
    title: "Sector map overlays",
    changed: [
      "The World map's overlay row has a new \"Sector health\" drop-down after the Stability / Security / AI influence / Alert level buttons. Choosing a sector (Power … Government) colours every country by that sector's Health, showing its global condition at a glance.",
      "Colour scale follows the status thresholds: dark red when collapsed (0), red when critical (25), amber when strained (50), green when operational (75–100), blending in between. Hover a sector in the list for the explanation.",
      "Live: hits, recovery and effects recolour countries at once. Choosing an attribute button switches back, and the drop-down returns to \"Sector health\".",
      "Generic and data-driven: the existing overlay system was extended rather than duplicated. An overlay can now follow a sector instead of an attribute; the map builds one sector overlay per sector in data/world/sectors.json; and the shared colour scale and hover text are editable in config/map_coloring_config.tres (sector_gradient, sector_description; sector_overlays turns the list off)."
    ],
    files: [
      [
        "scripts/ui/map_overlay.gd",
        "edited (sector)"
      ],
      [
        "scripts/ui/map_coloring_config.gd",
        "edited (sector overlay settings)"
      ],
      [
        "config/map_coloring_config.tres",
        "edited (sector colour scale and text)"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "edited (sector overlays; recolours on sector changes)"
      ],
      [
        "scripts/ui/map_overlay_selector.gd",
        "edited (Sector health drop-down)"
      ]
    ],
    tests: [
      "New test, 19 checks, all pass. The map has 16 overlays (4 attribute + 12 sector, in order). The 4 buttons are unchanged, and the drop-down lists all 12 sectors. Choosing Power colours every country by its own Power Health: four countries set to 10 / 30 / 55 / 80 got the matching colours while the rest stayed at the 100 colour. The scale runs dark red → red → amber → green.",
      "Water shows Japan's Water value, not the USA's Power hit. The map recolours as Water recovers (30 → 35) and on a debug hit to France (92). Clicking Security returns to the old overlay with the drop-down reset. Hover text is present, and the row fits at 1280×720 and 1920×1080.",
      "The old overlay test was updated (it counted the new drop-down as a button, and its out-of-range index 9 is now a real overlay). Map colouring, Checkpoint 4, pulse, selection and all Phase 9 tests pass, as do the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload and press Play (F5). On the World screen, the bottom-left row now ends with a \"Sector health\" drop-down: choose Power and the whole map turns green (everything at 100).",
      "Select a country, open DEBUG Resources and click \"Power health −10\" several times: that country shifts green → amber → red as its Power falls. Unpause and watch it turn green again as Power recovers. Click Stability to return to the normal view."
    ],
    note: ""
  },
  {
    n: "C9",
    date: "8 Dec 2026",
    title: "Twelve independent sectors in every country: effects, recovery, status",
    changed: [
      "Checkpoint for Phase 9, no new features: the full regression was run and a checkpoint test written for your overview. Twelve independently functioning sectors in every country, each able to receive effects, recover and change status.",
      "Phase 9 at a glance: 12 sectors (Power … Government) per country. Each has Health, Resilience (weakens harm), recovery per tick, Status (75 / 50 / 25 thresholds), timed status effects with temporary recovery modifiers, and Adaptation to repeated effects that fades when the sector is left alone. All of it comes from data files, with no per-sector code.",
      "Shown on the Systems screen (12 bars), the World map (Sector health overlays) and the country panel (Infrastructure health, now the sector average); debug items hit any sector of the selected country.",
      "Nothing needed fixing: every test passed on the first full run."
    ],
    files: [
      [
        "(no game files changed)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "Checkpoint 9 test, 15 checks, all pass. 12 × 59 = 708 separate sector states. All 708 were hit one at a time, and each hit changed only its own sector. A test effect on 59 (country, sector) pairs covering all 12 sectors took each Operational → Strained → Critical in 3 ticks (−20 a tick after Resilience, recovery cut to 0.1) while every other sector in the world stayed at 100.",
      "The effects expired on time, and the sectors recovered back to Operational. Infrastructure health matched each country's sector average. A sector collapsed to 0 without touching its neighbours and recovered to Critical (30) in 60 hours. Reset restored all 708.",
      "Full regression, every test from Steps 1–152, plus the three permanent tests: all pass."
    ],
    verify: [
      "Press Play (F5) and pick a starting country. Systems shows its 12 bars; DEBUG Resources → hit a few different sectors several times: each bar falls on its own and its hover status changes (Strained below 75, Critical below 50, Collapsed below 25).",
      "Unpause: every damaged sector recovers on its own. On the World screen, Sector health → choose a damaged sector to see it on the map."
    ],
    note: ""
  },
  {
    n: 153,
    date: "8 Dec 2026",
    title: "AbilityDefinition data structure",
    changed: [
      "Phase 10 begins: active abilities, separate from upgrades. Upgrades permanently modify the AI; abilities are actions the player activates.",
      "New AbilityDefinition, one reusable structure describing any ability as data, with the eleven properties from your table: Name, Data cost, Compute cost, Energy cost, Cooldown, Duration, Influence requirement, Effect strength, Exposure cost, Target type and Required upgrade. It also has an id, as every upgrade does, so other systems can refer to it (e.g. entropy_pulse).",
      "Cooldown and duration are whole simulated hours (sim ticks). The influence requirement is a percent, 0–100. Target type comes from a list of known types, for now just \"Selected simulated sector\". Required upgrade is an upgrade id: your example, Neural Expansion, is neural_expansion.",
      "Like UpgradeDefinition: it reads from and saves to JSON, copies and compares, keeps values within limits (no negative costs or hours, influence 0–100) and reports problems through validate(). Data only: no ability exists in the game yet, and nothing uses it yet."
    ],
    files: [
      [
        "scripts/simulation/ability_definition.gd",
        "new"
      ]
    ],
    tests: [
      "New test, 18 checks, all pass. Every property and display name matches your table. Your example, Entropy Pulse (10 / 15 / 5, 24 h cooldown, 6 h duration, 25%, strength 10, exposure 3, selected sector, Neural Expansion), builds with every value, is valid, and neural_expansion is a real upgrade id.",
      "It survives JSON and copying, defaults are sensible, values are kept within limits, and problems are reported (bad id, missing name, unknown target type, invalid upgrade id, exposure over 100%).",
      "The UpgradeDefinition test and the three permanent tests also pass."
    ],
    verify: [
      "Nothing changes in the game yet: this is the data structure the ability manager will use. In the open editor, click Reload, then open scripts/simulation/ability_definition.gd to see the properties listed at the top."
    ],
    note: "No new screenshot: data structure only."
  },
  {
    n: 154,
    date: "8 Dec 2026",
    title: "Ability manager: costs, cooldowns, prerequisites",
    changed: [
      "New universal ability manager, the global \"Abilities\" (registered after Upgrades and Modifiers). It loads every ability's definition from data/abilities/abilities.json (new, empty until abilities are added) and decides whether the player may use one right now. One manager for all abilities, with no per-ability code.",
      "It checks, in order: prerequisites (the required upgrade is owned, not just being researched; and the player's AI influence in the target country reaches the requirement, once a target is given), cooldown (none left) and resource costs (enough Data, Compute and Energy). Each problem comes back with a readable reason, e.g. \"Requires Neural Expansion\", \"Cooling down: 24 simulated hours left\", \"Not enough Data: needs 10, has 9\".",
      "Cooldowns are kept per ability in simulated hours and count down one hour each sim tick: paused = they freeze, and they behave the same at any speed. A new game clears them.",
      "Checking only: nothing is spent, no cooldown starts and no effect happens yet. Those are for the activation steps. Load problems are reported too (missing or repeated ids, a required upgrade that doesn't exist)."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "new"
      ],
      [
        "data/abilities/abilities.json",
        "new (empty list)"
      ],
      [
        "project.godot",
        "edited (Abilities global)"
      ]
    ],
    tests: [
      "New test, 28 checks, all pass, using your Entropy Pulse example as test data. A starting player is blocked only by the missing Neural Expansion, and owning it clears that. 10% influence in a target is too little, while exactly 25% is enough. Data 9 is short of 10, Compute and Energy shortfalls are both reported, and exactly the cost is enough. Checking never spends.",
      "A 24-hour cooldown freezes while paused, reads 1 hour left after 23 hours and is ready after 24, announcing each change; each ability has its own. All four problems are listed together in order, 1× equals 4×, and a new game clears cooldowns.",
      "Updated: Checkpoint 3 (the list of globals and tick listeners now includes Abilities) and the Step 153 test (the abilities file now exists, empty). The definition, modifier, upgrade and determinism tests and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload and press Play (F5): the Output panel shows \"Abilities: loaded 0 ability definition(s) from res://data/abilities/abilities.json\". Nothing else changes yet: there are no abilities to use until a later step adds one."
    ],
    note: "No new screenshot: simulation only."
  },
  {
    n: 155,
    date: "8 Dec 2026",
    title: "Test ability: Entropy Pulse",
    changed: [
      "The first ability, Entropy Pulse, a test ability in data/abilities/abilities.json with the Phase 10 example values (10 Data / 15 Compute / 5 Energy, 24 h cooldown, 6 h duration, 25% influence, strength 10, Exposure 3, selected sector, requires Neural Expansion).",
      "Using it hits one sector of one country for 10 Health. It goes through the normal sector damage path, so the sector's Resilience weakens it like any incoming negative effect: today's sectors have Resilience 20, so it lands as −8, while a sector with Resilience 0 loses the full 10. Only that sector changes. Infrastructure health and the Sector health map follow, and each use is announced with what actually landed.",
      "Normal use checks the Step 154 requirements first (Neural Expansion owned, 25% influence in the target, no cooldown, enough resources) and refuses otherwise. This step doesn't yet spend the costs, start the cooldown, add Exposure or use the duration.",
      "\"Selected sector\": click a sector bar on the Systems screen to select it (purple outline); click it again to clear. Together with the country selected on the map, that is the ability's target.",
      "To try it: DEBUG Resources → \"Use Entropy Pulse on selected sector\". As a debug tool it skips the requirements, which a new game can't meet yet. It is disabled, saying why, until a country and a sector are selected."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "edited (Entropy Pulse)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (use, ability_used)"
      ],
      [
        "scripts/ui/sector_health_grid.gd",
        "edited (click to select a sector)"
      ],
      [
        "scripts/ui/sector_health_bar.gd",
        "edited (selection outline)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited (debug item)"
      ]
    ],
    tests: [
      "New test, 25 checks, all pass. Entropy Pulse loads from the game data with the table's values. Normal use is refused without Neural Expansion or below 25% influence, and works once they're met: South Asia's Food 100 → 92, and only that sector in the whole world changed. Infrastructure health follows. A Resilience-0 sector loses the full 10, Health never goes below 0, and unknown abilities, countries and sectors are refused. Costs, cooldown and Exposure are untouched in this step.",
      "Through the screen: the debug item is disabled with a reason until both are selected. Clicking the Food bar selected it (outlined) and the item took Food to 92 on screen; clicking Water moved the selection and the next pulse hit Water; clicking it again cleared the selection.",
      "Steps 153–154 tests updated (the game now has one ability). The sector bars, debug-menu and three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5) and pick a starting country. Click Systems, then click the Food bar: a purple outline marks it.",
      "Open DEBUG Resources and click \"Use Entropy Pulse on selected sector\" (at the bottom): Food drops to 92, then 84 … Click a different bar to retarget; click the selected bar again to clear."
    ],
    note: ""
  },
  {
    n: "155b",
    date: "8 Dec 2026",
    title: "Base vs adjusted damage; debug controls are exact",
    changed: [
      "Your decision: Resilience stays in Entropy Pulse's calculation. Its 10 is base damage before modifiers, so it lands as 8 on a sector with Resilience 20.",
      "The ability tooltip now shows both numbers on separate lines, e.g. \"Base damage: 10\" and \"After Resilience 20%: 8\", for the selected sector. The ability manager provides them (get_base_damage, get_adjusted_damage) using the same calculation as the real hit.",
      "Permanent rule (yours): gameplay abilities respect every applicable modifier unless explicitly designed otherwise, while developer debug controls bypass gameplay modifiers. So the per-sector debug items (\"Power health −10\" …) now change Health by exactly 10, bypassing Resilience, to set precise test states. The Entropy Pulse debug item still skips the ability's requirements, but its effect is the real gameplay effect, Resilience included.",
      "No other systems changed; the ability manager and modifier calculations are as before."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "edited (get_base_damage, get_adjusted_damage)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "edited (base and adjusted damage in the tooltip)"
      ],
      [
        "scripts/ui/debug_sector_button.gd",
        "edited (exact, bypasses Resilience)"
      ],
      [
        "scripts/ui/debug_sector_buttons.gd",
        "edited (comment)"
      ]
    ],
    tests: [
      "Full regression run. Tests that expected the debug items' old −8 now expect exactly −10: Power debug, Water, all sectors, Resilience, Checkpoint 4 and the sector overlay. The Entropy Pulse test gained checks for the two tooltip lines (10 and 8) and the manager's numbers.",
      "Two clicks were lost to a real mouse movement during the run (Mexico in the selection tests; one Entropy Pulse click). They passed on rerun. Every test passes, including the three permanent tests."
    ],
    verify: [
      "Play (F5), pick a country, Systems → click the Food bar. DEBUG Resources: \"Food health −10\" now takes it to exactly 90. Hover \"Use Entropy Pulse on selected sector\": it shows Base damage 10 and After Resilience 20%: 8; clicking it takes Food from 90 to 82."
    ],
    note: "Committed as a checkpoint before Step 156 (a067655)."
  },
  {
    n: 156,
    date: "8 Dec 2026",
    title: "Activation button on the Systems screen",
    changed: [
      "The Systems screen has an \"Activate Entropy Pulse\" button at the bottom-left, below the sector bars. It uses the ability on the selected sector (click a bar) of the country selected on the map, under the normal gameplay rules: unlike the debug item, nothing is skipped.",
      "The button is enabled only when a target is chosen and nothing stands in the way. Hover it to see the target (\"South Asia's Food\"), the base damage and the damage after the target's Resilience (\"Base damage: 10\" / \"After Resilience 20%: 8\"), and, while it's disabled, every reason: choose a country, choose a sector, Requires Neural Expansion, needs 25% influence, cooling down, not enough Data/Compute/Energy.",
      "It re-checks as things change (resources, upgrades, influence, cooldown, selection), so it lights up the moment it becomes usable. Generic: the same button script can activate any ability by changing its ability id.",
      "As before, this step doesn't yet spend costs, start the cooldown, add Exposure or use the duration. The debug item now shares the button's damage text."
    ],
    files: [
      [
        "scripts/ui/ability_button.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited (ActivateAbilityButton on the Systems screen)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "edited (shares the damage text)"
      ]
    ],
    tests: [
      "New test, 19 checks, all pass. The button shows only on Systems, below the bars, and fits at 1280×720 and 2400×900. With no target it is disabled and says what to choose; with a target the tooltip shows South Asia's Food, base 10, after Resilience 8, and the remaining reasons. Clicking while disabled does nothing.",
      "With Neural Expansion owned and 30% influence it enabled, and a click took Food 100 → 92, changing only that sector. Retargeting Defense (Resilience 50) showed and landed 5. Running short of Compute, a cooldown, influence below 25% and deselecting each disabled it with the right reason. Costs, cooldown and Exposure are untouched.",
      "Phase 10 tests (definition, manager, Entropy Pulse) and the sector bar tests pass, as do the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5) and pick a starting country. Click Systems, then a sector bar: hover \"Activate Entropy Pulse\" to see the damage and why it can't be used yet (Neural Expansion, 25% influence).",
      "To use it: buy Neural Expansion in the AI Lab (raise Data with DEBUG Resources if needed) and let the clock run until your starting country reaches 25% AI influence (the country panel shows it). The button lights up; click it and the selected bar drops by 8."
    ],
    note: ""
  },
  {
    n: 157,
    date: "8 Dec 2026",
    title: "Activation button unavailable without resources",
    changed: [
      "Already in place from Step 156 (logged as its own step, now with a dedicated test): the Activate button is unavailable (greyed out, clicks do nothing) whenever the player lacks any of the ability's resources: Data, Compute or Energy.",
      "Its tooltip names each missing resource with the amount needed and the amount held, e.g. \"Not enough Compute: needs 15, has 14\". It becomes available again the moment the resources are there, whether set by hand or earned through normal play.",
      "No code changes in this step."
    ],
    files: [
      [
        "(none: built in Steps 154 and 156)",
        "scripts/simulation/ability_manager.gd, scripts/ui/ability_button.gd"
      ]
    ],
    tests: [
      "New test, 15 checks, all pass, with every other requirement met so only resources decide. Each resource one below its cost (Data 9, Compute 14, Energy 4) makes the button unavailable with the right reason, and clicking does nothing; exactly the cost (10 / 15 / 5) makes it available again at once. Data 9.99 still counts as short. With all three short, all three are listed.",
      "From Data 8, the normal hourly income reached 10 within 2 hours and the button became available on its own. A resource reason still shows alongside other reasons (e.g. influence).",
      "The Step 156 button test and the three permanent tests also pass."
    ],
    verify: [
      "With Entropy Pulse otherwise usable (see Step 156), open DEBUG Resources and set Compute to 14: the button greys out and its tooltip ends with \"Not enough Compute: needs 15, has 14\". Set it to 15: it lights up again."
    ],
    note: ""
  },
  {
    n: 158,
    date: "8 Dec 2026",
    title: "Cooldown timer after use",
    changed: [
      "Using an ability now starts its cooldown: Entropy Pulse's 24 simulated hours. Until it runs out the ability can't be used again on any target, since there is one cooldown per ability. A refused use doesn't restart it.",
      "The Activate button shows the timer on its label, \"Entropy Pulse: ready in 24 h\", counting down one simulated hour per tick (one second per hour at 1×), and stays unavailable meanwhile. At 0 it returns to \"Activate Entropy Pulse\" and lights up. The tooltip also says \"Cooling down: N simulated hours left\".",
      "Follows the timing rules: paused = the timer freezes; 1×, 2× and 4× give the same result. A new game clears it.",
      "Debug: the Entropy Pulse debug item skips cooldowns both ways. It works during a cooldown and doesn't start one, so testing never blocks the real button."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "edited (use starts the cooldown)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (cooldown timer on the label)"
      ]
    ],
    tests: [
      "New test, 19 checks, all pass. A use starts exactly 24 hours. A second use is refused, even on another country, and doesn't restart the timer. Debug use works during the cooldown and never starts one.",
      "On screen: after a click the label reads \"ready in 24 h\" and the button is unavailable, with the reason in the tooltip. It is frozen while paused, then counts 23 h … 12 h … 1 h, returns to \"Activate\" after 24 hours, and the next use restarts it. 8 hours at 1× equals 4× (16 h left). The timer fits on the button, and a new game clears it.",
      "The Steps 155–156 tests now clear the cooldown between repeated test hits. All Phase 10 tests and the three permanent tests pass."
    ],
    verify: [
      "With Entropy Pulse usable (see Step 156), click Activate: the bar drops by 8 and the button greys out, reading \"Entropy Pulse: ready in 24 h\". Unpause: it counts down about one hour per second at 1×, faster at 4×, and freezes when paused. At 0 it reads \"Activate Entropy Pulse\" again."
    ],
    note: ""
  },
  {
    n: 159,
    date: "8 Dec 2026",
    title: "Cooldown timer on the ability button",
    changed: [
      "Already in place from Step 158 (logged as its own step, as with Steps 151 and 157): while an ability cools down, its button shows the timer on its label, e.g. \"Entropy Pulse: ready in 23 h\", in simulated hours.",
      "The timer counts down one hour per sim tick, freezes when paused, keeps pace at 1×, 2× and 4×, and fits on the button. When it reaches 0 the button returns to \"Activate Entropy Pulse\". The label format is editable on the button (cooldown_format).",
      "No code changes in this step."
    ],
    files: [
      [
        "(none: built in Step 158)",
        "scripts/ui/ability_button.gd"
      ]
    ],
    tests: [
      "Rechecked on the current build: the cooldown test (19 checks) and the button test pass. They cover the label reading \"ready in 24 h\" right after use, staying frozen while paused, counting 23 h … 12 h … 1 h, returning to \"Activate\" at 0, 1× equalling 4× (16 h left after 8 hours), and the text fitting on the button."
    ],
    verify: [
      "Use Entropy Pulse from the Systems screen (see Step 156): the button's label becomes \"Entropy Pulse: ready in 24 h\" and counts down as the clock runs."
    ],
    note: "Screenshot: see Step 158 (the button showing \"Entropy Pulse: ready in 24 h\")."
  },
  {
    n: 160,
    date: "8 Dec 2026",
    title: "Abilities raise Exposure",
    changed: [
      "Using an ability now raises the player's Exposure by its specified amount: Entropy Pulse +3 percentage points per use, shown at once in the resource bar and recorded in the resource history as \"Used Entropy Pulse\". Exposure stops at 100%. Refused uses add nothing.",
      "Modifiers (your rule: gameplay respects modifiers): the gain passes through the existing upgrade effects \"Exposure gain\" (every rise in Exposure) and \"Exposure generated by abilities\". The latter was stored but marked \"(not active yet)\" since Phase 8; it now works. So with Spectral Core (−15%) a pulse adds 2.55 instead of 3.",
      "The Activate button's tooltip shows the Exposure a use adds, e.g. \"Exposure: +3%\", or \"Exposure: +2.55% (base 3%)\" when upgrades change it.",
      "Debug: the Entropy Pulse debug item adds no Exposure, consistent with it skipping costs and cooldowns."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "edited (get_exposure_gain; use raises Exposure)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (Exposure line in the tooltip)"
      ],
      [
        "config/modifier_config.tres",
        "edited (ability_exposure is now active)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "edited (same, plus notes)"
      ]
    ],
    tests: [
      "New test, 15 checks, all pass. Entropy Pulse's cost is 3 and one use takes Exposure 0 → 3, recorded as \"Used Entropy Pulse\". A refused use adds nothing, a second use adds 3 more (6), and debug use adds none. \"Exposure generated by abilities\" is now active.",
      "With Spectral Core owned the gain is 3 × 0.85 = 2.55, a use adds exactly that, and the tooltip reads \"+2.55% (base 3%)\". Exposure never passes 100. On screen, the tooltip shows \"+3%\" and clicking Activate adds 3, as the resource bar shows.",
      "Updated for the new behaviour: the Steps 155–156 tests (uses now add Exposure, and the tooltip has an Exposure line) and the Tree D concealment test (Spectral Core's effect no longer says \"not active yet\"). All Phase 10 tests, the concealment, tooltip, modifier and upkeep tests, and the three permanent tests pass."
    ],
    verify: [
      "With Entropy Pulse usable (see Step 156), note Exposure in the resource bar, then click Activate: Exposure rises by 3%. Hover the button first to see \"Exposure: +3%\".",
      "In the AI Lab, Tree D: Spectral Core's effect no longer says \"(not active yet)\"; with it owned, the tooltip shows +2.55% (base 3%)."
    ],
    note: ""
  },
  {
    n: 161,
    date: "8 Dec 2026",
    title: "Abilities that apply status effects",
    changed: [
      "Abilities can now place a timed status effect on their target instead of changing Health at once. New optional ability property status_effect: the id of an effect from data/world/status_effects.json. Left empty (the default) the ability is an immediate hit, as Entropy Pulse still is.",
      "With a status effect, using the ability places that effect on the selected sector for the ability's own duration (e.g. 6 h). The effect's definition decides what happens each tick: Health per tick, recovery modifiers. Resilience, Adaptation and expiry all work as for any status effect from Phase 9. Costs, cooldown and Exposure still apply.",
      "The Activate button's tooltip describes such abilities: \"Applies Signal Decay for 6 h\", \"Per hour: base −5 Health, after Resilience 20%: −4\", \"Recovery while active: −50% (after Resilience 20%: −40%)\". Base and adjusted values are shown separately, as per your rule. The debug item does the same.",
      "Checks: an ability naming an effect that doesn't exist is reported when loading and refused when used; one with a status effect but no duration is flagged. The game has no status effects defined yet, so nothing changes on screen."
    ],
    files: [
      [
        "scripts/simulation/ability_definition.gd",
        "edited (status_effect)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (use places the effect; load check)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (apply_status_effect takes a duration)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (status-effect description)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "edited (same)"
      ]
    ],
    tests: [
      "New test, 18 checks, all pass, with a test-only ability \"Signal Decay\" and effect. Using it changed no Health at once but placed the effect for the ability's 6 hours (not the effect's own 2), with Exposure and cooldown as usual. The effect's −50% recovery counted as −40% after Resilience 20.",
      "Health went 96.3, 92.6 … 77.8 over the 6 hours (−5 weakened to −4, +0.3 recovery), then recovered normally once the effect expired. Using it again raised Adaptation to the effect, and only the targeted sector was affected. A missing effect is refused, debug use works, immediate-hit abilities are unchanged, and both tooltip texts match.",
      "Step 153's property list now includes status_effect. All Phase 10 tests, the Phase 9 effect and Adaptation tests, and the three permanent tests pass."
    ],
    verify: [
      "Nothing changes on screen yet: Entropy Pulse is still an immediate hit and the game has no status effects defined. In the open editor, click Reload and press Play (F5): everything works as in Step 160.",
      "To try it, an ability entry in data/abilities/abilities.json gets \"status_effect\": \"<effect id>\", with that effect defined in data/world/status_effects.json."
    ],
    note: "No new screenshot: no ability uses this yet."
  },
  {
    n: 162,
    date: "8 Dec 2026",
    title: "Abilities that target a whole country",
    changed: [
      "New target type \"Selected simulated country\" (selected_country): the ability hits every sector of the country selected on the map, and no sector needs to be chosen. Sector abilities (Entropy Pulse) are unchanged.",
      "Your choice: the strength is split evenly across the sectors. A strength-10 country ability gives each of the 12 sectors 10 / 12 ≈ 0.83 base damage, and each share is weakened by that sector's own Resilience, so the total on a fresh country is 8, the same as one Entropy Pulse on one sector. A status-effect country ability places its effect on every sector unchanged, since the effect's definition, not the strength, sets what it does. The cost, influence check, Exposure and cooldown apply once per use, not per sector.",
      "The Activate button (and the debug item) accept a country alone for such abilities. The tooltip shows \"Target: South Asia (all 12 sectors)\", \"Base damage: 10 in total, 0.83 per sector\" and \"After Resilience: 0.67 per sector, 8 in total\", with a range if the sectors' Resilience differs. Each use is announced once for the whole country, with the total that landed."
    ],
    files: [
      [
        "scripts/simulation/ability_definition.gd",
        "edited (selected_country target type)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (get_target_sectors, get_base_damage_per_sector, get_total_adjusted_damage; use splits the strength over every target sector)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (country targets in the tooltip)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "edited (country targets)"
      ]
    ],
    tests: [
      "New test, 17 checks, all pass, with test-only abilities \"Blackout Wave\" (country hit) and \"Static Smog\" (country status effect). The target is all 12 sectors with no sector needed. The split gives 0.833 base per sector, 0.667 after Resilience 20, and Defense at Resilience 50 takes 0.417, for 7.75 in total. One use hit all 12 accordingly, touched no other country, was announced once with −7.75, moved infrastructure health by 7.75/12, and charged Exposure and cooldown once.",
      "The influence requirement is checked on the target country. The smog effect was placed on all 12 sectors for 4 h. Entropy Pulse still needs, and hits, exactly one sector. On screen the button was usable with only a country selected, its tooltip matched (\"10 in total, 0.83 per sector\" / \"0.67 per sector, 8 in total\"), a click took all 12 bars to 99.33, and the debug item read \"Use Blackout Wave on selected country\".",
      "Fixed along the way: a total like 7.9999 displayed as \"8.0\", and now shows \"8\". Step 153's \"unknown target type\" message now lists both types. All Phase 10 tests and the three permanent tests pass."
    ],
    verify: [
      "Nothing changes on screen yet: the only ability in the game, Entropy Pulse, targets a sector. In the open editor, click Reload and press Play (F5): everything works as before.",
      "To try it, an ability entry in data/abilities/abilities.json gets \"target_type\": \"selected_country\"."
    ],
    note: "No new screenshot: no ability in the game targets a country yet."
  },
  {
    n: 163,
    date: "8 Dec 2026",
    title: "Abilities that target several sectors",
    changed: [
      "New target type \"Selected simulated sectors\" (selected_sectors): the ability hits several chosen sectors of the selected country. A new optional ability property, max_targets, limits how many may be chosen (e.g. up to 3; 0 = no limit). Choosing none, or more than the limit, makes the ability unavailable with the reason.",
      "As with whole-country abilities (your earlier choice), the strength is split evenly across the chosen sectors: strength 9 over 3 sectors = 3 each, over 2 = 4.5 each. Each share is weakened by that sector's own Resilience. A status-effect version places its effect on each chosen sector. Cost, influence, Exposure and cooldown apply once per use.",
      "Choosing sectors on the Systems screen: a plain click still selects one sector; Ctrl-click (or Shift-click) adds a sector to the selection or removes it, and every selected bar is outlined. Single-sector abilities such as Entropy Pulse use the most recently clicked sector.",
      "The Activate button and the debug item support it. The tooltip shows \"Target: South Asia's Food, Water, Power (3 sectors)\", \"Base damage: 9 in total, 3 per sector\" and \"After Resilience: 2.4 per sector, 7.2 in total\"."
    ],
    files: [
      [
        "scripts/simulation/ability_definition.gd",
        "edited (selected_sectors, max_targets)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (targets can be a list; split over the chosen sectors)"
      ],
      [
        "scripts/ui/sector_health_grid.gd",
        "edited (Ctrl/Shift-click multi-selection)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (multi-sector targets; shared split-damage text)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "edited (multi-sector targets)"
      ]
    ],
    tests: [
      "New test, 21 checks, all pass, with test-only abilities \"Triple Fault\" (strength 9, up to 3 sectors) and \"Spread Static\" (status effect). Targets are the chosen sectors, with repeats and unknown ids dropped; more than 3, or none, is refused. The split gives 3 each, 2.4 after Resilience 20 and 1.5 for Defense at Resilience 50. One use changed exactly those three sectors and was announced once with the total, charging Exposure and cooldown once. The status version reached each chosen sector, and single-sector abilities given a list use its last sector.",
      "On screen: click Food, Ctrl-click Water and Power gave three outlined bars. The tooltip matched, a fourth was refused with \"Choose at most 3 sectors (4 selected)\", and Ctrl-clicking it again removed it. Activate took the three bars to 97, and a plain click returned to a single selection.",
      "Caught and fixed during testing: a type error that stopped the debug item's script from loading. Updated: the Step 153 and 161 tests for the new property and type. All Phase 10 tests, the sector bar tests and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5) and click Systems. Click one sector bar, then Ctrl-click two more: all three are outlined; Ctrl-click one again to drop it; a plain click returns to one.",
      "No ability in the game targets several sectors yet (Entropy Pulse uses the last-clicked sector). To try it, an ability entry gets \"target_type\": \"selected_sectors\" (and optionally \"max_targets\")."
    ],
    note: ""
  },
  {
    n: 164,
    date: "8 Dec 2026",
    title: "Ability confirmation panel",
    changed: [
      "Clicking Activate now opens a confirmation panel in the middle of the screen instead of using the ability at once. It previews:",
      "the target (\"South Asia's Food\"); each resource cost with what you have and what would remain (\"10 Data (492 → 482)\"); Exposure now → after (\"+3% (0% → 3%)\"); the cooldown it starts (24 h); and the gameplay effect. For an immediate hit that is each target sector's Health now → after with base and adjusted damage (\"Food: 100 → 92 (base −10, after Resilience −8)\", plus a total for several sectors); for a status effect it is the effect, its duration and what it does each hour.",
      "Confirm uses the ability; Cancel or Esc closes the panel and nothing happens. The panel stays live while open: if something changes (e.g. Compute runs short), the numbers update, Confirm is disabled and the reason is shown.",
      "The numbers come from a new preview in the ability manager, which uses the same calculations as the real use but changes nothing, so the preview always matches the result. Works for single-sector, multi-sector and whole-country abilities.",
      "Note: abilities check their resource costs, but deducting them hasn't been asked for yet. The panel shows what would remain, but the amounts don't drop yet.",
      "Also fixed: the ability buttons no longer error if their ability disappears from the data (they disable themselves)."
    ],
    files: [
      [
        "scripts/ui/ability_confirm_panel.gd",
        "new"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (preview)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (opens the panel; missing-ability guard)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "edited (missing-ability guard)"
      ],
      [
        "scenes/main.tscn",
        "edited (AbilityConfirmPanel)"
      ]
    ],
    tests: [
      "New test, 23 checks, all pass. The preview's costs, Exposure 0 → 3, cooldown 24 and Food 100 → 92 (base 10, after Resilience 8) match the real use, and it changes nothing. Clicking Activate opened the panel without using the ability; the title, target, three costs, Exposure, cooldown and Food line all matched, and the panel is centred and fully on screen.",
      "Cancel and Esc each closed it with nothing changed. Compute dropping to 3 while open disabled Confirm with \"Can't use: Not enough Compute: needs 15, has 3\" and updated the preview; clicking the disabled Confirm did nothing, and restoring Compute re-enabled it. Confirm then used the ability exactly as previewed (Food 92, Exposure 3, cooldown 24), closed the panel, and the button showed the cooldown. A whole-country ability previewed 12 sectors and a total.",
      "Older ability tests that check other things (targets, cooldown, Exposure, resources) use the button directly; the panel has its own test. All Phase 10 tests and the three permanent tests pass."
    ],
    verify: [
      "With Entropy Pulse usable (see Step 156), select a sector and click Activate: the panel appears with the costs, Exposure, cooldown and the sector's Health now → after. Press Esc or Cancel: nothing happens. Click Activate again and Confirm: the bar drops by 8 and the button shows the cooldown."
    ],
    note: ""
  },
  {
    n: "164b",
    date: "8 Dec 2026",
    title: "Costs deducted; activation is one transaction",
    changed: [
      "Your choices: confirmed abilities now deduct their Data, Compute and Energy costs (Entropy Pulse: 10 / 15 / 5) through the existing resource system, recorded in the resource history as \"Used Entropy Pulse\". The resource bar updates at once.",
      "Permanent rule (yours): every resource transaction is atomic: either all of it succeeds or nothing changes, and resources are never deducted for an unsuccessful action. An activation now runs as a single transaction: (1) every requirement and the target are validated before anything changes; (2) all costs are spent at once, and if any part fails, what was already taken is restored exactly; (3) the effect is applied; (4) Exposure and cooldown follow; (5) the use is announced.",
      "Confirm re-checks everything at the moment it is pressed. If something is no longer satisfied, the activation is cancelled with nothing changed and the panel shows why. Rapid repeated clicks can't activate twice: Confirm ignores clicks while confirming and the panel closes first, and the manager refuses a second activation started while one is in progress. Cancel and Esc change nothing.",
      "Also fixed: an ability button whose ability was missing when the screen loaded stayed disabled for good; buttons now pick their ability up once it exists. The debug item still spends nothing."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "edited (use as one transaction; atomic cost spending with rollback; re-entry guard)"
      ],
      [
        "scripts/ui/ability_confirm_panel.gd",
        "edited (re-validate on Confirm; click guard)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (recovers when its ability appears)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "edited (same)"
      ]
    ],
    tests: [
      "New cost test, 13 checks, all pass. A use spends exactly 10 / 15 / 5, matching the preview, recorded as \"Used Entropy Pulse\" for each resource. Refused and debug uses spend nothing, Energy 4 of 5 refuses with nothing spent, and exactly enough spends down to 0. Through the panel: Cancel spends nothing, Confirm spends exactly what was shown, and the resource bar updates.",
      "New transaction test, 14 checks, all pass. Energy was drained between the check and the deduction: the use failed and Data and Compute were restored exactly, with no effect, Exposure or cooldown. Not enough Data, cooldown, low influence and an invalid target each refused with nothing at all changed. A second activation started during the first was refused (charged once). Confirm re-validated when Data dropped after the panel opened (cancelled, panel shows why), three rapid clicks gave exactly one activation and one deduction, and Cancel changed nothing.",
      "The Step 155 test now expects the costs to be spent. All Phase 10 tests, the DEBUG Resources test and the three permanent tests pass."
    ],
    verify: [
      "With Entropy Pulse usable (see Step 156), note Data/Compute/Energy, click Activate and Confirm: they drop by 10 / 15 / 5, exactly as the panel showed. Activate again and Cancel: nothing changes."
    ],
    note: ""
  },
  {
    n: 165,
    date: "8 Dec 2026",
    title: "Recent abilities history",
    changed: [
      "The Systems screen has a \"Recent abilities\" panel beside the Activate button, listing the last ten abilities activated, newest first. Each row gives the simulated time, the ability, its target and what it did, e.g. \"Day 1, Hour 05 Entropy Pulse → South Asia's Food −8 Health\". Country and multi-sector abilities show their target the same way (\"all of Japan\", \"China's Food, Water, Power\"), and status effects show the effect and its duration.",
      "It updates the moment an ability is confirmed. Only completed gameplay activations are recorded: cancelled, refused and debug uses aren't. A new game clears it.",
      "Data-driven: the ability manager keeps the history (Abilities.get_history(), limit editable as history_limit = 10); the panel only displays it."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "edited (history, history_changed)"
      ],
      [
        "scripts/ui/ability_history_panel.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited (AbilityHistory on the Systems screen)"
      ]
    ],
    tests: [
      "New test, 15 checks, all pass. The panel starts with \"No abilities used yet.\" One use each of a sector, a country, a multi-sector and a status-effect test ability gave four correct rows, newest first. Failed and debug uses weren't recorded. Twelve uses kept only the last ten, dropping the two oldest. Through the real button: a cancelled activation wasn't recorded and a confirmed one appeared at once.",
      "Ten rows fit at least 16 px below the sector bars, inside the screen and clear of the button, at 1280×720, 1920×1080 and 2400×900. A new game clears the history.",
      "All Phase 10 tests, the sector bar tests and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5), pick a starting country and click Systems: under the bars, right of the Activate button, \"Recent abilities\" says \"No abilities used yet.\"",
      "Use Entropy Pulse (see Step 156) and Confirm: a row appears with the time, Entropy Pulse, the target sector and −8 Health."
    ],
    note: ""
  },
  {
    n: "165b",
    date: "8 Dec 2026",
    title: "Entropy Pulse official; debug item removed",
    changed: [
      "Your direction for the first 24 abilities: Entropy Pulse is now an official gameplay ability, the first of the 24, to be listed at Step 166. Only its temporary debug activation item (\"Use Entropy Pulse on selected sector\" in DEBUG Resources) is removed. The per-sector debug items stay.",
      "Recorded for the coming steps: every ability has configurable Data, Compute and Energy costs, Exposure, cooldown, duration, prerequisite, target scope and distribution (shared or individual effect strength). Abilities fall into five power tiers with costs rising by tier, all numbers are provisional balancing values kept in data (final balancing in Phase 21), and everything stays a fictional local simulation mechanic.",
      "Already in place: costs, Exposure, cooldown, duration, prerequisite and target scope are all data properties of the existing ability system. Distribution today is fixed by target scope: country and multi-sector abilities share (split) their strength. A separate distribution property, for an \"individual\" option, and a tier property will be added when the ability steps call for them."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited (debug item removed)"
      ],
      [
        "scripts/ui/debug_ability_button.gd",
        "deleted"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited (comment)"
      ]
    ],
    tests: [
      "The Step 155 test's on-screen part now uses the real Activate button (selection, tooltip numbers, hits on Food and Water, clearing the selection) and checks the debug item is gone while the sector debug items remain. The Step 162 test dropped its debug-item check.",
      "All Phase 10 tests, the DEBUG Resources and Power debug tests, and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload, press Play (F5) and open DEBUG Resources: the sector items are there, but \"Use Entropy Pulse on selected sector\" is gone. Entropy Pulse is used through the Systems screen's Activate button."
    ],
    note: ""
  },
  {
    n: 166,
    date: "8 Dec 2026",
    title: "Entropy Pulse (Tier 1)",
    changed: [
      "Your Entropy table begins. Entropy Pulse, already built, is now the first official ability: Tier 1, −10 sector Health (weakened by Resilience), 10 Data / 15 Compute / 5 Energy, 3% Exposure, 24 h cooldown, needs Neural Expansion and 25% influence.",
      "Two new ability properties from your property list. tier (1–5; costs generally rise with tier) and distribution: \"shared\" splits the strength across several targets (as before), while \"individual\" gives each target the full strength.",
      "Provisional tier pricing (your choice): T1 10/15/5, 3%, 24 h; T2 25/30/15, 5%, 36 h; T3 50/60/30, 8%, 48 h; T4 100/120/60, 15%, 96 h; T5 200/200/120, 25%, 168 h. All values sit in data/abilities/abilities.json for Phase 21 balancing.",
      "New on the Systems screen: an ability chooser above the Activate button lists every ability as \"T1 Entropy Pulse\" etc. (built from the data file, so new abilities appear automatically)."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "rewritten (the Entropy table)"
      ],
      [
        "scripts/simulation/ability_definition.gd",
        "edited (tier, distribution, target_health_below, stress range, random_sector)"
      ],
      [
        "scripts/ui/ability_selector.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited (AbilitySelector)"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "All 8 Entropy abilities load in order with the right tiers and costs, and every prerequisite is a real upgrade. Entropy Pulse takes Food to 92. A shared country ability splits 12 into 1 (0.8) per sector, an individual one hits each for the full 8, and an unknown distribution is reported. The chooser lists all 8 with tiers and points the button at the chosen one."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources)."
    ],
    note: ""
  },
  {
    n: 167,
    date: "8 Dec 2026",
    title: "Blackout (Tier 2)",
    changed: [
      "Applies a temporary Disabled status to one sector for 6 h. While disabled the sector's status reads \"Disabled\" (its Health is unchanged), it doesn't recover, and it counts as 0 in the country's infrastructure health. When the effect ends the normal status and recovery return.",
      "Engine: status effects can now set disables (data/world/status_effects.json). The game's first real status effects are defined there: Blackout, Fracture, Decay Field, Stasis and Critical Failure.",
      "Tier 2: 25/30/15, 5% Exposure, 36 h cooldown, needs Cognitive Compression and 30% influence."
    ],
    files: [
      [
        "data/world/status_effects.json",
        "edited (the game's effects)"
      ],
      [
        "scripts/simulation/sector_state.gd",
        "edited (disabled)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (disables, effect-driven sector state)"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "Power at 80 became Disabled with Health unchanged; infrastructure health became 11/12 of 100; no recovery while disabled; after 6 h it ended and recovery resumed. On screen, the Power bar's tooltip says \"Status: Disabled\"."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources).",
      "After Blackout, hover the sector's bar: \"Status: Disabled\"; the country panel's Infrastructure health drops by a twelfth."
    ],
    note: ""
  },
  {
    n: 168,
    date: "8 Dec 2026",
    title: "Fracture (Tier 2)",
    changed: [
      "−15 sector Resilience for 12 ticks. While active, every harmful effect on the sector is weakened less (Resilience 20 → 5, so a −10 hit lands as −9.5 instead of −8). Resilience returns after 12 ticks.",
      "Engine: status effects can change Resilience (resilience_add), applied exactly. Everything that weakens harm now uses the sector's effective Resilience, and tooltips show it.",
      "Tier 2, needs Cognitive Compression and 30% influence."
    ],
    files: [
      [
        "scripts/simulation/sector_state.gd",
        "edited (effective Resilience)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (resilience_add)"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "Water's Resilience 20 → 5, a −10 hit then landed as −9.5, and Resilience was back to 20 after 12 ticks."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources)."
    ],
    note: ""
  },
  {
    n: 169,
    date: "8 Dec 2026",
    title: "Decay Field (Tier 2)",
    changed: [
      "Gradual Health decay for 10 ticks: −2 Health a tick (−1.6 after Resilience 20), while normal recovery still runs. Built entirely from the existing status-effect engine (data only).",
      "Tier 2, needs Parallel Thought and 30% influence."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "Decay Field"
      ],
      [
        "data/world/status_effects.json",
        "decay_field"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "Finance 100 → 89 after 10 ticks (−1.6 + 0.5 each tick), then the effect ended."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources)."
    ],
    note: ""
  },
  {
    n: 170,
    date: "8 Dec 2026",
    title: "Overload (Tier 3)",
    changed: [
      "−25 sector Health at once (20 after Resilience 20), with a high Compute cost: 100 instead of Tier 3's usual 60. Tier 3: 50 Data / 100 Compute / 30 Energy, 8% Exposure, 48 h cooldown, needs Quantum Fabrication and 40% influence."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "Overload"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "Industry 100 → 80, and exactly 100 Compute spent."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources)."
    ],
    note: ""
  },
  {
    n: 171,
    date: "8 Dec 2026",
    title: "Stasis (Tier 2)",
    changed: [
      "Suspends one sector's passive recovery for 6 ticks: no recovery at all. As a suspension it is absolute by design, not weakened by Resilience. Recovery resumes when it ends.",
      "Engine: status effects can suspend recovery (suspends_recovery). Tier 2, needs Autonomous Learning and 30% influence."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "edited (suspends_recovery)"
      ],
      [
        "data/world/status_effects.json",
        "stasis"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "Transportation at 50 stayed at 50 for 6 ticks, then recovered to 50.5."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources)."
    ],
    note: ""
  },
  {
    n: 172,
    date: "8 Dec 2026",
    title: "System Shock (Tier 3) and sector Stress",
    changed: [
      "Applies random fictional Stress (10–30, weakened by Resilience) to one random sector of the selected country; no sector needs choosing. The pick and amount use a seeded random generator, so the same game state always gives the same result.",
      "New sector value Stress (0–100), from your Phase 9 sector spec, as a minimal generic version (your choice). Stress slows recovery (recovery × (1 − Stress/100)) and fades 1 a tick (stress_decay_per_tick in data/world/sectors.json). It is saved with the sector and shown in the bar's tooltip.",
      "New target type \"random_sector\" and ability properties stress_min / stress_max. Tier 3, needs Recursive Intelligence and 40% influence."
    ],
    files: [
      [
        "scripts/simulation/sector_state.gd",
        "edited (stress)"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (change_sector_stress, decay_stress)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (random sector, Stress, seeded random)"
      ],
      [
        "data/world/sectors.json",
        "edited (stress_decay_per_tick)"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "Exactly one sector got 8–24 Stress after Resilience, recorded in the history with the sector hit. Its recovery was 0.5 × (1 − Stress/100), and Stress faded 1 a tick. Two identical game states gave the same sector and amount. Stress survives saving."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources).",
      "After System Shock the history shows which sector it hit; hover that sector's bar to see its Stress."
    ],
    note: ""
  },
  {
    n: 173,
    date: "8 Dec 2026",
    title: "Critical Failure (Tier 3)",
    changed: [
      "A critical-status debuff that can only be applied to an already weakened sector: Health below 75 (strained or worse). On a healthy sector it is unavailable, with \"Target must already be weakened: Healthcare Health 100 (needs below 75)\".",
      "The debuff lasts 8 h: −3 Health a tick, recovery −100% and Resilience −10 (both counted through the gameplay rules: the −100% is weakened by the remaining Resilience 10 to −90%). A strained sector is pushed down into Critical.",
      "New ability property target_health_below, checked with the target in the requirements, the tooltip and the confirmation panel. Tier 3, needs Recursive Intelligence and 40% influence."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "edited (target condition)"
      ],
      [
        "data/world/status_effects.json",
        "critical_failure"
      ]
    ],
    tests: [
      "Covered by the Entropy-table test (test_entropy_abilities, 33 checks, all pass).",
      "Refused on Healthcare at 100 with the reason; allowed at 70. Resilience 10, recovery 0.05, Health −2.65 a tick, reaching Critical. On screen the button shows the reason on a healthy sector.",
      "Updated older tests for the new data and fields: SectorState now saves stress; sectors have stress_decay_per_tick; the game has 8 abilities and 5 status effects; new target type and properties. All Phase 9 and Phase 10 tests and the three permanent tests pass."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the new drop-down above Activate, click a sector bar, hover Activate for its costs, effect and requirements. To use it you need its prerequisite upgrade and enough AI influence in the target (Data can be raised in DEBUG Resources).",
      "Critical Failure is unavailable on a healthy sector; weaken one first (e.g. Entropy Pulse or DEBUG \"health −10\" ×3), then use it."
    ],
    note: ""
  },
  {
    n: 174,
    date: "8 Dec 2026",
    title: "Neural Bloom (Tier 1)",
    changed: [
      "+5 AI influence in the selected country at once. Like damage through Resilience, the gain goes through the target's Security, with the same factor that slows influence growth: 5 × (1 − 0.75 × Security/100). At Security 37 that is +3.62.",
      "Needs AI presence in the target (at least 0.1%); unavailable on a country already at 100%. Never goes above 100. Tier 1 (10/15/5, +3% Exposure, 24 h), needs Signal Resonance.",
      "New ability property influence_gain. The tooltip, confirmation panel and history show base and adjusted influence, before → after."
    ],
    files: [
      [
        "scripts/simulation/ability_definition.gd",
        "edited (influence_gain and the new properties)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (influence, Security factor)"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited"
      ],
      [
        "scripts/ui/ability_confirm_panel.gd",
        "edited"
      ],
      [
        "scripts/ui/ability_history_panel.gd",
        "edited"
      ],
      [
        "data/abilities/abilities.json",
        "neural_bloom"
      ]
    ],
    tests: [
      "Covered by the Influence-table test (test_influence_abilities, 44 checks, all pass).",
      "Refused at 0% with nothing spent; at 10% the gain matched the Security formula, with costs, Exposure and cooldown taken; capped at 100; history and preview correct."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and select a country on the world map (Resonance Burst needs no country). Hover Activate for its costs, effect and requirements; its prerequisite is a Tree B (influence) upgrade."
    ],
    note: ""
  },
  {
    n: 175,
    date: "8 Dec 2026",
    title: "Resonance Burst (Tier 2)",
    changed: [
      "Doubles AI influence generation for 12 simulated hours: the ai_growth multiplier, which covers growth in the starting country and spread between countries, is ×2 while active.",
      "First global ability (new target type global, \"Your AI\"): no country needed.",
      "New minimal timed-modifier system: an ability's modifiers (same format as upgrade modifiers) count in the Modifiers global for its duration. The timer counts down on sim ticks; using it again restarts the timer instead of stacking. A new game clears it. Tier 2, needs Digital Echo."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (timed modifiers)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (timed effects, global target)"
      ],
      [
        "data/abilities/abilities.json",
        "resonance_burst"
      ]
    ],
    tests: [
      "Covered by the Influence-table test (test_influence_abilities, 44 checks, all pass).",
      "While active the starting country grew exactly twice as much in the same hour; 11 h left after one tick; reuse restarted to 12 h with one effect; ended after its duration; a new game ended it."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and select a country on the world map (Resonance Burst needs no country). Hover Activate for its costs, effect and requirements; its prerequisite is a Tree B (influence) upgrade.",
      "After Resonance Burst the Activate tooltip shows \"Active: N h left\"."
    ],
    note: ""
  },
  {
    n: 176,
    date: "8 Dec 2026",
    title: "Digital Seed (Tier 1)",
    changed: [
      "One point of AI influence (after Security) into an eligible region: one the AI hasn't reached yet (below 1%) that borders a country with at least 5% AI influence.",
      "New ability properties target_influence_below and neighbor_influence_min, each with a reason when not met. A seeded region has AI presence, so Neural Bloom can then be used there. Tier 1, needs Distributed Presence."
    ],
    files: [
      [
        "scripts/simulation/ability_manager.gd",
        "edited (target conditions)"
      ],
      [
        "data/abilities/abilities.json",
        "digital_seed"
      ]
    ],
    tests: [
      "Covered by the Influence-table test (test_influence_abilities, 44 checks, all pass).",
      "Refused with no influenced neighbour and on a region at 1%; worked once a neighbour had 5%; Bloom then became usable there."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and select a country on the world map (Resonance Burst needs no country). Hover Activate for its costs, effect and requirements; its prerequisite is a Tree B (influence) upgrade."
    ],
    note: ""
  },
  {
    n: 177,
    date: "8 Dec 2026",
    title: "Collective Mind (Tier 3)",
    changed: [
      "For 24 h the selected region combines influence from all its adjacent regions: every influenced neighbour spreads into it even below the normal spread threshold (20%), and it receives twice as much. Only the target region is affected.",
      "Uses the timed-modifier system per country: spread_threshold ×0 and influence_received ×2 for that country. Influence spread now reads these two country modifiers. Needs a neighbour with 1%+ influence. Tier 3, needs Hyperconnectivity."
    ],
    files: [
      [
        "scripts/simulation/influence_spread.gd",
        "edited (per-country threshold and received multiplier)"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (passes Modifiers to spread)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (country modifiers)"
      ],
      [
        "config/modifier_config.tres",
        "labels"
      ],
      [
        "data/abilities/abilities.json",
        "collective_mind"
      ]
    ],
    tests: [
      "Covered by the Influence-table test (test_influence_abilities, 44 checks, all pass).",
      "A 10% neighbour spread nothing before; with the effect the region gained exactly the spread formula ×2 (no other neighbour gained); back to normal after 24 h.",
      "Updated the Entropy test for 12 abilities. All Phase 10 tests, the influence spread, growth and modifier tests, and the three permanent tests pass."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and select a country on the world map (Resonance Burst needs no country). Hover Activate for its costs, effect and requirements; its prerequisite is a Tree B (influence) upgrade.",
      "Collective Mind: use it on a country next to one with some influence; its AI influence then rises each hour for 24 h."
    ],
    note: ""
  },
  {
    n: 178,
    date: "8 Dec 2026",
    title: "Emergency Reboot (Tier 1)",
    changed: [
      "+15 AI Integrity, never above the Integrity limit; unavailable when Integrity is already full.",
      "New ability property resource_gains ({resource: amount}: Data, Compute, Energy, AI Integrity), applied after costs in the same transaction. Targets your AI. Needs Memory Redundancy."
    ],
    files: [
      [
        "scripts/simulation/ability_definition.gd",
        "edited (resource_gains, ai_status_effect, purges_negative_effects, ability target)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (gains)"
      ],
      [
        "data/abilities/abilities.json",
        "emergency_reboot"
      ]
    ],
    tests: [
      "Covered by the AI management test (test_ai_abilities, 48 checks, all pass).",
      "Refused at full Integrity; 70 → 85 with costs, Exposure and cooldown; max − 5 → max (only +5 recorded)."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate (these need no country). Hover Activate for its costs, effect and requirements; prerequisites are in the Integrity, Resource and Processing trees."
    ],
    note: ""
  },
  {
    n: 179,
    date: "8 Dec 2026",
    title: "Power Surge (Tier 2)",
    changed: [
      "+25 Compute for −20 Energy (its Energy cost) plus 25 Data. Unavailable when Compute is already at its maximum. Needs Energy Optimization."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "power_surge"
      ]
    ],
    tests: [
      "Covered by the AI management test (test_ai_abilities, 48 checks, all pass).",
      "50 → 75 Compute, 1000 → 980 Energy; without 20 Energy refused with nothing changed."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate (these need no country). Hover Activate for its costs, effect and requirements; prerequisites are in the Integrity, Resource and Processing trees."
    ],
    note: ""
  },
  {
    n: 180,
    date: "8 Dec 2026",
    title: "Memory Purge (Tier 2)",
    changed: [
      "Removes one negative AI status effect: the one with the most time left. Unavailable when there is none.",
      "New minimal AI status effects: timed effects on the AI itself, defined in data/abilities/ai_status_effects.json (name, negative, duration, modifiers). The first is Overheating, Overclock's drawback. Needs Error Correction."
    ],
    files: [
      [
        "data/abilities/ai_status_effects.json",
        "new (overheating)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (AI status effects, purge)"
      ],
      [
        "data/abilities/abilities.json",
        "memory_purge"
      ]
    ],
    tests: [
      "Covered by the AI management test (test_ai_abilities, 48 checks, all pass).",
      "Refused with nothing to remove; after Overclock it removed Overheating (decay stopped) while Overclock's +30% stayed."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate (these need no country). Hover Activate for its costs, effect and requirements; prerequisites are in the Integrity, Resource and Processing trees.",
      "Use Overclock, then Memory Purge: the confirmation panel says it removes Overheating."
    ],
    note: ""
  },
  {
    n: 181,
    date: "8 Dec 2026",
    title: "Hibernation (Tier 3)",
    changed: [
      "For 24 h: all AI upkeep and all active influence generation (growth and spread) are paused.",
      "New modifier target upkeep (multiplies all upgrade upkeep), used ×0 here together with ai_growth ×0. Needs Emergency Restoration."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (upkeep modifier)"
      ],
      [
        "data/abilities/abilities.json",
        "hibernation"
      ]
    ],
    tests: [
      "Covered by the AI management test (test_ai_abilities, 48 checks, all pass).",
      "With an upgrade given upkeep for the test: upkeep 0 and growth factor 0 while active; the starting country did not grow; both back after 24 h. (No upgrade has upkeep in the data yet.)"
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate (these need no country). Hover Activate for its costs, effect and requirements; prerequisites are in the Integrity, Resource and Processing trees."
    ],
    note: ""
  },
  {
    n: 182,
    date: "8 Dec 2026",
    title: "Overclock (Tier 3)",
    changed: [
      "Ability strength +30% for 12 h (new ability_strength modifier: it scales every ability's damage, Stress, influence and resource gains before the target's Resilience or Security).",
      "Drawback: places Overheating on the AI for 12 h, +1 Integrity decay per hour. Integrity decay is now a real mechanic: base 0 per hour (player_config integrity_decay_per_hour), changed by the integrity_decay modifier, so Recursive Intelligence's +10% now applies to it. Needs Virtual Foundry."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "edited (Integrity decay)"
      ],
      [
        "scripts/simulation/player_config.gd",
        "integrity_decay_per_hour"
      ],
      [
        "config/modifier_config.tres",
        "integrity_decay active; labels"
      ],
      [
        "data/abilities/abilities.json",
        "overclock"
      ]
    ],
    tests: [
      "Covered by the AI management test (test_ai_abilities, 48 checks, all pass).",
      "Strength ×1.3 for 12 h; Entropy Pulse 10 → 10.4 after Resilience; Reboot would give 19.5; Integrity fell by the decay each hour; both ended after 12 h."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate (these need no country). Hover Activate for its costs, effect and requirements; prerequisites are in the Integrity, Resource and Processing trees."
    ],
    note: ""
  },
  {
    n: 183,
    date: "8 Dec 2026",
    title: "Data Conversion (Tier 1)",
    changed: [
      "Converts 30 Data into 10 Energy, an unfavourable 3:1 rate (cost 30 Data, resource_gains 10 Energy). Needs Data Harvest."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "data_conversion"
      ]
    ],
    tests: [
      "Covered by the AI management test (test_ai_abilities, 48 checks, all pass).",
      "100 → 70 Data, 50 → 60 Energy; with under 30 Data refused, nothing changed."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate (these need no country). Hover Activate for its costs, effect and requirements; prerequisites are in the Integrity, Resource and Processing trees."
    ],
    note: ""
  },
  {
    n: 184,
    date: "8 Dec 2026",
    title: "Cognitive Reset (Tier 2)",
    changed: [
      "Resets one unlocked ability's cooldown. New target type ability: the target is another ability, which must be unlocked (its upgrade owned), cooling down, and not Cognitive Reset itself.",
      "A second drop-down appears above the ability chooser when Cognitive Reset is chosen, listing unlocked abilities on cooldown with the hours left. Needs Parallel Thought."
    ],
    files: [
      [
        "scripts/ui/ability_target_selector.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "AbilityTargetSelector"
      ],
      [
        "scripts/ui/ability_button.gd",
        "edited"
      ],
      [
        "scripts/ui/ability_confirm_panel.gd",
        "edited"
      ],
      [
        "scripts/ui/ability_history_panel.gd",
        "edited"
      ],
      [
        "data/abilities/abilities.json",
        "cognitive_reset"
      ]
    ],
    tests: [
      "Covered by the AI management test (test_ai_abilities, 48 checks, all pass).",
      "Refused with no target, on itself, on a ready ability and on a locked one; reset Power Surge to ready and started its own 36 h cooldown; on screen the second chooser, tooltip, confirmation panel and history all show it.",
      "All Phase 10 tests, the upkeep, modifier, research-tree and influence tests, and the three permanent tests pass."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate (these need no country). Hover Activate for its costs, effect and requirements; prerequisites are in the Integrity, Resource and Processing trees.",
      "Use any ability with a cooldown, then choose Cognitive Reset: pick the ability in the second drop-down and Activate."
    ],
    note: ""
  },
  {
    n: 185,
    date: "8 Dec 2026",
    title: "Pandora Event (Tier 4)",
    changed: [
      "Starts one random world crisis, chosen with seeded randomness (the same game state always gives the same crisis): Cascade Failure (recovery ×0.5, 48 h), Market Panic (stability −0.5/h, 48 h), Signal Storm (every sector −0.5 Health/h, 24 h) or Supply Shock (recovery ×0.75 and stability −0.25/h, 48 h).",
      "New minimal world events (data/world/world_events.json): timed world-wide crises made of modifiers, reported in the Intel feed when they start. New world modifiers read by WorldState each hour: world_recovery, stability_drain (every country''s stability, so global instability rises) and sector_decay (through Resilience).",
      "New restriction global_influence_requirement: Tier 4 needs 10% global AI influence. Needs Synthetic Ubiquity."
    ],
    files: [
      [
        "data/world/world_events.json",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited (world pressure, recovery multiplier)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (world events, global influence)"
      ],
      [
        "scripts/simulation/intel.gd",
        "edited (post)"
      ],
      [
        "data/abilities/abilities.json",
        "pandora_event"
      ]
    ],
    tests: [
      "Covered by the Catastrophe test (test_catastrophe_abilities, 41 checks, all pass).",
      "Refused below 10% global influence with nothing spent; one crisis from the pool started, reported in Intel and history; different hours gave different crises; the same state gave the same one."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and hover Activate. These need a lot of global AI influence (10% for Tier 4, 30% / 50% for Tier 5); for a quick look, raise influence with Neural Bloom or wait for spread."
    ],
    note: ""
  },
  {
    n: 186,
    date: "8 Dec 2026",
    title: "Containment Breach (Tier 4)",
    changed: [
      "Global instability for 24 h: every country loses 1 stability per hour, so global stability falls. Needs Disappearing Act."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "containment_breach"
      ]
    ],
    tests: [
      "Covered by the Catastrophe test (test_catastrophe_abilities, 41 checks, all pass).",
      "A country lost exactly 1 stability in an hour and global stability fell; it stopped after 24 h."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and hover Activate. These need a lot of global AI influence (10% for Tier 4, 30% / 50% for Tier 5); for a quick look, raise influence with Neural Bloom or wait for spread."
    ],
    note: ""
  },
  {
    n: 187,
    date: "8 Dec 2026",
    title: "Deadlock (Tier 4)",
    changed: [
      "The world''s generic recovery multiplier ×0.5 for 48 h: every sector in every country recovers at half speed. Needs Immutable Core."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "deadlock"
      ]
    ],
    tests: [
      "Covered by the Catastrophe test (test_catastrophe_abilities, 41 checks, all pass).",
      "A damaged sector''s recovery rate halved; back to normal after 48 h."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and hover Activate. These need a lot of global AI influence (10% for Tier 4, 30% / 50% for Tier 5); for a quick look, raise influence with Neural Bloom or wait for spread."
    ],
    note: ""
  },
  {
    n: 188,
    date: "8 Dec 2026",
    title: "Judgment Day (Tier 5)",
    changed: [
      "A fictional strategic crisis, built only from an invented Strategic Crisis meter, narrative events and consequences. It models no weapons, authorization, targeting or launch systems, and none of its texts mention them.",
      "Use: the meter jumps 0 → 40 and Brinkmanship begins (72 h, +1.5 a hour, against a natural fade of 0.5). Narrative reports appear in the Intel feed at 25, 50, 75 and 100. Each meter point costs every country 0.01 stability per hour and you 0.02 Exposure per hour (World crisis). At 100 the world enters Global Standstill for 48 h: no recovery anywhere, stability −1/h, every sector −0.5/h.",
      "A strategic decision, not an instant win: nothing changes at once; the damage builds over days and so does your Exposure (on top of its 25%), and the meter fades only after Brinkmanship ends.",
      "New minimal world meters (data/world/world_meters.json) with thresholds, decay and per-point consequences; a world status line on Systems shows the meter and active world events. Tier 5 needs 30% global influence and Omnipresence."
    ],
    files: [
      [
        "data/world/world_meters.json",
        "new (strategic_crisis)"
      ],
      [
        "scripts/ui/world_status_label.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "WorldStatus"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (World crisis Exposure)"
      ],
      [
        "data/abilities/abilities.json",
        "judgment_day"
      ]
    ],
    tests: [
      "Covered by the Catastrophe test (test_catastrophe_abilities, 41 checks, all pass).",
      "0 → 40 with Brinkmanship 72 h; Intel reported the 25 threshold and the event; 41 after an hour; that hour cost a country 0.41 stability and the player 0.82 Exposure (recorded as World crisis); 100 after 60 h with Global Standstill (recovery 0) and its report; fading 0.5/h after Brinkmanship ended. The narrative texts contain none of weapon, missile, nuclear, warhead, launch, target or strike."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and hover Activate. These need a lot of global AI influence (10% for Tier 4, 30% / 50% for Tier 5); for a quick look, raise influence with Neural Bloom or wait for spread.",
      "After using it, watch the amber world status line above the ability chooser and the Intel feed as the hours pass."
    ],
    note: ""
  },
  {
    n: 189,
    date: "8 Dec 2026",
    title: "Event Omega (Tier 5)",
    changed: [
      "Massive endgame collapse for 72 h: every sector in every country loses 1 Health per hour (0.8 after Resilience 20), no recovery anywhere, stability −0.5/h everywhere, and the AI''s Integrity drains 3 per hour.",
      "Needs 50% global AI influence and Synthetic Consciousness.",
      "Balance note: Tier 5 Compute cost lowered from 200 to 150 (provisional). The Compute bar is capped by max Compute, which upgrades raise only to about 155-175, so 200 could never be paid."
    ],
    files: [
      [
        "data/abilities/abilities.json",
        "event_omega; T5 Compute 150"
      ]
    ],
    tests: [
      "Covered by the Catastrophe test (test_catastrophe_abilities, 41 checks, all pass).",
      "Power fell 100 → 99.2 in an hour with recovery 0; Integrity fell by the decay (3 or more per hour); everything ended after 72 h. A new world resets the meters.",
      "Full regression run (all tests)."
    ],
    verify: [
      "Play (F5), pick a starting country, Systems: choose the ability in the drop-down above Activate and hover Activate. These need a lot of global AI influence (10% for Tier 4, 30% / 50% for Tier 5); for a quick look, raise influence with Neural Bloom or wait for spread."
    ],
    note: ""
  },
  {
    n: "C10",
    date: "8 Dec 2026",
    title: "Active abilities: 24 things for the player to do",
    changed: [
      "Checkpoint for Phase 10, no new features: the full regression was run and a checkpoint test written for your overview. The player now has 24 active abilities, actions with resource costs and cooldowns, kept separate from upgrades, which permanently modify the AI.",
      "Phase 10 at a glance: one data-driven ability engine (abilities.json, no per-ability code) with five provisional tiers. Four tables: Entropy (sector damage, status effects, Stress), Influence (influence gain, timed modifiers), AI management (resource gains, ability strength, AI status effects, cooldown reset) and Catastrophe (world events, world modifiers, the fictional Strategic Crisis meter).",
      "Every activation is one atomic transaction: validated, costs spent, effect applied, Exposure and cooldown, history. A failure changes nothing. Gameplay abilities go through modifiers (Resilience, Security, ability strength); debug controls bypass them.",
      "On the Systems screen: ability chooser, Activate button with a full tooltip, confirmation panel, Cognitive Reset's target chooser, recent-abilities history and the world status line."
    ],
    files: [
      [
        "(no game files changed)",
        "checkpoint test only"
      ]
    ],
    tests: [
      "Checkpoint 10 test, 15 checks, all pass. All 24 load with no problems in tiers 5 / 8 / 6 / 3 / 2. Each costs resources, has a cooldown and a real prerequisite. Abilities and upgrades share no ids, and using abilities never changed an upgrade.",
      "All 24 were used once through the real gameplay path. Costs (plus any gains), Exposure, cooldown and history were exact. An immediate second use was refused with nothing changed. With 0 Data all 24 were refused, and resources, world, history, effects and meters stayed untouched.",
      "Cooldowns don't move while paused and lose exactly one hour per simulated hour at 1× and 4×. The same sequence of six abilities, including the random System Shock and Pandora Event, gave an identical world twice. On screen, each of the 24 can be chosen and is described by the button and tooltip.",
      "Full regression, every test from Steps 1–189 plus the three permanent tests: all pass on the first run, nothing needed fixing."
    ],
    verify: [
      "Press Play (F5), pick a starting country and open Systems. Go through the drop-down: hover Activate on each ability to see its costs, effect, requirements and why it can't be used yet.",
      "Easiest to try first: Entropy Pulse on a sector (needs Neural Expansion and 25% influence in that country), Emergency Reboot (needs Memory Redundancy) and Resonance Burst (needs Digital Echo). Raise Data in DEBUG Resources if needed."
    ],
    note: ""
  },
  {
    n: 190,
    date: "8 Dec 2026",
    title: "Centralized registry of modifiable gameplay statistics",
    changed: [
      "Phase 11 begins: make everything mathematically interconnected through one rules engine.",
      "New stat registry (data/rules/stat_registry.json): every number that a modifier can change is listed once, by id, the name systems use as a modifier target. There are 49 today: resources and limits, influence growth and spread, upkeep and research, Exposure, ability strength, and the world values (recovery, stability drain, sector decay, crisis growth). Each has a name, the system that reads it (or \"not read yet\") and a description.",
      "The Modifiers engine owns the registry and takes each stat's display name and its \"not active yet\" status from it. The old label and inactive lists in config/modifier_config.tres are removed, so there is one source.",
      "At start-up the engine collects every modifier in the game's data (upgrades, abilities, AI status effects, world events, world meters) and reports any that aim at a stat the registry doesn't list. Today none do: \"stat registry lists 49 modifiable statistics\"."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "new"
      ],
      [
        "scripts/simulation/stat_registry.gd",
        "new (StatRegistry)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (registry, names, unregistered report)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "labels and inactive list removed"
      ],
      [
        "config/modifier_config.tres",
        "labels and inactive list removed"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (AI status and world event id lists)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (names from the registry)"
      ]
    ],
    tests: [
      "New test_stat_registry, 13 checks, all pass. 49 stats load with no problems. Modifiers are collected from all five data sources, and every one aims at a registered stat. Every registered stat is either used or read by a system. Names and the 16 \"not active yet\" stats come from the registry. A broken fixture reports duplicate and invalid entries, and a registry missing stats reports the modifiers that use them, with their source.",
      "The research tree, tooltip, details panel, modifier, upkeep and ability tests all pass with the names now coming from the registry, as do the three permanent tests."
    ],
    verify: [
      "Open data/rules/stat_registry.json: one entry per modifiable statistic.",
      "Press Play (F5): the Output panel shows \"Modifiers: stat registry lists 49 modifiable statistics\". In AI Lab, upgrade effects show the same names as before, with \"(not active yet)\" where no system reads the stat yet.",
      "To see the check work: rename a stat id in the registry file and run again. A warning names each upgrade or ability whose modifier now aims at an unregistered stat. Then undo the rename."
    ],
    note: ""
  },
  {
    n: 191,
    date: "8 Dec 2026",
    title: "Upgrades register flat modifiers against named statistics",
    changed: [
      "The Modifiers engine has a registration API: a system registers a modifier on a named statistic from the stat registry, on behalf of a source (an upgrade's id), and can unregister everything from that source. Today it supports flat numerical modifiers, the A in V = clamp((B + A)(1 + M)Q, L, U).",
      "A registration aimed at a stat that isn't in the registry is refused and reported, as are invalid values (not a number, no source, count below 1).",
      "Upgrades now register their flat (\"add\") modifiers themselves whenever a level changes: bought, researched or devolved. A level-3 upgrade registers its value with count 3. A new game, or reloading the upgrade data, removes the registrations. The engine no longer reads flat values out of upgrade data, so it doesn't need to know how upgrades store them. Percent and multiplier effects still work as before.",
      "Nothing changes for the player: Memory Redundancy still gives +10 Max Integrity and Error Correction +0.2 Integrity recovery, with the same history entries. Positive AI upgrade effects still strengthen flat bonuses."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (register_flat, unregister_source, get_registered)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (registers flat modifiers on level changes)"
      ]
    ],
    tests: [
      "New test_flat_modifiers, 18 checks, all pass. Registering +15 on Max Compute gave 115, and with −5 ×2 it gave 105. Unregistered stats and invalid values were refused, and unregistering removed everything. Buying Memory Redundancy registered +10 on max_ai_integrity under its id: Max Integrity 110, with the purchase reason in the history. Devolving it removed the registration. A 3-level fixture registered count 3: (100 + 12) × 1.3 = 145.6. An upgrade aiming at a made-up stat was refused. A reload or a new game cleared the registrations.",
      "Every upgrade, research-tree, modifier, upkeep and devolve test, the Checkpoint 8 test, the Phase 10 ability tests and the three permanent tests pass with flat effects now registered by Upgrades."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy Memory Redundancy (Integrity tree). Max Integrity in the header goes to 110%, the same as before. Devolve it and it returns to 100%.",
      "Effects with flat values (Memory Redundancy, Error Correction, Null Signature, Resource Recycling) show and behave exactly as before."
    ],
    note: ""
  },
  {
    n: 192,
    date: "8 Dec 2026",
    title: "Upgrades register additive percentage modifiers",
    changed: [
      "The Modifiers engine can now register additive percentage modifiers on named statistics, the M in V = clamp((B + A)(1 + M)Q, L, U). Percentages on a stat add together across every source: +10% and +15% make +25%, not +26.5%. The total can't go below −100%. The same rules as flat modifiers apply: the stat must be in the registry, and invalid values are refused.",
      "Upgrades now register their percentage (\"percent\") effects themselves when a level changes, alongside their flat ones. The engine no longer reads flat or percentage values out of upgrade data.",
      "The Positive AI upgrade effects boost (Recursive Intelligence's +10%) is itself a registered percentage. The engine reads it from the registrations and still uses it to strengthen every other beneficial upgrade effect; drawbacks are not strengthened.",
      "Nothing changes for the player: every upgrade gives exactly the same numbers. Multiplier effects aren't registered yet; no upgrade uses them."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (register_percent; boost from registrations)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (registers percent modifiers)"
      ]
    ],
    tests: [
      "New test_percent_modifiers, 16 checks, all pass. +10% and +15% made 125. With a flat +20, (100 + 20) × 1.25 = 150. A −160% penalty stopped at −100%. Unregistered stats and invalid values were refused. Neural Expansion registered +20% (Max Compute 120), and Quantum Fabrication added +35% (155) plus its +15% Energy upkeep drawback. Recursive Intelligence's +10% boost was read from the registrations: 160.5, with the drawback left at ×1.15. Devolving it, or starting a new game, removed its registrations.",
      "Every upgrade, research-tree, modifier, upkeep, devolve and influence-growth test, the updated Step 191 test, the Phase 10 ability tests and the three permanent tests pass with percentages now registered by Upgrades."
    ],
    verify: [
      "Press Play (F5), pick a starting country, AI Lab: buy Neural Expansion. Max Compute in the header goes to 120, the same as before; with Quantum Fabrication too, 155.",
      "Every upgrade's percentage effects show and behave exactly as before."
    ],
    note: ""
  },
  {
    n: 193,
    date: "8 Dec 2026",
    title: "Special multiplicative modifiers",
    changed: [
      "The Modifiers engine can now register special multiplicative modifiers on named statistics, the Q in V = clamp((B + A)(1 + M)Q, L, U). Multipliers multiply each other: ×1.5 and ×2 make ×3, and a level-2 ×1.5 counts as ×1.5² = ×2.25.",
      "Because they compound, they are documented as special: for rare, late-game effects, with ordinary bonuses as percentages. The test shows the difference: five +20% percentages make ×2, but five ×1.2 multipliers make ×2.49.",
      "Same rules as flat and percentage modifiers: the stat must be in the registry, and invalid values are refused. ×0 is allowed and zeroes the stat; a negative factor would flip the sign and is refused.",
      "Upgrades now register their \"multiply\" effects too. The engine reads no numbers from upgrade data any more: every flat, percentage and multiplier effect of an owned upgrade arrives as a registration. Positive AI upgrade effects still strengthen beneficial multipliers (×1.5 becomes ×1.55, ×0.8 on a lower-is-better stat becomes ×0.78).",
      "Nothing changes for the player: no upgrade in the data uses a multiplier. The multipliers in abilities and world events (Resonance Burst, Hibernation, Deadlock…) still reach the engine through their timed effects, as before."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (register_multiplier)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (registers multiply modifiers)"
      ]
    ],
    tests: [
      "New test_multiplier_modifiers, 16 checks, all pass. ×1.5 and ×2 gave 300, and with a flat +20 and +25%, (100 + 20) × 1.25 × 3 = 450. Count 2 gave 225, and ×0 gave 0. Unregistered stats, negative factors, NaN and count 0 were refused. Five +20% made 200 while five ×1.2 made ×2.49. A fixture upgrade's multiply effects were registered as multipliers (150, then 225 at level 2), and the +10% boost made ×1.55² = 240.25 and research ×0.78². Devolving it, or starting a new game, removed everything.",
      "The Step 191 and 192 tests, every modifier, upgrade, research-tree, upkeep and devolve test, the Phase 10 ability tests and the three permanent tests pass."
    ],
    verify: [
      "Nothing to see in play yet: no upgrade uses a multiplier, and all upgrades and abilities behave exactly as before.",
      "To try one, give an upgrade in data/upgrades/upgrades.json an effect such as { \"target\": \"max_compute\", \"operation\": \"multiply\", \"value\": 1.5 }, buy it, and Max Compute is multiplied by 1.5. Then undo the edit."
    ],
    note: ""
  },
  {
    n: 194,
    date: "8 Dec 2026",
    title: "Configurable minimum and maximum for each statistic",
    changed: [
      "Every statistic in the stat registry now has a configurable min and max (data/rules/stat_registry.json), the L and U in V = clamp((B + A)(1 + M)Q, L, U). null means no limit on that side.",
      "The Modifiers engine keeps every value it gives out within those limits: get_value, the per-country get_value_for, previews, and the player's resource limits such as Max Compute. The Positive AI upgrade effects boost is limited the same way. No combination of upgrades, abilities and world events can push a stat out of range.",
      "Provisional limits (Phase 21 tunes them), chosen generously so nothing reaches them in normal play today: Max Compute 0–1000, Max Integrity 1–500, research time and upgrade cost ×0.1–×10 (research can never become instant), growth and Exposure multipliers 0–10, ability strength 0–5, the boost 0–100%, world rates 0–100. Every rate and decay has a minimum of 0, so a penalty can never turn into a hidden bonus (e.g. negative Integrity decay). The 16 stats no system reads yet: 0 to no limit.",
      "A min above its max is reported when the game starts and that stat's limits are ignored. Nothing changes for the player today."
    ],
    files: [
      [
        "data/rules/stat_registry.json",
        "min and max for all 49 stats"
      ],
      [
        "scripts/simulation/stat_registry.gd",
        "edited (limits, get_min, get_max, clamp_value)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (limit(); every value clamped)"
      ]
    ],
    tests: [
      "New test_stat_limits, 15 checks, all pass. All 49 stats have limits and none is inverted. Base values aren't affected. Thirty ×1.5 multipliers capped Max Compute at 1000. Research time ×0 stopped at 0.1. A −5 flat Integrity decay stopped at 0. A +400% boost stopped at 100% (×2), and ability strength ×9 at 5. Everything returned to normal once they were removed. Per-country values and previews are limited too, and unregistered names aren't. A data fixture showed limits read from data: an inverted pair reported and ignored, null and missing meaning no limit.",
      "Full regression (every test from Steps 1–194, with the Step 190 test updated for the new fields) and the three permanent tests: all pass."
    ],
    verify: [
      "Open data/rules/stat_registry.json: each statistic ends with \"min\" and \"max\".",
      "To see a limit work, lower Max Compute's max to 110 and buy Neural Expansion (+20%) in AI Lab: Max Compute stops at 110 instead of 120. Then undo the edit."
    ],
    note: ""
  },
  {
    n: 195,
    date: "8 Dec 2026",
    title: "Recalculate modifiers when an upgrade is purchased, removed or disabled",
    changed: [
      "Purchased and removed were already covered, and the test now proves each: buying an upgrade (instantly, or the moment its research finishes), devolving it, and a new game each make the Modifiers engine recalculate at once.",
      "New: upgrades can be disabled. Upgrades.set_disabled(id, true) switches off an owned upgrade's effects without removing it. It keeps its level, can still be devolved, and buying another level while it is disabled adds no effect. Its modifiers (flat, percentage, multiplier and unlocks) are unregistered and the engine recalculates at once. Enabling it registers them again, with every level counted. Stat changes are recorded as \"Disabled <name>\" / \"Enabled <name>\". Upkeep is still charged while disabled.",
      "New signal disabled_changed, and get_active_ids() (owned and not disabled); a new game clears every disabled mark. Nothing in the game disables upgrades yet; this is the support a later system can use."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (set_disabled, is_disabled, get_active_ids, disabled_changed)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (recalculates on disabled_changed; unlocks only from active upgrades)"
      ]
    ],
    tests: [
      "New test_recalculate, 16 checks, all pass. Purchase: one recalculation, Max Compute 120 and Integrity 110. Researched: nothing while researching, then 126 the moment it finished. Devolve: recalculated, back to 120. Disable: recalculated, both back to 100 while still owned at level 1, recorded as \"Disabled Alpha\". Repeated or not-owned disables were refused. Level 2 bought while disabled had no effect. Enable: 140 and 120 with both levels. An unlock counted only while enabled. Devolving a disabled upgrade cleared its mark, and a new game cleared all marks.",
      "All Phase 11 tests so far, every upgrade, devolve, research, upkeep, exclusion and modifier test, the research-tree and tooltip tests, and the three permanent tests pass."
    ],
    verify: [
      "In play nothing disables upgrades yet. Buying and devolving in AI Lab update Max Compute and Max Integrity in the header immediately, as before."
    ],
    note: ""
  },
  {
    n: 196,
    date: "8 Dec 2026",
    title: "Timed abilities register temporary modifiers",
    changed: [
      "The Modifiers engine can register temporary modifiers: flat, percentage or multiplier, on a named statistic, either for the whole world or for one country. They last until their timed effect removes them, and like every registration they must name a stat in the registry.",
      "Every timed effect now registers its modifiers when it starts and unregisters them when it ends: ability effects (Resonance Burst, Hibernation, Overclock, Collective Mind for its country…), AI status effects (Overheating) and world events (Market Panic, Brinkmanship…). Each uses its own source, e.g. ability:resonance_burst, ability:collective_mind:SOUTHASIA, ai_status:overheating, world_event:market_panic. So removing one (Memory Purge removing Overheating) never touches another (Overclock's boost).",
      "The engine no longer reads anything from the ability system: every modifier it combines, from upgrades or from timed effects, arrives as a registration. Temporary modifiers aren't strengthened by Positive AI upgrade effects, as before.",
      "Nothing changes for the player: every timed ability does exactly what it did."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (register_temporary; country registrations)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (timed effects register and unregister)"
      ]
    ],
    tests: [
      "New test_temporary_modifiers, 16 checks, all pass. Global and per-country temporary registrations counted where they should and vanished when unregistered. Unknown operations, unregistered stats and negative multipliers were refused. Resonance Burst registered ×2 on ai_growth for exactly 12 h, then unregistered. Collective Mind's modifiers applied only to its country. Overclock and Overheating registered separately, and removing Overheating left the boost. A world event registered its modifiers. A +50% upgrade boost didn't strengthen them. A new game removed them all.",
      "All Phase 10 ability tests, all Phase 11 tests so far, the influence spread, threshold, growth and determinism tests, and the three permanent tests pass."
    ],
    verify: [
      "Play as before: Resonance Burst still doubles growth for 12 h, Overclock still gives +30% strength with Overheating, Memory Purge still removes only Overheating."
    ],
    note: ""
  },
  {
    n: 197,
    date: "8 Dec 2026",
    title: "Temporary modifiers expire automatically",
    changed: [
      "A temporary modifier is now registered with its duration in simulated hours. The Modifiers engine counts every duration down by one each sim tick and removes the modifier by itself when it runs out. It then recalculates at once and announces it (temporary_expired); stat changes are recorded as \"Temporary effect expired\". Paused means no ticks and no countdown, and 1×, 2× and 4× count the same.",
      "A temporary modifier registered without a duration lasts until it is removed. Effects ended early (Memory Purge removing Overheating, a new game) still remove theirs at once.",
      "Ability effects, AI status effects and world events register their modifiers with their own duration and no longer remove them at the end: the engine does. Re-using an ability, or a world event starting again, restarts its modifiers' duration together with the effect.",
      "Nothing changes for the player: every timed effect lasts exactly as long as before."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (durations, expire_temporary, temporary_expired)"
      ],
      [
        "scripts/simulation/ability_manager.gd",
        "edited (registers with durations; restarts them)"
      ]
    ],
    tests: [
      "New test_temporary_expiry, 15 checks, all pass. Three test modifiers (3 h, 5 h, no duration) counted down each tick. Each expired on its own hour (181 → 151 → 101) with the reason recorded and an announcement. The one without a duration stayed until removed, and a paused clock counted nothing. Resonance Burst registered with 12 h; using it again restarted both timers. It was removed by the engine in the same tick its effect ended. Overclock and Overheating each expired at 12 h and Signal Storm at 24 h, leaving nothing temporary behind.",
      "All Phase 11 tests so far, the Phase 10 ability tests, the tick, sim-tick and determinism tests, and the three permanent tests pass."
    ],
    verify: [
      "Play as before: Resonance Burst's ×2 growth ends after 12 simulated hours, and Overclock's +30% and Overheating after 12 (in simulated hours, not frames)."
    ],
    note: ""
  },
  {
    n: 198,
    date: "8 Dec 2026",
    title: "Conditional modifiers triggered by resource thresholds",
    changed: [
      "Any flat, percentage or multiplier modifier can now carry a condition on one of the player's resources or limits, written in data next to it. Examples: {\"resource\": \"exposure\", \"at_least\": 50} (while Exposure ≥ 50%), {\"resource\": \"ai_integrity\", \"below\": 25}, or a range with both.",
      "Conditions are checked whenever a resource changes (new Player.resource_changed signal). When one crosses its threshold, the Modifiers engine switches the modifier on or off at once, recalculates, records the change (\"Condition met: Exposure ≥ 50%\" / \"Condition ended: …\") and announces it (condition_changed). A modifier whose effect undoes its own condition settles instead of flipping forever.",
      "Upgrades can use conditions in their data: the condition is checked when the data loads (unknown resource, no threshold, impossible range, unknown key), and AI Lab shows it with the effect, e.g. \"+50% Passive Data generation while Exposure < 30%\". New ModifierCondition helper (validate, check, describe).",
      "No upgrade in the game uses a condition yet, so nothing changes for the player."
    ],
    files: [
      [
        "scripts/simulation/modifier_condition.gd",
        "new (ModifierCondition)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (conditions on registrations; re-checked on resource changes)"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (resource_changed signal)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (passes conditions)"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "edited (validates conditions)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (shows conditions)"
      ]
    ],
    tests: [
      "New test_conditional_modifiers, 21 checks, all pass. Conditions were validated and described. +50 Max Compute while Exposure ≥ 50 stayed off at 49 and switched on at 50 (150, recorded as \"Condition met: Exposure ≥ 50%\", announced once). Further rises changed nothing, and dropping to 30 switched it off. AI growth ×0.5 while Integrity < 25 applied at 20 and not at 25. A self-cancelling condition settled. An upgrade's conditional +50% passive Data applied below 30% Exposure and stopped at 30, and its AI Lab text shows the condition. An invalid upgrade condition was reported, and a new game cleared everything.",
      "Full regression (every test from Steps 1–198) and the three permanent tests: all pass. It caught one older test to update: the Checkpoint 3 list of scripts allowed to act on the simulation tick now includes the modifier engine, which counts down temporary modifiers since Step 197."
    ],
    verify: [
      "Nothing in the game uses a condition yet. To try one, add \"condition\": {\"resource\": \"exposure\", \"below\": 30} to an upgrade effect in data/upgrades/upgrades.json. AI Lab then shows \"… while Exposure < 30%\", and the effect switches off when DEBUG Resources raises Exposure to 30. Then undo the edit."
    ],
    note: ""
  },
  {
    n: 199,
    date: "8 Dec 2026",
    title: "Debug inspector listing every active modifier and its source",
    changed: [
      "New DEBUG Modifiers button in the header, next to the title, opens the modifier inspector panel; click it again to close it.",
      "For every statistic that has a modifier, a heading row gives its name and id, the combined flat (A), percentage (M) and multiplier (Q) of V = clamp((B + A)(1 + M)Q, L, U), and its limits. The sums are world-wide; per-country modifiers are listed under it with their country.",
      "Below each heading, one row per modifier: its value as it counts now (after the Positive AI upgrade effects boost), how many times it counts, and its source by name (Upgrade: Neural Expansion, Ability: Resonance Burst, AI status: Overheating, World event: Market Panic). It also shows the country, the hours left on a temporary modifier, and any condition. A conditional modifier whose condition isn't met is greyed and marked \"(not met)\" and isn't counted in the sums. Unlocks are listed too.",
      "The list updates whenever the modifiers change or simulated time passes. New Modifiers.get_inspection() gives the same information to any tool."
    ],
    files: [
      [
        "scripts/ui/debug_modifier_inspector.gd",
        "new"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (get_inspection)"
      ],
      [
        "scenes/main.tscn",
        "DebugModifiersButton, DebugModifierInspector"
      ]
    ],
    tests: [
      "New test_modifier_inspector, 16 checks, all pass. The button opens and closes the panel, which shows \"No active modifiers.\" at first. After four upgrades, Resonance Burst, Collective Mind, Market Panic and a conditional test modifier: every registration appeared exactly once. Max Compute's heading read A +0, M +60.5%, Q ×1, [0–1000] above its two boosted upgrade rows. The timed rows showed hours left, which counted down (12 → 9 h). Collective Mind's rows named South Asia. The unmet condition was marked and left out of the sum, then switched on when Exposure reached 95. The panel fits on screen, and the button clears the title and tick display at 1920×1080 and 1280×720.",
      "All Phase 11 tests, the header, clock, pause, speed, tick-display, debug-resources, global-stability and Checkpoint 3–4 tests, and the three permanent tests pass."
    ],
    verify: [
      "Press Play (F5), pick a starting country, click DEBUG Modifiers in the header. Buy an upgrade in AI Lab or use an ability: it appears in the list with its source; timed ones count down as the hours pass."
    ],
    note: ""
  }
]);
