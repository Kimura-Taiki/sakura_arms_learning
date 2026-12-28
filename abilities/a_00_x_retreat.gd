extends Ability

func default_name() -> String:
	return "離脱効果"

func can_play(card: Card, board: Board) -> bool:
	return true

func effect(card: Card, board: Board) -> void:
	await card.controller.arrow_sakura(
		Faction.FSZ.Shadow,
		Faction.FSZ.Distance,
		1
	)
