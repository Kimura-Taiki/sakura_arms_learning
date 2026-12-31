## CPUの選択処理。貪欲選択の試し実行と評価、ランダム選択
##
## Board.choice_card は人間かCPUかの振り分けだけを行い、
## CPU側の処理はここに集める
class_name CpuChoice
extends RefCounted

var board: Board


func init_cpu_choice(new_board: Board) -> void:
	board = new_board


## CPUとして選択肢から1枚選ぶ
func choice(
	cards: Array[Card], chooser: Faction,
	trial: Callable = Callable()
) -> Card:
	# 貪欲CPUは各選択肢を試し実行して評価が最も高いものを選ぶ
	if board.is_greedy(chooser) and not board.trial_mode \
			and cards.size() > 1:
		var best_index := 0
		var best_score := -1.0
		for index in range(cards.size()):
			var score := await _trial_choice(
				cards[index], chooser, trial
			)
			if board.cpu_batch.greedy_debug:
				board.add_log("  貪欲選択 %.3f %s" % [
					score, cards[index].name(board),
				])
			if score > best_score:
				best_score = score
				best_index = index
		return _remap_card(cards[best_index])
	# ランダムCPUと試し実行中はUIを出さずランダムに1枚返す
	return cards[board.rng.randi_range(0, cards.size() - 1)].root


## 選択肢を試し実行し、評価を返して盤面を復元する
func _trial_choice(
	card: Card, chooser: Faction, trial: Callable
) -> float:
	var t0 := Time.get_ticks_usec()
	var snapshot := BoardSnapshot.capture(board)
	Board.profile_add("盤面記録", Time.get_ticks_usec() - t0)
	var record_was := board.shot_recorder.enabled
	board.shot_recorder.enabled = false
	board.trial_mode = true
	t0 = Time.get_ticks_usec()
	if trial.is_valid():
		await trial.call(card)
	else:
		await _default_consequence(card)
	Board.profile_add("試し実行の実行部", Time.get_ticks_usec() - t0)
	var score := board.evaluator.evaluate(board, chooser)
	t0 = Time.get_ticks_usec()
	snapshot.restore(board)
	Board.profile_add("盤面復元", Time.get_ticks_usec() - t0)
	board.winner = null
	board.trial_mode = false
	board.shot_recorder.enabled = record_was
	return score


## 選択肢の既定の帰結。呼び出し側の実行内容と揃える
func _default_consequence(card: Card) -> void:
	match card.actual(board):
		Ability.Actual.Card:
			await PlayCard.new().play(
				card.root, card, board, null
			)
		_:
			await EffectExecute.new().execute(card, board)


## 試し実行の復元で作り直された盤面から、同じカードを探して返す
func _remap_card(card: Card) -> Card:
	var root := card.root
	for zone in [
		Faction.FCZ.AllyHand, Faction.FCZ.AllyUltimate,
		Faction.FCZ.AllyEnchant, Faction.FCZ.AllyPlayed,
		Faction.FCZ.AllyDiscard, Faction.FCZ.AllyLibrary,
	]:
		for candidate in root.controller.get_cards(zone):
			if candidate.texture == root.texture:
				return candidate
	var copy := card.copy()
	copy.root = copy
	return copy
