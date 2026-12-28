extends Utility

func default_name() -> String:
	return "患い"

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.Reaction

func effect(card: Card, board: Board) -> void:
	card.controller.intimidate()

func reacting_modifiers(
	source: Card, board: Board
) -> Array[Modifier]:
	return [Modifier.new(source, 5, modifier)]

func modifier(
	variable: AttackStats, ref: AttackStats,
	source: Card, board: Board
):
	variable.aura_damage -= 1
