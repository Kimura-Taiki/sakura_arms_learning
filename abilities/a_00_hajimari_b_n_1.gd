extends Attack

func default_name() -> String:
	return "花弁刃"

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [4, 5]

func auraless(card: Card, board: Board) -> bool:
	return true

func life_damage(card: Card, board: Board) -> int:
	return 1
