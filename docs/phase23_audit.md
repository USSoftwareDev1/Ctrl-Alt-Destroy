# Phase 23 — presentation audit and production plan

Evaluation of the interface as of commit 199cf37, measured against the Phase 23
Visual Excellence directive. Screens reviewed: main menu, new campaign, World,
AI Lab, Systems, Intel, decision dialog, terminal.

## Where the current presentation falls short

### Whole application
- **Generic styling.** Flat dark rectangles with 4 px rounded corners and grey
  borders. Every button looks the same, so there is no sense of a designed
  system. It reads as a default toolkit, not a product.
- **Typography.** Segoe UI and Consolas system fonts, three weights, no display
  face. There is no hierarchy beyond size, and numbers are not set apart from
  labels.
- **Single accent.** The same green is used for state, decoration, text and
  terminal. Warning and critical states rely on colour alone.
- **No depth, texture or atmosphere.** Flat fills everywhere; no backdrop, no
  sense of being inside a machine.
- **No motion.** Screens cut instantly; counters jump; nothing acknowledges
  input except a colour change.
- **Debug information in normal play.** "DEBUG Modifiers", "DEBUG ticks since
  start" and "DEBUG Resources" sit in the header next to real controls.
- **Identity.** The game is CTRL - ALT - DESTROY, but the only title anywhere is
  "EXTINCTION OS" in plain text. There is no boot, logo or first impression.

### Workstation shell
- **Resource bar.** Plain label/value text with no icons, rates or emphasis.
  Values snap instead of animating.
- **Navigation.** Four huge flat buttons filling the bottom row: a lot of space
  for little information.
- **Right panel.** "No country selected" leaves about 300 px of empty space for
  most of a session.
- **Terminal.** A raw log: every line has the same weight, the tags are
  coloured words, there is no priority, filter or grouping, and lines wrap
  awkwardly.
- **Decision dialog.** No backdrop or frame. It floats over busy content, and on
  the Intel screen its text collides with the report beneath, making both
  unreadable.

### World map (should be the centerpiece)
- Muddy flat fills (olive and brown), no ocean treatment and an invisible grid.
  It looks like a static illustration.
- Hover and selection are subtle fills only; regional events have no visual
  presence.
- The overlay switcher is a row of default buttons plus a dropdown.

### AI Lab (research)
- The hexagon concept is good, but the text is tiny, locked nodes are nearly
  invisible, there are no icons, all tiers look equally important, and large
  areas are empty.
- Tabs are plain text buttons. Synergies and anti-synergies have no treatment
  in the tree itself.

### Systems
- Twelve identical full-width green bars with oversized headings. The data has
  no visual hierarchy.
- The ability launcher is a dropdown and a button buried in the bottom-left
  corner.

### Intel
- A wall of monospace text (the opposition report) with thin meters beside it.
- Hard to scan, and no data visualization.

### Main menu and new campaign
- Plain title, four default buttons in an empty void.
- Archetype icons are cartoon placeholders (a ghost, a star) in mismatched
  styles. Difficulty buttons are plain.

## Production plan (related batches)

| Batch | Scope | Steps |
|---|---|---|
| 1 | Design system (tokens, fonts, theme, shaders), CTRL - ALT - DESTROY title, boot sequence and skip, main menu, CRT scanlines, text glow | 432–435, 451 |
| 2 | Workstation shell: header, resource bar with animated counters, navigation, screen transitions, debug tools moved behind a developer toggle, modal dialogs, notification queue with priorities and filter, AI transmission identity, keyboard shortcuts | 436, 437, 439–442 |
| 3 | World map centerpiece: ocean and grid shader, glowing borders, hover and selection treatments, overlay switcher and legend, event pulses, colour-blind palette, escalation | 438, 447 |
| 4 | Research interface: node redesign (states, tier prestige, vector icons), connections, synergy and anti-synergy treatment, purchase animation, search | 443 |
| 5 | Systems and Intel redesign: data visualization, tooltips on every number, campaign statistics history graphs, glossary | 444–446 |
| 6 | Settings and accessibility: settings menu, text size, reduced motion, atmosphere toggles, Continue/Load/Settings/Exit, abandon-campaign confirmation, cinematic escalation, AI presence | 448–452 |
| 7 | Detail pass against the checklist at 1280×720 and 1920×1080, full regression, screenshots | — |

Principles: presentation never touches simulation state; all styling comes from
`UiTokens` and the generated theme; motion uses shared timing (fast 0.12 s,
standard 0.22 s, slow 0.45 s, ease-out cubic) and respects reduced motion;
icons are vector-drawn with one stroke weight for consistency.
