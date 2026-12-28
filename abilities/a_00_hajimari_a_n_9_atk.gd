extends Attack

func default_name() -> String:
	return "影の罠：破棄時攻撃"

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [2, 3]

func aura_damage(card: Card, board: Board) -> int:
	return 3

func life_damage(card: Card, board: Board) -> int:
	return 2

func reactable(
	reacting: Card, reacted: Card, board: Board
) -> bool:
	return false
