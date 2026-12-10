extends Resource
## Editable settings for upgrade effect targets (the "target" of a modifier in
## data/upgrades/upgrades.json). The values live in
## res://config/modifier_config.tres.
##
## Targets the game applies today:
##   max_compute        maximum Compute (player resource limit)
##   max_ai_integrity   maximum AI Integrity (player resource limit)
##   integrity_recovery AI Integrity regained per simulated hour (add)
##   exposure_decay     Exposure lost per simulated hour (add)
##   upgrade_cost       multiplier on every upgrade's price
##   refund_percent     devolution refund share (base: refund_percent in upgrade_config)
##   energy_consumption multiplier on Energy used (today: Energy upkeep)
##   research_efficiency divides research durations (+25% = ÷1.25)
##   exposure_gain      multiplier on every rise in Exposure (today: Exposure upkeep and abilities)
##   ability_exposure   multiplier on Exposure from using abilities
##   passive_exposure_gain  multiplier on passive Exposure rises (today: Exposure upkeep)
## An "unlock" modifier unlocks its target (e.g. an ability); Modifiers.is_unlocked().
##   passive_data       multiplier on both hourly Data incomes (base 1)
##   research_time      multiplier on research durations (base 1)
##   ai_growth          multiplier on AI influence growth and spread (base 1)
##   influence_growth   multiplier on influence growth inside the starting country
##   propagation        multiplier on influence spread between countries
##   influence_data     multiplier on the Data earned from global influence
##   upkeep_<resource>  multiplier on that resource's upkeep, e.g. upkeep_energy
##   positive_effects   strengthens every beneficial effect of other upgrades
##                      (percent; +10 makes +20% into +22%)
## Display names, and which targets no system reads yet ("not active yet"),
## live in the stat registry (data/rules/stat_registry.json).

## Targets where a higher value is worse for the player, the AI (so raising
## them is a drawback, lowering them a benefit). The one central place that
## says what a statistic means: Modifiers.is_beneficial reads it for every
## benefit/drawback display (choice dialogs, tooltips, descriptions) and for
## which upgrade effects the positive_effects boost strengthens (only player
## upgrades are boostable). Audited after Step 300: upkeep, ability cost, world
## Exposure, malfunctions, the opposition's capabilities (trace rate, research
## speed, unity, recovery efficiency, budget, adaptation, resistance,
## amplification) and the world's recovery (general, world, country, crisis
## pressure fall, offline resilience) were added; no player upgrade targets
## them, so no gameplay value changed.
@export var lower_is_better: PackedStringArray = [
	"research_time", "ability_upkeep", "integrity_decay", "awareness_growth", "influence_decay", "alert_growth", "counter_ai_debuff_duration", "upgrade_instability", "exposure_gain", "passive_exposure_gain", "ability_exposure", "upgrade_cost", "energy_consumption", "ability_cooldown", "ai_instability", "spread_threshold",
	"upkeep_data", "upkeep_compute", "upkeep_energy", "upkeep_ai_integrity", "upkeep_exposure",
	"upkeep", "ability_cost", "exposure_per_hour", "malfunction_chance", "trace_rate", "opposition_research_speed", "coalition_unity", "recovery_efficiency", "offline_resilience", "defense_budget_income", "adaptation", "general_recovery", "world_recovery", "country_recovery", "opposition_resistance", "opposition_tech_amplification", "crisis_pressure_fall",
]
## The target whose percent strengthens other upgrades' beneficial effects.
@export var boost_target: String = "positive_effects"
