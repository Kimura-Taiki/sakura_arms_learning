extends Attack

func default_name() -> String:
	return "桜刀"

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [3, 4]

func aura_damage(card: Card, board: Board) -> int:
	return 3

func life_damage(card: Card, board: Board) -> int:
	return 1
