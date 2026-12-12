extends Resource
## Editable settings for the global stability and crisis engine (Phase 14).
## The values live in res://config/crisis_config.tres; the defaults below are
## used only if that file is missing. All are provisional balancing values
## (Phase 21).

## Crisis Pressure (0–100) every country starts a new world with.
@export_range(0.0, 100.0, 0.1) var start_crisis_pressure: float = 0.0

## Target Crisis Pressure from the sectors (Step 273): every point of missing
## combined sector condition (100 − the country's infrastructure health, the
## weighted average of its sectors' Health; a disabled sector counts as 0)
## adds this much target pressure, within 0–100. With 1: sectors averaging 60
## Health → target 40; with 2 → 80.
@export_range(0.0, 10.0, 0.01) var sector_pressure_scale: float = 1.0

## How fast a country's Crisis Pressure moves toward its target each simulated
## hour (Step 274): at most this many points up while it is below the target,
## at most this many down while it is above. Pressure builds and recedes
## gradually: it never jumps, and it stops exactly at the target.
@export_range(0.0, 100.0, 0.01) var pressure_rise_per_hour: float = 2.0
@export_range(0.0, 100.0, 0.01) var pressure_fall_per_hour: float = 1.0

## Stability under sustained crisis (Step 276): once a country's Crisis
## Pressure has stayed at or above stability_loss_threshold for
## stability_loss_sustain_hours simulated hours in a row, it loses stability
## every hour: stability_loss_per_hour_at_max × (pressure − threshold) ÷
## (100 − threshold), i.e. nothing at the threshold, the full amount at 100
## (with 20 / 1.0: pressure 60 → 0.5 an hour). Falling below the threshold
## resets the count. It goes through WorldState.apply_stability_loss with every
## other loss, so the stability-loss multiplier applies once.
@export_range(0.0, 100.0, 0.1) var stability_loss_threshold: float = 20.0
@export_range(0, 1000, 1) var stability_loss_sustain_hours: int = 24
@export_range(0.0, 100.0, 0.01) var stability_loss_per_hour_at_max: float = 1.0

## Stability recovery (Step 277): while a country's Crisis Pressure is below
## stability_recovery_threshold, its stability climbs back toward its own
## starting stability (never above it) by up to stability_recovery_per_hour an
## hour, scaled by how far below the threshold the pressure is: the full amount
## at 0, nothing at the threshold (with 20 / 0.5: pressure 10 → 0.25 an hour).
## The general recovery multiplier (Global Recovery Protocol) applies once; the
## stability-loss multiplier never reduces it.
@export_range(0.0, 100.0, 0.1) var stability_recovery_threshold: float = 20.0
@export_range(0.0, 100.0, 0.01) var stability_recovery_per_hour: float = 0.5

## Global collapse percentage (Step 281). Each country gets a collapse score
## (0–100): collapse_instability_weight × its instability (100 − stability) +
## collapse_pressure_weight × its Crisis Pressure (the weights are used in
## proportion, so 0.5 / 0.5 is an even blend); a country in the Collapsed
## state counts as collapsed_country_score. Global collapse = the
## population-weighted average of every country's score.
@export_range(0.0, 10.0, 0.01) var collapse_instability_weight: float = 0.5
@export_range(0.0, 10.0, 0.01) var collapse_pressure_weight: float = 0.5
@export_range(0.0, 100.0, 0.1) var collapsed_country_score: float = 100.0

## Permanent collapse (Step 282): simulated hours in a row a country must stay
## in the Collapsed stage before it is considered permanently collapsed. Leaving
## Collapsed before then resets the count (it was a temporary collapse).
@export_range(1, 10000, 1) var permanent_collapse_hours: int = 72

## Regional recovery (Step 283). PROVISIONAL values, to be balanced in Phase 21
## together with Emergency Reserves, Restoration Initiative, Global Recovery
## Protocol and Offline Resilience. A temporarily Collapsed country (never a
## permanently collapsed one) that has gone recovery_quiet_hours without new
## sector damage becomes Recovering: a status alongside its crisis stage, not a
## stage of its own. While Recovering its sectors heal recovery_sector_bonus %
## faster (country_recovery) and its Crisis Pressure falls
## recovery_pressure_fall_bonus % faster (crisis_pressure_fall), through the
## modifier manager. It ends when its Crisis Pressure drops below
## recovery_end_pressure, when it takes new sector damage, or if it collapses
## permanently.
@export_range(1, 1000, 1) var recovery_quiet_hours: int = 12
@export_range(0.0, 1000.0, 0.1) var recovery_sector_bonus: float = 50.0
@export_range(0.0, 1000.0, 0.1) var recovery_pressure_fall_bonus: float = 100.0
@export_range(0.0, 100.0, 0.1) var recovery_end_pressure: float = 40.0

## Influence pressure on infrastructure (Phase 21 audit, collapse options A + B).
## PROVISIONAL values. The AI's influence over a country now wears down its
## infrastructure, so spreading the AI drives collapse, not only abilities.
## A. Erosion: every hour, each sector of a country whose AI influence is above
## influence_erosion_threshold loses influence_erosion_per_hour_at_full ×
## (influence − threshold) ÷ (100 − threshold) Health: nothing at the
## threshold, the full amount at 100 influence. It is a negative effect, so the
## sector's Resilience and the country's incoming-damage factor weaken it.
## B. Recovery slowdown: every sector's recovery rate is multiplied by
## 1 − influence_recovery_slowdown × influence ÷ 100 (with 0.5: −50% at 100
## influence, −25% at 50). 0 turns either one off.
@export_range(0.0, 100.0, 0.1) var influence_erosion_threshold: float = 25.0
@export_range(0.0, 10.0, 0.01) var influence_erosion_per_hour_at_full: float = 0.6
@export_range(0.0, 1.0, 0.01) var influence_recovery_slowdown: float = 0.5

## Terminal notifications (Step 284): post one when a country enters or leaves
## a crisis stage. Entering and leaving Collapsed keep their own wording.
@export var notify_stage_changes: bool = true
