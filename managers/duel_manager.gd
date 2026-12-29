class_name DuelManager
extends RefCounted
var board: Board
var tp: Faction:
	get:
		return board.turn_player

## 桜花決闘を最初から最後まで通しで行う命令
func duel(
	new_board: Board, blue_db: DeckBuild, red_db: DeckBuild,
	quick: bool = false
):
	board = new_board
	# 盤面記録フォルダを今回の対局用に切り替える
	board.reset_shots_dir()
	_init_by_db(blue_db, red_db, quick)
	await _duel_loop()

func _mulligan(faction: Faction):
	var mulligan_cards := board.mulligan.cards
	var hand_cards := faction.hand.get_cards()

	assert(mulligan_cards.size() == hand_cards.size(),
		"Mulligan 側の size と hand 側の size が違う"
	)
	board.add_log(faction.fc_name+"のマリガン")
	# CPUはマリガンせず全て保つ
	if board.is_cpu(faction):
		board.add_log(faction.fc_name+"は手札を全て保った")
		board.add_log("")
		return
	board.mulligan.initialize(hand_cards)

	board.view_source = board.mulligan
	board.exit_view_mode()

	var cards_to_return: Array[Card] = \
		await board.mulligan.mulligan_confirmed

	var draw_count := cards_to_return.size()

	board.add_log(
		faction.fc_name+"は手札を全て保った"
		if draw_count == 0 else
		faction.fc_name+"は"+str(draw_count)+"枚引き直した"
	)
	for mulligan_card in cards_to_return:
		faction.add_library(mulligan_card.root)

	for i in range(draw_count):
		await faction.draw()
	board.add_log("")

## 無限ループ防止の最大ターン数
const MAX_TURNS := 200

func _duel_loop():
	while board.winner == null and board.turn_count <= MAX_TURNS:
		match board.phase:
			Board.Phase.PreMulligan:
				await _from_mulligan()
			Board.Phase.PreTurn:
				await _from_pre_turn()
			Board.Phase.InMainPhase:
				await _from_in_main_phase()
	if board.winner != null:
		board.add_log(
			"決闘終了：" + board.winner.fc_name + "の勝ち"
		)
	else:
		board.add_log("決闘終了：最大ターン数に到達（引き分け扱い）")
	board.on_duel_finished(board.winner)

func _init_by_db(
	blue_db: DeckBuild, red_db: DeckBuild, quick: bool
):
	if quick:
		DuelSetup.new().quick_setup(board, blue_db, red_db)
		board.phase = Board.Phase.PreTurn
	else:
		DuelSetup.new().setup(board, blue_db, red_db)
		board.phase = Board.Phase.PreMulligan

func _from_mulligan():
	await _mulligan(board.blue)
	await _mulligan(board.red)
	board.phase = Board.Phase.PreTurn

func _from_pre_turn():
	# ターン開始時の盤面をプレイ回数0として記録する
	# ターン開始ログを書く前に保存しないと、読み込み時にログが重複する
	board.action_count = 0
	board.save_snapshot_shot()
	board.add_log(" ---------------- ")
	board.add_log(
		tp.fc_name+"：第"+str(board.turn_count)+"ターン"
	)
	if board.turn_count > 2:
		board.phase = Board.Phase.InStartPhase
		await StartPhase.new().execute(board)
	board.phase = Board.Phase.InMainPhase
	board.add_log(" ---------------- ")
	board.add_log(tp.fc_name+"のメインフェイズ")
	board.add_log(" ---------------- ")

func _from_in_main_phase():
	board.free_view_mode()
	if board.is_greedy(tp):
		await _greedy_main_phase()
	elif board.is_cpu(tp):
		await _cpu_main_phase()
	else:
		await board.main_phase_end
	if board.winner != null:
		return
	board.other_phase_mode()
	board.phase = Board.Phase.InEndPhase
	await EndPhase.new().execute(board)
	tp.do_clear_restrictions()
	tp.opposite.do_clear_restrictions()
	board.turn_player = tp.opposite
	board.turn_count += 1
	board.end_button_change()
	board.add_log("")
	board.add_log("")
	board.phase = Board.Phase.PreTurn


