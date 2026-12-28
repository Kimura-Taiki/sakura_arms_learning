extends Ability

func default_name() -> String:
	return "前後ステップ"

func can_play(card: Card, board: Board) -> bool:
	return true

func effect(card: Card, board: Board) -> void:
	await board.effect_by_textures(
		["00_x_advance", "00_x_retreat"], card.controller,
	)
	#await ChoiceEffect.new().choice(
	#	["00_x_advance", "00_x_retreat"],
	#	card.controller, board
	#)
