## 開始フェイズの納刈り取り選択肢
class_name GenericEnchantReap
extends OtherEffect
const GER_TEXTURE := "generic_enchant_reap"
var reaped_card: Card

## 元となる付与カードの画像を持つ GenericEnchantReap カードを生成
static func create(source: Card) -> Card:
	var new_card: Card = source.controller.new_card(GER_TEXTURE)
	var ability := GenericEnchantReap.new()
	ability.reaped_card = source
	new_card.ability = ability
	new_card.texture = source.texture
	return new_card

func name(card: Card, board: Board) -> String:
	return reaped_card.name(board)+"：納の刈取"

func default_name() -> String:
	return "一般：納の刈取"

func effect(card: Card, board: Board):
	reaped_card.controller.move_sakura(
		Faction.FSZ.FromCard, Faction.FSZ.Shadow, 1,
		reaped_card
	)
	reaped_card.has_reaped = true
	if reaped_card.sakura > 0:
		return
	assert(
		reaped_card.type(board) == Ability.Type.Enchant,
		"付与でないカードが付与として破棄時効果を行おうとしている"
	)
	var enchant: Enchant = reaped_card.ability
	await enchant.disenchant(reaped_card, board)
	if reaped_card.is_ultimate(board):
		reaped_card.usage = Card.UsageState.Devoted
		if reaped_card.zone == Card.Zone.Enchant:
			reaped_card.holder.add_ultimate(reaped_card, true)
	else:
		if reaped_card.zone == Card.Zone.Enchant:
			reaped_card.holder.add_played(reaped_card)
