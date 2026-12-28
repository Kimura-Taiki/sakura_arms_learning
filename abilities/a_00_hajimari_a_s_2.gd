extends Utility

func default_name() -> String:
	return "闇凪ノ声"

func default_is_ultimate() -> bool:
	return true

func flare_cost(card: Card, board: Board) -> int:
	return 4

func effect(card: Card, board: Board) -> void:
	for i in range(2):
		await card.controller.draw()
