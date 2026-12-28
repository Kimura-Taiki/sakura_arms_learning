## 再起・即再起の選択肢
class_name GenericResurgence
extends OtherEffect
const GER_TEXTURE := "generic_resurgence"
var resurged_card: Card

## 元となる付与カードの画像を持つ GenericResurgence カードを生成
static func create(source: Card) -> Card:
	var new_card: Card = source.controller.new_card(
		GER_TEXTURE
	)
	var ability := GenericResurgence.new()
	ability.resurged_card = source
	new_card.ability = ability
	new_card.texture = source.texture
	return new_card

func name(card: Card, board: Board) -> String:
	return resurged_card.name(board)+"：即再起"

func default_name() -> String:
	return "一般：即再起"

func effect(card: Card, board: Board):
	resurged_card.usage = Card.UsageState.Unused
	resurged_card.darkened = false
	board.add_log(
		resurged_card.controller_name+"の『"+ \
		resurged_card.name(board)+"』が再起した"
	)
