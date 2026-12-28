extends Button
signal scene_back

func _on_pressed() -> void:
	scene_back.emit()
