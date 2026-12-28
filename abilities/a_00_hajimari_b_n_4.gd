extends Attack

func default_name() -> String:
	return "返し斬り"

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.Reaction

func appropriate_range(card: Card, board: Board) -> Array[int]:
	return [3, 4]

func aura_damage(card: Card, board: Board) -> int:
	return 2

func life_damage(card: Card, board: Board) -> int:
	return 1

func after_damage(damage: Damage, card: Card, board: Board):
	if card.context.as_reaction:
		await card.controller.arrow_sakura(
			Faction.FSZ.Shadow,
			Faction.FSZ.AllyAura,
			1
		)
