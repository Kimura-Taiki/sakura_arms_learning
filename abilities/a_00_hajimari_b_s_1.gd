extends Attack

func default_name() -> String:
	return "光満ちる一刀"

func default_is_ultimate() -> bool:
	return true

func flare_cost(card: Card, board: Board) -> int:
	return 5

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [3, 4]

func aura_damage(card: Card, board: Board) -> int:
	return 4

func life_damage(card: Card, board: Board) -> int:
	return 3
