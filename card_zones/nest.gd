class_name Nest
extends Control
const CARD_SPACING := 30.0
const CARD_WIDTH := 612.0
const CARD_HEIGHT := 854.0
const CARD_SCENE = preload("res://card.tscn")

func get_cards() -> Array[Card]:
	return $Pile.get_cards()

func has_card(card) -> bool:
	return card in get_cards()

func add_card(card: Card, zone: Card.Zone):
	$Pile.add_card(card, zone)
	card.show()
	arrange_cards()
	show()

## IDでNestのカードを終了させる
##
## 盤面復元でNestのカードが作り直されると、呼び出し側の
## 参照は解放済みの古い実体を指す。参照ではなくIDで受ける
func finish_card_by_id(card_id: int):
	for nest_card in get_cards():
		if nest_card.id == card_id:
			finish_card(nest_card)
			return


func finish_card(card: Card):
	if not has_card(card):
		return
	if card.is_ultimate(card.controller.board):
		card.usage = Card.UsageState.Devoted
		card.holder.add_ultimate(card, true)
		return
	card.holder.add_played(card)
	if get_cards().is_empty():
		hide()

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
	cards: Array[Card], callback: Callable,
):
	for child in $Pile.get_cards():
		child.queue_free()
	await get_tree().process_frame
	for original in cards:
		var copy := original.copy() as Card
		$Pile.add_card(copy, copy.zone)
		copy.darkened = original.darkened
		copy.card_clicked.connect(callback)
		copy.show()
	arrange_cards()
	show()
