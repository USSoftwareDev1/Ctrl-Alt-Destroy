extends Resource
## Editable initial values for the player's stolen AI: every new PlayerState
## starts with these. The values live in res://config/player_config.tres; the
## defaults below are used only if that file is missing.

## Spendable research and upgrade currency at the start (0 or more).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_data: float = 100.0
## Capacity for active AI abilities at the start (0 or more).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_compute: float = 100.0
## Maximum Compute at the start: Compute can never go above this limit.
## Upgrades can raise it (e.g. Neural Expansion adds 20%).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_max_compute: float = 100.0
## Energy available to sustain the AI at the start (0 or more).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_energy: float = 100.0
## Operational health of the AI at the start (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_ai_integrity: float = 100.0
## Maximum AI Integrity at the start: Integrity can never go above it.
## Upgrades can raise it (e.g. Memory Redundancy adds 10).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_max_ai_integrity: float = 100.0
## Visibility of the player's activity at the start (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_exposure: float = 0.0

@export_group("AI characteristics")
## (Phase 16, Step 325) The AI's characteristics at the start (0–100 each).
## How independently the AI behaves.
@export_range(0.0, 100.0, 0.1) var start_autonomy: float = 0.0
## Likelihood of unexpected fictional effects.
@export_range(0.0, 100.0, 0.1) var start_volatility: float = 0.0
## Willingness to keep following the player's commands.
@export_range(0.0, 100.0, 0.1) var start_loyalty: float = 100.0

@export_group("Volatility from low AI Integrity")
## (Step 328) A recoverable operational condition, kept separate from every
## other source of Volatility. Below this AI Integrity (percent of its current
## effective maximum) the Integrity-driven Volatility target rises in
## proportion: 0 at the threshold, volatility_integrity_max at 0%.
@export_range(0.0, 100.0, 0.1) var volatility_integrity_threshold: float = 50.0
## Integrity-driven Volatility target at 0% AI Integrity.
@export_range(0.0, 100.0, 0.1) var volatility_integrity_max: float = 50.0
## Most the Integrity-driven part can rise in one simulated hour.
@export_range(0.0, 100.0, 0.01) var volatility_rise_per_hour: float = 0.5
## Most it can fall in one simulated hour (slower, so restoring Integrity
## doesn't instantly erase the effects of prolonged instability).
@export_range(0.0, 100.0, 0.01) var volatility_fall_per_hour: float = 0.25

@export_group("AI malfunctions")
## (Step 329) Chance of a fictional AI malfunction each simulated hour at
## Volatility 100 (0–1): the hourly chance is Volatility ÷ 100 × this, then
## × the malfunction_chance modifier (e.g. ×1.5 with Low Integrity +
## Synthetic Consciousness), kept within 0–100%.
@export_range(0.0, 1.0, 0.001) var malfunction_chance_at_full_volatility: float = 0.02
## Simulated hours after a malfunction before another can occur (the
## cooldown starts only when one occurs).
@export_range(0, 1000, 1) var malfunction_cooldown_hours: int = 24

@export_group("Starting country")
## AI influence given to the country the player chooses to start in.
@export_range(0.0, 100.0, 0.1) var starting_influence: float = 5.0
## Base AI influence added to the starting country every simulated hour once
## the game has begun (it stops at 100). The actual amount is
##   base × growth modifier × (1 − security_resistance × security / 100)
## so a more secure country grows more slowly.
@export_range(0.0, 100.0, 0.01) var starting_influence_per_hour: float = 0.25
## Multiplies the influence growth rate (1 = normal, 2 = twice as fast,
## 0.5 = half as fast, 0 = no growth).
@export_range(0.0, 10.0, 0.01, "or_greater") var influence_growth_modifier: float = 1.0
## How strongly a country's Security slows influence growth (0–1). With the
## default 0.75, growth at 100 Security is a quarter of growth at 0 Security;
## 0 ignores Security, 1 stops growth completely at 100 Security.
@export_range(0.0, 1.0, 0.01) var security_resistance: float = 0.75
## AI Integrity lost every simulated hour before modifiers (0 = none). The
## "integrity_decay" modifier changes it (e.g. Overclock's Overheating adds
## to it; Recursive Intelligence's +10% raises it).
@export_range(0.0, 100.0, 0.01, "or_greater") var integrity_decay_per_hour: float = 0.0
## Diminishing returns (growth model G = R × B × (1 − I/100)): growth and
## spread into a country are multiplied by (1 − its current influence ÷ 100),
## so gains slow down as a country approaches complete control.
@export var diminishing_returns: bool = true
## With diminishing returns, influence only creeps towards 100; once a gain
## would take a country to this level or above, it is set to exactly 100.
@export_range(90.0, 100.0, 0.01) var full_influence_snap: float = 99.95

@export_group("Spread")
## AI influence a country needs before it starts generating influence in the
## countries it is linked to (connectivity graph).
@export_range(0.0, 100.0, 0.1) var spread_threshold: float = 20.0
## Base influence a fully influenced country (100) generates per simulated hour
## in a linked country over a link of strength 1. The actual amount is
##   spread_per_hour × link strength × (source influence ÷ 100)
##   × (1 − security_resistance × target Security ÷ 100)
@export_range(0.0, 100.0, 0.01) var spread_per_hour: float = 0.25

@export_group("Income")
## Data points added every simulated hour.
@export var data_per_hour: float = 1.0
## Extra Data per simulated hour for each point of global AI influence
## (the population-weighted average of every country's influence, 0–100).
## With 0.05: 10% global influence adds 0.5 Data per hour, 100% adds 5.
@export_range(0.0, 10.0, 0.001, "or_greater") var data_per_influence_point: float = 0.05

@export_group("Regeneration")
## Compute regained every simulated hour, up to Max Compute (Phase 21 audit,
## bug B1: Compute never came back once spent). Changed by the
## "compute_regen" statistic (e.g. Virtual Foundry +25%). Provisional.
@export_range(0.0, 100.0, 0.01, "or_greater") var compute_regen_per_hour: float = 4.0
## Energy regained every simulated hour, changed by the "energy_regen"
## statistic (e.g. Infinity Engine +50%). Provisional.
@export_range(0.0, 100.0, 0.01, "or_greater") var energy_regen_per_hour: float = 2.0
## Regeneration stops at this much Energy (Energy has no maximum; gains from
## abilities and events can still go above it). Some abilities cost up to 150.
@export_range(0.0, 10000.0, 1.0, "or_greater") var energy_regen_limit: float = 200.0
## Exposure lost every simulated hour without any upgrade (Phase 21 audit:
## Exposure never fell unless Null Signature was owned, so every playstyle
## that skipped it was traced). The "exposure_decay" statistic adds to it
## (Null Signature +0.15). Provisional.
@export_range(0.0, 10.0, 0.01, "or_greater") var exposure_decay_per_hour: float = 0.1

@export_group("History")
## Most resource changes kept in the history log; older ones are dropped
## (0 = keep everything).
@export_range(0, 100000, 1) var history_limit: int = 1000
## Also print each logged change to Godot's Output panel.
@export var print_history: bool = true