## CPUのメインフェイズ。合法行動からランダムに選び続ける
##
## ターン終了も選択肢の1つとして同じ確率で引く。
## 合法行動が無ければそのまま終了する。
func _cpu_main_phase():
	for i in range(30):
		if board.winner != null:
			return
		var actions := board.action_select.enumerate_actions(tp)
		if actions.is_empty():
			return
		var pick := board.rng.randi_range(0, actions.size())
		if pick == actions.size():
			for a in actions:
				a["action"].queue_free()
			board.add_log(tp.fc_name + "はターンを終了する")
			return
		var chosen: Dictionary = actions[pick]
		for a in actions:
			if a != chosen:
				a["action"].queue_free()
		await board.action_select.execute_action(
			tp, chosen["cost"], chosen["action"]
		)
	board.add_log(tp.fc_name + "は行動回数の上限でターンを終了する")

## 貪欲CPUのメインフェイズ
##
## 合法行動を1つずつ試し実行して盤面を復元し、
## 評価ネットワークの勝率が最も高い行動を選ぶ。
## どの行動も現在の評価を上回らなければターンを終了する。
## 対応・ダメージ等の選択はランダムのまま（試し実行中も含む）。
func _greedy_main_phase():
	for i in range(30):
		if board.winner != null:
			return
		var actions := board.action_select.enumerate_actions(tp)
		if actions.is_empty():
			return
		var count := actions.size()
		var labels: Array[String] = []
		for a in actions:
			labels.append(_action_label(a))
			a["action"].queue_free()
		var best_index := -1
		var best_score := _evaluate(tp)
		if board.cpu_batch.greedy_debug:
			board.add_log("貪欲候補（現在 %.3f）:" % best_score)
		for index in range(count):
			var score := await _trial_action(index)
			if board.cpu_batch.greedy_debug:
				board.add_log(
					"  %.3f %s" % [score, labels[index]]
				)
			if score > best_score + 0.001:
				best_score = score
				best_index = index
		if best_index < 0:
			board.add_log(tp.fc_name + "はターンを終了する")
			return
		var fresh := board.action_select.enumerate_actions(tp)
		var chosen: Dictionary = fresh[best_index]
		for a in fresh:
			if a != chosen:
				a["action"].queue_free()
		await board.action_select.execute_action(
			tp, chosen["cost"], chosen["action"]
		)
	board.add_log(tp.fc_name + "は行動回数の上限でターンを終了する")

## index番目の合法行動を試し実行し、評価を返して盤面を復元する
func _trial_action(index: int) -> float:
	var snapshot := BoardSnapshot.capture(board)
	var record_was := board.shot_recorder.enabled
	board.shot_recorder.enabled = false
	board.trial_mode = true
	var actions := board.action_select.enumerate_actions(tp)
	var chosen: Dictionary = actions[index]
	for a in actions:
		if a != chosen:
			a["action"].queue_free()
	await board.action_select.execute_action(
		tp, chosen["cost"], chosen["action"]
	)
	var score := _evaluate(tp)
	snapshot.restore(board)
	board.winner = null
	board.trial_mode = false
	board.shot_recorder.enabled = record_was
	return score

## その陣営から見た現在の勝率評価
func _evaluate(faction: Faction) -> float:
	if board.winner == faction:
		return 1.0
	if board.winner != null:
		return 0.0
	var input := BoardVector.new(faction).to_array()
	return board.eval_network.predict(input)


## 行動候補の表示名（コスト→使用法）
func _action_label(action: Dictionary) -> String:
	var cost: Card = action["cost"]
	var cost_name := "集中力" if cost == null \
		else cost.name(board)
	return cost_name + "→" + action["action"].name(board)
