extends Utility

func default_name() -> String:
	return "苦ノ外套"

func default_is_ultimate() -> bool:
	return true

func flare_cost(card: Card, board: Board) -> int:
	return 3

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.Reaction

func effect(card: Card, board: Board) -> void:
	card.controller.arrow_sakura(
		Faction.FSZ.EnemyAura, Faction.FSZ.Shadow, 2
	)

func reacting_modifiers(
	source: Card, board: Board
) -> Array[Modifier]:
	return [Modifier.new(source, 5, modifier)]

func modifier(
	variable: AttackStats, ref: AttackStats,
	source: Card, board: Board
):
	variable.aura_damage -= 2
