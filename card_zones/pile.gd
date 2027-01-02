class_name Pile
extends Control

const CARD_SCENE = preload("res://card.tscn")

func get_cards() -> Array[Card]:
	var cards: Array[Card] = []
	for child in get_children():
		if child is Card:
			cards.append(child)
	return cards

func get_card_count() -> int:
	return get_cards().size()

## dkdを指定したときだけdarkenedを変える。
## 指定なしでは現在のdarkenedを保つ（使用済み切札等を
## 移動で暗黙に解除しない為）
func add_card(card: Card, zone: Card.Zone, dkd: Variant = null):
	var t0 := Time.get_ticks_usec()
	var t1 := Time.get_ticks_usec()
	if card.get_parent():
		card.get_parent().remove_child(card)
	Board.profile_add("Pile remove_child", Time.get_ticks_usec() - t1)
	t1 = Time.get_ticks_usec()
	add_child(card)
	Board.profile_add("Pile add_child", Time.get_ticks_usec() - t1)
	t1 = Time.get_ticks_usec()
	card.zone = zone
	card.rotation = 0
	if dkd != null:
		card.darkened = dkd
	Board.profile_add("Pile int", Time.get_ticks_usec() - t1)
	t1 = Time.get_ticks_usec()
	card.hide()
	Board.profile_add("Pile hide", Time.get_ticks_usec() - t1)
	Board.profile_add("Pile", Time.get_ticks_usec() - t0)

## ノードレベルのカード順を強引に並べ替える命令
##
## ノードと変数は一致してるようで一致してないので手間を掛ける
func shuffle():
	var cards := get_cards()
	cards.shuffle()
	for i in cards.size():
		move_child(cards[i], i)
