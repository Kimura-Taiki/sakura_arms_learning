class_name CardList
extends Control
const CARD_SPACING := 30.0
const CARD_WIDTH := 612.0
const CARD_HEIGHT := 854.0
const CARD_SCENE = preload("res://card.tscn")

func get_cards() -> Array[Card]:
	return $Pile.get_cards()

func arrange_cards() -> void:
	var cards: Array[Card] = $Pile.get_cards()
	var count := cards.size()
	if count == 0:
		return
	var spacing := get_spacing(count)
	var start_x := get_start_x(count)
	for i in range(count):
		cards[i].position.x = 20+start_x + spacing * i -CARD_WIDTH/2
		cards[i].position.y = 23-CARD_HEIGHT/2

func get_spacing(card_count: int) -> float:
	if card_count < 5:
		return CARD_WIDTH+CARD_SPACING
	elif card_count == 5:
		return CARD_WIDTH
	return CARD_WIDTH*4/(card_count-1)

func get_start_x(card_count: int) -> float:
	if card_count < 5:
		return -(card_count-1)*(CARD_WIDTH+CARD_SPACING)/2
	return -CARD_WIDTH*2

func show_cards(
	cards: Array[Card], clicked: Callable,
	enlarge: Callable = func(_board, _enlarged): pass,
):
	for child in $Pile.get_cards():
		child.queue_free()
	await get_tree().process_frame
	for original in cards:
		var copy := original.copy() as Card
		$Pile.add_card(copy, copy.zone)
		copy.darkened = original.darkened
		copy.card_clicked.connect(clicked)
		if not copy.enlarge_card.is_connected(enlarge):
			copy.enlarge_card.connect(enlarge)
		copy.show()
	arrange_cards()
	show()
