class_name Clock
extends RefCounted
## The only place that reads the system clock and time zone. Day rollovers, idle timing and
## summon history all go through it, so they always agree on "now" and on the local offset.

const SECONDS_PER_DAY := 86400


## Unix seconds.
static func now() -> int:
	return int(Time.get_unix_time_from_system())


## The local UTC offset in seconds.
static func utc_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


## The local day number. Rolls over at local midnight.
static func today() -> int:
	return floori(float(now() + utc_offset()) / SECONDS_PER_DAY)


## Seconds until the next local midnight.
static func seconds_to_midnight() -> int:
	return SECONDS_PER_DAY - (now() + utc_offset()) % SECONDS_PER_DAY
