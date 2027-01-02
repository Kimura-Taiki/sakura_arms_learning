class_name PlayCard
extends Node
var physical_card: Card
## physical_cardのID。盤面復元で実体が作り直されても追える
var physical_id: int = -1
var effect_card: Card
var board: Board
var reacted_card: Card

## カードの使用に相当
##
## 複製した effect_card を board に付けて queue_free で唐突に
## 抹殺される事が無いようにしている
## 一応、終端による無効化も設定
func play(
	new_physical_card: Card,
	new_effect_card: Card,
	new_board: Board,
	new_reacted_card: Card,
):
	if new_effect_card.controller.terminal:
		return
	physical_card = new_physical_card
	physical_id = new_physical_card.id
	effect_card = new_effect_card.copy()
	effect_card.hide()
	board = new_board
	reacted_card = new_reacted_card
	if physical_card.is_ultimate(board):
		physical_card.usage = Card.UsageState.InUse
		assert(
			effect_card.flare_cost(board) <= \
			effect_card.controller.flare.sakura,
			"フレアが足りないのに切札がプレイされた"
		)
		effect_card.controller.move_sakura(
			Faction.FSZ.AllyFlare, Faction.FSZ.Shadow,
			effect_card.flare_cost(board)
		)
	board.add_log(
		effect_card.controller_name+"は『"+
		effect_card.name(board)+"』を使用"
	)
	board.add_child(effect_card)
	board.add_nest(physical_card)
	var ctx: Context
	if reacted_card == null:
		ctx = standard_context()
	else:
		ctx = reacting_context()
	effect_card.context = ctx
	await effect_card.effect(board)
	board.nest.finish_card_by_id(physical_id)
	effect_card.context = null
	effect_card.controller.hand_arrange_cards()
	effect_card.queue_free()
	board.add_log("")

func standard_context() -> Context:
	var ctx = Context.new()
	ctx.physical_card = physical_card
	ctx.effect_card = effect_card
	ctx.as_reaction = false
	return ctx

func reacting_context() -> Context:
	var ctx = standard_context()
	ctx.as_reaction = true
	return ctx	
