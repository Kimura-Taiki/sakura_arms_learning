extends Enchant

func default_name() -> String:
	return "精霊連携"

func charge(card: Card, board: Board) -> int:
	return 3

func ongoing_modifiers(
	source: Card, board: Board
) -> Array[Modifier]:
	return [Modifier.new(source, 5, modifier)]

func modifier(
	variable: AttackStats, ref: AttackStats,
	source: Card, board: Board
):
	if source.controller == ref.controller:
		variable.aura_damage += 1

func initialize(card: Card, board: Board):
	card.controller.do_terminate()
