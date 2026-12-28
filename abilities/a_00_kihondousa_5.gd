extends Ability

func name(card: Card, board: Board) -> String:
	return "離脱"

func actual(card: Card, board: Board) -> Ability.Actual:
	return Actual.BasicAction

func can_play(card: Card, board: Board) -> bool:
	var faction := card.controller
	return not board.distancable and \
	faction.can_move_sakura(
		Faction.FSZ.Shadow,
		Faction.FSZ.Distance,
		1,
	)

func effect(card: Card, board: Board) -> void:
	if board.distancable:
		return
	var faction := card.controller
	faction.move_sakura(
		Faction.FSZ.Shadow,
		Faction.FSZ.Distance,
		1,
	)
