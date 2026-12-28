extends Utility

func default_name() -> String:
	return "精霊たちの声"

func default_is_ultimate() -> bool:
	return true

func flare_cost(card: Card, board: Board) -> int:
	return 3

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.Reaction

func effect(card: Card, board: Board) -> void:
	await card.controller.draw()

func cancelable(
	board: Board, reacting: Card, reacted: Card
) -> bool:
	return not reacted.is_ultimate(board)
