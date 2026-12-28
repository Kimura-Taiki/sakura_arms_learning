extends Utility

func default_name() -> String:
	return "歩法"

func effect(card: Card, board: Board) -> void:
	card.controller.add_vigor()
	await EffectExecute.new().execute_by_texture(
		"00_x_both_step", card, board
	)
