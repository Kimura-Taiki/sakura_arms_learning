class_name ChoiceBack
extends Button
signal choice_back

func _on_pressed() -> void:
	choice_back.emit()
