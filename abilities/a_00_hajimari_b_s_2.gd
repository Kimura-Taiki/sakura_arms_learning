extends Utility

func default_name() -> String:
	return "花吹雪の景色"

func default_is_ultimate() -> bool:
	return true

func flare_cost(card: Card, board: Board) -> int:
	return 4

func effect(card: Card, board: Board) -> void:
	card.controller.arrow_sakura(
		Faction.FSZ.EnemyAura, Faction.FSZ.Distance, 2
	)
