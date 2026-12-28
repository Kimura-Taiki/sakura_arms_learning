extends Attack

func default_name() -> String:
	return "光の刃"

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [3, 4, 5]

func aura_damage(card: Card, board: Board) -> int:
	return card.controller.flare.sakura

func life_damage(card: Card, board: Board) -> int:
	return 1

func overcome(card: Card, board: Board) -> bool:
	return true
