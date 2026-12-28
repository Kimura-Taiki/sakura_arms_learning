class_name Mulligan
extends VBoxContainer

## マリガンで戻すカードを、戻す順番で通知する。
signal mulligan_confirmed(cards_to_return: Array[Card])

@onready var cards: Array[Card] = [
	$HBoxContainer/Card,
	$HBoxContainer/Card2,
	$HBoxContainer/Card3,
]
@onready var confirm_button: Button = $Confirm

## 0 は残す、1～3 は山札へ戻す順番。
var orders: Dictionary[Card, int] = {}
var status_labels: Dictionary[Card, Label] = {}

func _ready() -> void:
	for card in cards:
		orders[card] = 0
		card.card_clicked.connect(_on_card_clicked)
		card.darkened = false

		var status := Label.new()
		status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		status.custom_minimum_size.y = 64
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status.add_theme_color_override(
			"font_color", Color.DARK_MAGENTA)
		status.add_theme_font_size_override("font_size", 128)
		status.add_theme_color_override(
			"font_outline_color", Color.PLUM)
		status.add_theme_constant_override("outline_size", 64)
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(status)
		status_labels[card] = status

	confirm_button.pressed.connect(_on_confirm_pressed)
	_update_cards()

func _on_card_clicked(card: Card) -> void:
	var order: int = orders[card]

	if order == 0:
		orders[card] = _get_max_order() + 1
	else:
		orders[card] = 0
		for other in cards:
			if orders[other] > order:
				orders[other] -= 1

	_update_cards()

func _get_max_order() -> int:
	var result := 0
	for card in cards:
		result = maxi(result, orders[card])
	return result

func _update_cards() -> void:
	for card in cards:
		var order: int = orders[card]
		if order == 0:
			status_labels[card].text = ""
		else:
			status_labels[card].text = "戻す " + str(order)

func _on_confirm_pressed() -> void:
	var cards_to_return: Array[Card] = []
	for order in range(1, 4):
		for card in cards:
			if orders[card] == order:
				cards_to_return.append(card)

	mulligan_confirmed.emit(cards_to_return)
	#print(cards_to_return)

## 手札を受け取り、マリガン画面を初期化する。
func initialize(hand_cards: Array[Card]) -> void:
	assert(cards.size() == hand_cards.size(),
		"Mulligan 側の size と hand 側の size が違う"
	)

	orders.clear()

	for i in range(cards.size()):
		var mulligan_card := cards[i]
		var hand_card := hand_cards[i]

		mulligan_card.texture = hand_card.texture
		mulligan_card.root = hand_card
		mulligan_card.darkened = false

		orders[mulligan_card] = 0
		status_labels[mulligan_card].text = ""

	_update_cards()
