class_name Payment
extends Control

@onready var shadow_bar: Bar = $PanelContainer/VBoxContainer/ShadowBar
@onready var aura_bar: Bar = $PanelContainer/VBoxContainer/AuraBar
@onready var seed_bar: Bar = $PanelContainer/VBoxContainer/SeedBar
@onready var confirm: Button = $PanelContainer/VBoxContainer/Confirm

var charge: int = 0
signal confirm_payment(shadow: int, aura: int, seed: int)


func setup(shadow: int, aura: int, _seed: int, required_charge: int) -> void:
	charge = required_charge

	shadow_bar.max_value = mini(shadow, charge)
	aura_bar.max_value = mini(aura, charge)
	seed_bar.max_value = _seed

	shadow_bar.update_pay(mini(shadow, charge))
	aura_bar.update_pay(
		mini(aura, maxi(charge - shadow_bar.pay, 0))
	)
	seed_bar.update_pay(0)
	#shadow_bar.pay = mini(shadow, charge)
	#aura_bar.pay = mini(aura, maxi(charge - shadow_bar.pay, 0))
	#seed_bar.pay = 0

	update_confirm()


func _ready() -> void:
	shadow_bar.get_node("Value").value_changed.connect(_on_pay_changed)
	aura_bar.get_node("Value").value_changed.connect(_on_pay_changed)
	seed_bar.get_node("Value").value_changed.connect(_on_pay_changed)
	confirm.pressed.connect(_on_confirm_pressed)
	setup(7, 3, 0, 3)

func _on_pay_changed(_value: float) -> void:
	update_confirm()


func update_confirm() -> void:
	var total: int = shadow_bar.pay + aura_bar.pay
	var exhausted: bool = (
		shadow_bar.pay == shadow_bar.max_value
		and aura_bar.pay == aura_bar.max_value
	)

	confirm.disabled = total != charge and not (exhausted and total < charge)
	$PanelContainer/VBoxContainer/Remaining.text = (
		"指定済み　"+str(total)+"/"+str(charge)
	)

func _on_confirm_pressed():
	confirm_payment.emit(
		shadow_bar.pay, aura_bar.pay, seed_bar.pay,
	)
