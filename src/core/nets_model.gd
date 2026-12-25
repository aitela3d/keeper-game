class_name NetsModel
extends RefCounted
## Сети ловят по настоящим часам, в том числе пока игра закрыта. Не дольше 12 часов. Часы, переведённые назад, дают ноль.


## Сколько рыбы набралось к моменту now.
static func count(since: float, now: float, per_hour: float, cap_hours: float) -> int:
	if per_hour <= 0.0 or since <= 0.0 or now <= since:
		return 0
	return int(floorf(minf(now - since, cap_hours * 3600.0) / 3600.0 * per_hour + 0.0001))


## От какого момента считать дальше, когда рыбу забрали: недоловленный остаток не пропадает.
static func after(since: float, now: float, per_hour: float, cap_hours: float) -> float:
	if per_hour <= 0.0 or since <= 0.0 or now <= since or now - since >= cap_hours * 3600.0:
		return now
	return now - fmod(now - since, 3600.0 / per_hour)
