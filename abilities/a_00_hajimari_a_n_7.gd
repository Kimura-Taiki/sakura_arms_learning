extends Utility

func default_name() -> String:
	return "潜り"

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.Reaction

func effect(card: Card, board: Board) -> void:
	await card.controller.arrow_sakura(
		Faction.FSZ.Distance,
		Faction.FSZ.Shadow,
		1
	)
