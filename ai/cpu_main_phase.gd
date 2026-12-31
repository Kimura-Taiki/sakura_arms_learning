## CPUのメインフェイズを担当する
##
## ランダムCPUと貪欲CPUの2種類がある。
## DuelManager はターンプレイヤーがCPUのときだけここを呼ぶ。
class_name CpuMainPhase
extends RefCounted

var board: Board
var tp: Faction

func init_cpu_main_phase(new_board: Board) -> void:
	board = new_board

## CPUのメインフェイズ。合法行動からランダムに選び続ける
##
## ターン終了も選択肢の1つとして同じ確率で引く。
## 合法行動が無ければそのまま終了する。
func execute_random(faction: Faction):
	tp = faction
	for i in range(30):
		if board.winner != null:
			return
		var actions := board.action_select.enumerate_actions(tp)
		if actions.is_empty():
			return
		var pick := board.rng.randi_range(0, actions.size())
		if pick == actions.size():
			for a in actions:
				a["action"].queue_free_profiled()
			board.add_log(tp.fc_name + "はターンを終了する")
			return
		var chosen: Dictionary = actions[pick]
		for a in actions:
			if a != chosen:
				a["action"].queue_free_profiled()
		await board.action_select.execute_action(
			tp, chosen["cost"], chosen["action"]
		)
	board.add_log(tp.fc_name + "は行動回数の上限でターンを終了する")

## 貪欲CPUのメインフェイズ
##
## _get_chosen が選んだ行動を実行し続ける。
## 選ぶ行動が無くなったらターンを終了する。
func execute_greedy(faction: Faction):
	tp = faction
	for i in range(30):
		if board.winner != null:
			return
		var chosen = await _get_chosen()
		if chosen == null:
			board.add_log(tp.fc_name + "はターンを終了する")
			return
		await board.action_select.execute_action(
			tp, chosen["cost"], chosen["action"]
		)
	board.add_log(tp.fc_name + "は行動回数の上限でターンを終了する")

## 貪欲CPUが次に実行する行動を選ぶ
##
## 合法行動を1つずつ試し実行して盤面を復元し、
## 評価ネットワークの勝率が最も高い行動の辞書を返す。
## どの行動も現在の評価を上回らなければ null を返す。
## 試し実行の中で起きる対応・ダメージ等の選択はランダムに即答する。
func _get_chosen():
	var actions := board.action_select.enumerate_actions(tp)
	if actions.is_empty():
		return null
	var count := actions.size()
	var labels: Array[String] = []
	for a in actions:
		labels.append(_action_label(a))
		a["action"].queue_free_profiled()
	var best_index := -1
	var best_score := board.evaluator.evaluate(board, tp)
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
		return null
	# 試し実行の復元で盤面のカードが作り直されているため、
	# 改めて列挙し直して同じ番号の行動を返す
	var fresh := board.action_select.enumerate_actions(tp)
	var chosen: Dictionary = fresh[best_index]
	for a in fresh:
		if a != chosen:
			a["action"].queue_free_profiled()
	return chosen

## index番目の合法行動を試し実行し、評価を返して盤面を復元する
func _trial_action(index: int) -> float:
	var t0 := Time.get_ticks_usec()
	var snapshot := BoardSnapshot.capture(board)
	board.profile_add("盤面記録", Time.get_ticks_usec() - t0)
	var record_was := board.shot_recorder.enabled
	board.shot_recorder.enabled = false
	board.trial_mode = true
	var actions := board.action_select.enumerate_actions(tp)
	var chosen: Dictionary = actions[index]
	for a in actions:
		if a != chosen:
			a["action"].queue_free_profiled()
	t0 = Time.get_ticks_usec()
	await board.action_select.execute_action(
		tp, chosen["cost"], chosen["action"]
	)
	board.profile_add("試し実行の実行部", Time.get_ticks_usec() - t0)
	var score := board.evaluator.evaluate(board, tp)
	t0 = Time.get_ticks_usec()
	snapshot.restore(board)
	board.profile_add("盤面復元", Time.get_ticks_usec() - t0)
	board.winner = null
	board.trial_mode = false
	board.shot_recorder.enabled = record_was
	return score


## 行動候補の表示名（コスト→使用法）
func _action_label(action: Dictionary) -> String:
	var cost: Card = action["cost"]
	var cost_name := "集中力" if cost == null \
		else cost.name(board)
	return cost_name + "→" + action["action"].name(board)
