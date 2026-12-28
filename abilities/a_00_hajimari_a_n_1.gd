extends Attack

func default_name() -> String:
	return "投射"

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [5, 6, 7, 8, 9]

func aura_damage(card: Card, board: Board) -> int:
	return 3

func life_damage(card: Card, board: Board) -> int:
	return 1
