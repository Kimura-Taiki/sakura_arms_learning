## 隙のライフ被弾時伏せ選択肢
class_name GenericUnguarded
extends OtherEffect
const GER_TEXTURE := "generic_unguarded"
var unguarded_card: Card

## 元となる付与カードの画像を持つ GenericUnguarded カードを生成
static func create(source: Card) -> Card:
	var new_card: Card = source.controller.new_card(GER_TEXTURE)
	var ability := GenericUnguarded.new()
	ability.unguarded_card = source
	new_card.ability = ability
	new_card.texture = source.texture
	return new_card

## 隙を伏せれるかを DamagedEvent のみから算出する関数
static func breakable_unguarded(
	de: DamagedEvent, unguarded: Card
) -> bool:
	return de.damage_card.value > 0 \
	and de.damage_card.from_fsz() == Faction.FSZ.AllyLife \
	and not de.damage_card.by_reshuffle \
	and unguarded.controller == de.damage_card.controller

func name(card: Card, board: Board) -> String:
	return unguarded_card.name(board)+"：隙の被弾"

func default_name() -> String:
	return "一般：隙の被弾"

func effect(card: Card, board: Board):
	var de: DamagedEvent = card.context.trigger_event
	assert(
		breakable_unguarded(de, unguarded_card),
		"何故隙を伏せようとした"
	)
	unguarded_card.controller.move_sakura(
		Faction.FSZ.FromCard, Faction.FSZ.Shadow, 99,
		unguarded_card
	)
	unguarded_card.holder.add_discard(unguarded_card)
