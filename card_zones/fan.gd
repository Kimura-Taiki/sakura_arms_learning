class_name Fan
extends Control

const CARD_SPACING := 300.0
const CARD_WIDTH := 612.0
const CARD_HEIGHT := 854.0
const HAND_OMEGA := PI/180*5
const CARD_SCENE = preload("res://card.tscn")
var pile: Pile:
	get:
		return $Pile

func get_cards() -> Array[Card]:
	return $Pile.get_cards()

func add_card(card: Card, zone: Card.Zone, dkd: bool = false):
	pile.add_card(card, zone, dkd)
	#$Pile.add_card(card, zone)
	#card.darkened = false
	card.show()
	arrange_cards()

func arrange_cards():
	var cards: Array[Card] = $Pile.get_cards()
	var count := cards.size()
	if count == 0:
		return
	var start_x := get_start_x(count)
	var start_a := get_start_a(count)
	for i in range(count):
		cards[i].position.x = start_x+CARD_SPACING*i-CARD_WIDTH/2
		cards[i].position.y = get_offset_y(i, count)-CARD_HEIGHT/2
		cards[i].pivot_offset = Vector2(CARD_WIDTH / 2, CARD_HEIGHT / 2)
		cards[i].rotation = start_a+HAND_OMEGA*i

func get_start_x(card_count: int) -> float:
	return -(card_count-1)*CARD_SPACING/2

func get_start_a(card_count: int) -> float:
	return -(card_count-1)*HAND_OMEGA/2

func get_offset_y(i: int, card_count: int) -> float:
	if card_count < 3:
		return 0
	return abs((card_count-1)/2.0-i)*40
