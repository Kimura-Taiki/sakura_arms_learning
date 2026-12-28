extends Attack

func default_name() -> String:
	return "二刀一閃"

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.FullPower

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [2, 3]

func aura_damage(card: Card, board: Board) -> int:
	return 4

func life_damage(card: Card, board: Board) -> int:
	return 2
