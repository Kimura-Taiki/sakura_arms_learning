extends OtherEffect

func default_name() -> String:
	return "何もしない"

func can_play(card: Card, board: Board) -> bool:
	return true

func effect(card: Card, board: Board) -> void:
	pass
