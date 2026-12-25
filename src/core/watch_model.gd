class_name WatchModel
extends RefCounted
## Вахта: раз в игровые сутки, с заката до следующего заката. Пропуск ничего не отнимает.


## Номер текущей вахты. До первого заката вахты ещё нет: -1.
static func number(clock: DayClock) -> int:
	return clock.day_index if clock.phase() in ["dusk", "night"] else clock.day_index - 1


static func ready(state: GameState, clock: DayClock) -> bool:
	var n: int = number(clock)
	return n >= 0 and n != state.watch_day


## Засчитывает вахту и говорит, что за неё положено.
static func stand(state: GameState, clock: DayClock, cfg: Dictionary, times: int = 1) -> Dictionary:
	if not ready(state, clock):
		return {}
	state.watch_day = number(clock)
	state.watches += 1
	var coins: int = int(cfg["coins"]) * times
	state.coins += coins
	state.bump("coins", coins)
	return {"coins": coins}
