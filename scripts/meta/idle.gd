class_name Idle
extends RefCounted
## The idle cache: Gold and XP potions pile up while the player is away, up to a cap, and are
## collected on the Hub. Rates grow with cleared stages. Pure: the caller passes the clock.

## Shorter than this and the cache counts as empty, so a claim button never pays 0 of everything.
const MIN_SECONDS := 60


## Starts the cache for a save that has never had one. Returns true if the save changed.
static func sync(save: PlayerSave, now: int) -> bool:
	if save.idle_since != 0 and save.idle_since <= now:
		return false
	# A clock that moved backwards restarts the cache instead of freezing it for days.
	save.idle_since = now
	return true


static func gold_per_hour(save: PlayerSave, balance: BalanceData) -> int:
	return balance.idle_gold_base + balance.idle_gold_per_stage * save.cleared.size()


@warning_ignore("integer_division")
static func potions_per_hour(save: PlayerSave, balance: BalanceData) -> int:
	return balance.idle_potions_base + save.cleared.size() / maxi(balance.idle_stages_per_potion, 1)


## Seconds the cache has been filling, capped.
static func seconds(save: PlayerSave, balance: BalanceData, now: int) -> int:
	if save.idle_since == 0:
		return 0
	return clampi(now - save.idle_since, 0, balance.idle_cap_hours * 3600)


static func is_full(save: PlayerSave, balance: BalanceData, now: int) -> bool:
	return seconds(save, balance, now) >= balance.idle_cap_hours * 3600


## What a claim would pay now: {"gold", "xp_potions", "seconds"}. Empty under MIN_SECONDS.
@warning_ignore("integer_division")
static func pending(save: PlayerSave, balance: BalanceData, now: int) -> Dictionary:
	var elapsed := seconds(save, balance, now)
	if elapsed < MIN_SECONDS:
		return {"gold": 0, "xp_potions": 0, "seconds": elapsed}
	return {
		"gold": gold_per_hour(save, balance) * elapsed / 3600,
		"xp_potions": potions_per_hour(save, balance) * elapsed / 3600,
		"seconds": elapsed,
	}


static func can_claim(save: PlayerSave, balance: BalanceData, now: int) -> bool:
	var reward := pending(save, balance, now)
	return reward.gold > 0 or reward.xp_potions > 0


## Pays the cache and restarts it. Returns what was paid, empty if there was nothing to claim.
static func claim(save: PlayerSave, balance: BalanceData, now: int) -> Dictionary:
	if not can_claim(save, balance, now):
		return {}
	var reward := pending(save, balance, now)
	save.gold += reward.gold
	save.xp_potions += reward.xp_potions
	save.idle_since = now
	return reward


## "2h 15m" style duration.
@warning_ignore("integer_division")
static func format_duration(total: int) -> String:
	var hours := total / 3600
	var minutes := total % 3600 / 60
	return "%dh %02dm" % [hours, minutes] if hours > 0 else "%dm" % minutes
