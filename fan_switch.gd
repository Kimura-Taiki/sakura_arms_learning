extends Button

signal show_hand
signal show_ultimate

var is_ultimate: bool = false
#var is_ultimate: bool = false:
	#set(value):
		#is_ultimate = value
		#if is_ultimate:
			#show_ultimate.emit()
		#else:
			#show_hand.emit()

## Called when the node enters the scene tree for the first time.
#func _ready() -> void:
	#pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta: float) -> void:
	#pass

func _on_pressed() -> void:
	is_ultimate = not is_ultimate
	if is_ultimate:
		text = "通常札へ"
		show_ultimate.emit()
	else:
		text = "切札へ"
		show_hand.emit()
