## 再起・即再起の選択肢
class_name GenericResurgence
extends OtherEffect
const GER_TEXTURE := "generic_resurgence"

## 元となる付与カードの画像を持つ GenericResurgence カードを生成
static func create(source: Card) -> Card:
	var new_card: Card = source.controller.new_card(
		GER_TEXTURE
	)
	new_card.ability = GenericResurgence.new()
	new_card.target_card = source
	new_card.texture = source.texture
	return new_card

func name(card: Card, board: Board) -> String:
	return card.target_card.name(board)+"：即再起"

func default_name() -> String:
	return "一般：即再起"

func effect(card: Card, board: Board):
	card.target_card.usage = Card.UsageState.Unused
	card.target_card.darkened = false
	board.add_log(
		card.target_card.controller_name+"の『"+ \
		card.target_card.name(board)+"』が再起した"
	)
