extends Attack

func default_name() -> String:
	return "煌めきの乱舞"

func default_is_ultimate() -> bool:
	return true

func flare_cost(card: Card, board: Board) -> int:
	return 2

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [3]

func unavoidable(card, board) -> bool:
	return true

func aura_damage(card: Card, board: Board) -> int:
	return 2

func life_damage(card: Card, board: Board) -> int:
	return 2

func get_trigger_cards(
	card: Card, board: Board, event: Event
) -> Array[Card]:
	if not event is DamagedEvent:
		return []
	var de = event as DamagedEvent
	if de.damage_card.from_fsz() == Faction.FSZ.AllyLife \
	and de.damage_card.value >= 2 \
	and de.damage_card.controller == card.controller:
		return [GenericResurgence.create(card)]
	return []
