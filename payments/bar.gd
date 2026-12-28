class_name Bar
extends HBoxContainer

@onready var minus: Button = $Minus
@onready var value: HSlider = $Value
@onready var plus: Button = $Plus
## 支払い方面
@export var tag: String = "":
	set(v):
		tag = v
		update_display()
## 支払額
@export var pay: int = 0:
	get:
		return $Value.value
	set(v):
		pay = v
		update_display()
## 最大支払い余力
@export var max_value: int = 0:
	set(v):
		max_value = v
		update_display()

func _ready() -> void:
	minus.pressed.connect(_on_minus_pressed)
	plus.pressed.connect(_on_plus_pressed)
	value.value_changed.connect(_on_value_changed)
	$Value.max_value = max_value
	update_display()

func update_pay(p: int):
	$Value.value = p
#
func update_display() -> void:
	if not is_node_ready():
		return
	$Value.max_value = max_value
	$Name.text = tag + ": " + str(int($Value.value)) + "/" + str(max_value)

func _on_minus_pressed() -> void:
	value.value = maxf(value.value - 1, value.min_value)
	update_display()

func _on_plus_pressed() -> void:
	value.value = minf(value.value + 1, value.max_value)
	update_display()

func _on_value_changed(_new_value: float) -> void:
	update_display()
