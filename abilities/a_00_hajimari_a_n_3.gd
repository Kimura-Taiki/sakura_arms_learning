extends Attack

func default_name() -> String:
	return "牽制"

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [1, 2, 3]

func aura_damage(card: Card, board: Board) -> int:
	return 2

func life_damage(card: Card, board: Board) -> int:
	return 1
