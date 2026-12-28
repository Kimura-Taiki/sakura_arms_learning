extends Utility

func default_name() -> String:
	return "光輝収束"

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.FullPower

func effect(card: Card, board: Board) -> void:
	await card.controller.arrow_sakura(
		Faction.FSZ.Shadow,
		Faction.FSZ.AllyAura,
		2
	)
	await card.controller.arrow_sakura(
		Faction.FSZ.Shadow,
		Faction.FSZ.AllyFlare,
		1
	)
