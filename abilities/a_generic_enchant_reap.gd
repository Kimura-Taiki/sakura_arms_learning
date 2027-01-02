## 開始フェイズの納刈り取り選択肢
class_name GenericEnchantReap
extends OtherEffect
const GER_TEXTURE := "generic_enchant_reap"

## 元となる付与カードの画像を持つ GenericEnchantReap カードを生成
static func create(source: Card) -> Card:
	var new_card: Card = source.controller.new_card(GER_TEXTURE)
	new_card.ability = GenericEnchantReap.new()
	new_card.target_card = source
	new_card.texture = source.texture
	return new_card

func name(card: Card, board: Board) -> String:
	return card.target_card.name(board)+"：納の刈取"

func default_name() -> String:
	return "一般：納の刈取"

func effect(card: Card, board: Board):
	card.target_card.controller.move_sakura(
		Faction.FSZ.FromCard, Faction.FSZ.Shadow, 1,
		card.target_card
	)
	card.target_card.has_reaped = true
	if card.target_card.sakura > 0:
		return
	assert(
		card.target_card.type(board) == Ability.Type.Enchant,
		"付与でないカードが付与として破棄時効果を行おうとしている"
	)
	var enchant: Enchant = card.target_card.ability
	await enchant.disenchant(card.target_card, board)
	if card.target_card.is_ultimate(board):
		card.target_card.usage = Card.UsageState.Devoted
		if card.target_card.zone == Card.Zone.Enchant:
			card.target_card.holder.add_ultimate(card.target_card, true)
	else:
		if card.target_card.zone == Card.Zone.Enchant:
			card.target_card.holder.add_played(card.target_card)
