extends Attack

func default_name() -> String:
	return "背中刺し"

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [1]

func aura_damage(card: Card, board: Board) -> int:
	return 3

func life_damage(card: Card, board: Board) -> int:
	return 2
