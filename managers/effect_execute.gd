class_name EffectExecute
extends Node
var effect_card: Card
var board: Board

## カードの使用ではない効果全般の解決に相当
##
## 効果カードを複製してBoardに退避させ、実行終了後に削除する。
## PlayCardと同様に、CardListによる表示カードの破棄から実行中カードを保護する。
func execute(
	new_effect_card: Card,
	new_board: Board,
	ctx: Context = null,
):
	effect_card = new_effect_card.copy()
	effect_card.hide()
	board = new_board
	if ctx != null:
		ctx.effect_card = effect_card
		effect_card.context = ctx
	#effect_card.context = ctx
	await effect_card.effect(board)
	effect_card.queue_free()

## テクスチャ名から逆算して効果を解決
func execute_by_texture(
	texture: String,
	new_controller_card: Card,
	new_board: Board,
	ctx: Context = null,
):
	var ec = new_controller_card.controller.new_card(texture)
	await execute(ec, new_board, ctx)
	ec.queue_free()
	pass
