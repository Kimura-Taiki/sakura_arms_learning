extends Utility

func default_name() -> String:
	return "奪イノ茨"

func default_is_ultimate() -> bool:
	return true

func flare_cost(card: Card, board: Board) -> int:
	return 1

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.FullPower

func effect(card: Card, board: Board) -> void:
	for hand in card.opposite.hand.get_cards():
		card.opposite.add_played(hand)
	card.opposite.clear_vigor()

func get_trigger_cards(
	card: Card, board: Board, event: Event
) -> Array[Card]:
	if event is EndPhaseEvent and board.shadow.sakura >= 10:
		return [GenericResurgence.create(card)]
	return []
