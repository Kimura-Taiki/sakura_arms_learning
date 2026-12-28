extends Ability

func default_name() -> String:
	return "前進"

func actual(card: Card, board: Board) -> Ability.Actual:
	return Actual.BasicAction

func can_play(card: Card, board: Board) -> bool:
	var faction := card.controller
	return board.distancable and \
	faction.can_move_sakura(
		Faction.FSZ.Distance,
		Faction.FSZ.AllyAura,
		1,
	)

func effect(card: Card, board: Board):
	if not board.distancable:
		return
	var faction := card.controller
	faction.move_sakura(
		Faction.FSZ.Distance,
		Faction.FSZ.AllyAura,
		1,
	)
