class_name ViewBoard
extends Button
signal view_board

func _on_pressed() -> void:
	view_board.emit()
