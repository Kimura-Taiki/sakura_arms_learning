class_name EndPhase
extends RefCounted
var board: Board
var tp: Faction:
	get:
		return board.turn_player

## ２つの終了フェイズ既定処理を順に行う
func execute(b: Board):
	board = b
	board.add_log(" ---------------- ")
	board.add_log(tp.fc_name+"の終了フェイズ")
	board.add_log(" ---------------- ")
	await _resolve_end_phase_triggers()
	await _discard_up_to_the_limit()
	#board.add_log("")
	#pass

## 8-3-1　終了フェイズでの効果解決処理
func _resolve_end_phase_triggers():
	await board.resolve_triggers(EndPhaseEvent.new())

## 8-3-2　終了フェイズ既定処理。手札枚数の整理
func _discard_up_to_the_limit():
	while tp.hand.get_cards().size() > 2:
		var choiced_card = await board.choice_card(
			tp.hand.get_cards(), tp,
			func(c: Card): tp.add_discard(c.root)
		)
		tp.add_discard(choiced_card)
		tp.hand_arrange_cards()
