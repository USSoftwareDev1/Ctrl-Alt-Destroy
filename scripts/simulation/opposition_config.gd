extends Resource
## Editable starting values for the opposition (the fictional world
## coalition): every new OppositionState starts with these. The values live in
## res://config/opposition_config.tres; the defaults below are used only if
## that file is missing. All are provisional balancing values (Phase 21).

## How seriously the fictional world perceives the threat (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_awareness: float = 0.0
## Progress toward neutralizing the player (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_trace_progress: float = 0.0
## Opposition research currency (0 or more, no upper limit).
@export_range(0.0, 1000.0, 0.1, "or_greater") var start_defense_budget: float = 50.0
## Completion of the current technology (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_research_progress: float = 0.0
## Effectiveness of international cooperation (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_coalition_unity: float = 50.0
## Ability to suppress fictional influence (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_containment_strength: float = 10.0
## Resistance to repeatedly used abilities (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_adaptation: float = 0.0
## Ability to restore affected sectors (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_recovery_efficiency: float = 50.0
## Ability to weaken the stolen AI (percent, 0–100).
@export_range(0.0, 100.0, 0.1) var start_counter_ai_strength: float = 0.0
## Current level of global emergency: a whole-number stage from 0 (calm) to
## max_alert_stage.
@export_range(0, 10, 1) var start_alert_stage: int = 0
## Highest alert stage.
@export_range(1, 10, 1) var max_alert_stage: int = 5

@export_group("Awareness")
## Awareness gained every simulated hour for each point of the player's
## Exposure (percent): gain = Exposure × this × the "awareness_growth"
## modifier. With 0.002, 50% Exposure adds 0.1 awareness per hour, so the
## world becomes fully aware after about 42 simulated days at that Exposure.
@export_range(0.0, 1.0, 0.0001, "or_greater") var awareness_per_exposure_point: float = 0.002

@export_group("Trace")
## Government awareness (percent) the opposition must exceed before trace
## progress begins to rise. At or below it, trace progress doesn't move.
@export_range(0.0, 100.0, 0.1) var trace_awareness_threshold: float = 25.0
## Base rate of trace progress: points gained every simulated hour while
## awareness is above the threshold, before anything changes it. With 0.05, a
## full trace takes 2,000 hours (about 83 days).
@export_range(0.0, 100.0, 0.001, "or_greater") var trace_base_rate: float = 0.05

@export_group("Defense budget")
## Defense Budget the opposition receives at the start of every simulated day
## (each new day on the clock), before the current alert stage's budget
## multiplier (data/opposition/alert_stages.json) is applied.
@export_range(0.0, 1000.0, 0.1, "or_greater") var defense_budget_per_day: float = 10.0

@export_group("Alert stages")
## Hysteresis buffer, in awareness points: an alert stage is reached at its
## threshold (data/opposition/alert_stages.json), but only lost once
## awareness falls this far below it (stage 1 at 20%: reached at 20%, lost
## below 15% with 5). Stops the stage bouncing back and forth when awareness
## hovers around a threshold. 0 = no buffer.
@export_range(0.0, 100.0, 0.1) var alert_stage_hysteresis: float = 5.0

@export_group("Research")
## Minimum research delay: after the opposition purchases a technology it
## must wait at least this many simulated hours before it can purchase
## another (24 = at most one a day). 0 = no delay.
@export_range(0, 1000, 1, "or_greater") var min_research_delay_hours: int = 24

@export_group("Recovery")
## Recovery efficiency at which sector recovery is normal (×1): every sector's
## recovery is multiplied by the opposition's recovery efficiency ÷ this (50 at
## the start → ×1; +20% from Restoration Initiative → 60 → ×1.2).
@export_range(1.0, 100.0, 0.1) var recovery_efficiency_reference: float = 50.0
