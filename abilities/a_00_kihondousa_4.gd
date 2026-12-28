extends Ability

func default_name() -> String:
	return "宿し"

func actual(card: Card, board: Board) -> Ability.Actual:
	return Actual.BasicAction

func can_play(card: Card, board: Board) -> bool:
	var faction := card.controller
	return faction.can_move_sakura(
		Faction.FSZ.AllyAura,
		Faction.FSZ.AllyFlare,
		1,
	)

func effect(card: Card, board: Board) -> void:
	var faction := card.controller
	faction.move_sakura(
		Faction.FSZ.AllyAura,
		Faction.FSZ.AllyFlare,
		1,
	)
