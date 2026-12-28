extends OtherEffect

func default_name() -> String:
	return "ダメージ付き再構成"

func effect(card: Card, board: Board) -> void:
	board.add_log("再構成ダメージ")
	await EffectExecute.new().execute(
		AttackStats.new().new_reshuffle_damage(
			card.controller
		), board
	)
	await card.controller.reshuffle()
