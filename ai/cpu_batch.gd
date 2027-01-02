## CPU対局の設定と連戦の進行を担当する
##
## 起動引数で切り替える。例:
##   -- --cpu-vs-cpu --seed=42 --games=100
##   -- --cpu-red --record
## 連戦は対局終了ごとにシーンを読み直して次の対局を始める。
class_name CpuBatch
extends RefCounted

var board: Board
## CPUが操作する陣営。人間同士なら空
var cpu_factions: Array[Faction] = []
## 貪欲CPU（評価器で手を選ぶ）が操作する陣営
var greedy_factions: Array[Faction] = []
## 貪欲CPUの候補評価をログに出すか（--greedy-debug）
var greedy_debug: bool = false
## --timer: 連戦の消費時間を測って表示する
var timer_enabled: bool = false
## --log-add: 記録なしCPU連戦でもログ操作を省略しない（性能比較用）
var force_log: bool = false
## --card-view: カード省略を無効化する（性能比較用）
var force_card_view: bool = false
static var batch_start_msec: int = 0
## CPUの乱数。--seed=数値 で固定できる
var rng := RandomNumberGenerator.new()

## 連戦の状態。シーンを読み直しても残るよう static にする
static var batch_remaining: int = 0
static var batch_index: int = 0
static var batch_base_seed: int = -1
static var batch_wins := {"blue": 0, "red": 0, "draw": 0}

## 起動引数を解釈してCPU設定を決める
##
## 盤面記録を行うかどうかを返す。
func init_batch(new_board: Board) -> bool:
	board = new_board
	rng.randomize()
	var games := 1
	var record := true
	var record_arg := false
	for arg in OS.get_cmdline_user_args():
		# 陣営指定は上書きではなく追加する。
		# --greedy-red --cpu-blue のように組み合わせられる
		if arg == "--cpu-vs-cpu":
			_add_cpu(board.blue)
			_add_cpu(board.red)
		elif arg == "--cpu-blue":
			_add_cpu(board.blue)
		elif arg == "--cpu-red":
			_add_cpu(board.red)
		elif arg == "--greedy-blue":
			_add_greedy(board.blue)
		elif arg == "--greedy-red":
			_add_greedy(board.red)
		elif arg == "--greedy-vs-greedy":
			_add_greedy(board.blue)
			_add_greedy(board.red)
		elif arg == "--greedy-vs-random":
			_add_greedy(board.blue)
			_add_cpu(board.red)
		elif arg == "--random-vs-greedy":
			_add_cpu(board.blue)
			_add_greedy(board.red)
		elif arg.begins_with("--weights-blue="):
			_load_weights(board.blue, arg.trim_prefix("--weights-blue="))
		elif arg.begins_with("--weights-red="):
			_load_weights(board.red, arg.trim_prefix("--weights-red="))
		elif arg.begins_with("--seed="):
			batch_base_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--games="):
			games = maxi(1, int(arg.trim_prefix("--games=")))
		elif arg == "--greedy-debug":
			greedy_debug = true
		elif arg == "--record":
			record_arg = true
		elif arg == "--stack-snapshot-check":
			pass
			#Board.stack_snapshot_check = true
		elif arg == "--card-view":
			Board.card_omit = false
			force_card_view = true
		elif arg == "--profile":
			board.profile_enabled = true
		elif arg == "--log-add":
			force_log = true
		elif arg == "--timer":
			timer_enabled = true
		elif arg == "--no-record":
			record = false
	if batch_index == 0 and batch_remaining == 0:
		batch_remaining = games
	# 連戦の記録省略はCPU同士のときだけ。
	# 人間が参加する対局は盤面記録が学習データになるので常に残す
	if games > 1 and not record_arg and cpu_factions.size() == 2:
		record = false
	if batch_base_seed >= 0:
		rng.seed = batch_base_seed + batch_index
		# 山札シャッフル等の全体乱数も固定して再現可能にする
		seed(batch_base_seed + batch_index)
	# カード省略はCPU同士のときだけ。人間が参加する対局では
	# 付与などの再描画が必要なので、静的変数を明示的に戻す
	Board.card_omit = cpu_factions.size() == 2 and not force_card_view
	# CPU同士では描画待ちで遅くならないようフレーム上限を外す
	if cpu_factions.size() == 2:
		Engine.max_fps = 0
		# 記録もしない連戦ではログ操作を全て省略する
		if not record and not force_log:
			board.log_enabled = false
	if timer_enabled and batch_index == 0:
		batch_start_msec = Time.get_ticks_msec()
	return record

## 陣営ごとのweightsファイルを指定する（新旧対戦用）
##
## パスは res:// からの相対でもよい。
## 例: --weights-blue=ai/weights_0.json
func _load_weights(faction: Faction, path: String) -> void:
	if not path.begins_with("res://"):
		path = "res://" + path
	var network := NetworkParameters.new()
	if network.load_weights(path):
		board.evaluator.networks[faction] = network
		print("weights指定: ", path)
	else:
		push_error("weightsを読めません: " + path)

## CPU陣営に追加する（重複は除く）
func _add_cpu(faction: Faction) -> void:
	if faction not in cpu_factions:
		cpu_factions.append(faction)

## 貪欲CPU陣営に追加する。CPU陣営にも入る
func _add_greedy(faction: Faction) -> void:
	_add_cpu(faction)
	if faction not in greedy_factions:
		greedy_factions.append(faction)

## その陣営をCPUが操作するか
func is_cpu(faction: Faction) -> bool:
	return faction in cpu_factions

## その陣営を貪欲CPUが操作するか
func is_greedy(faction: Faction) -> bool:
	return faction in greedy_factions

## 決闘終了時に DuelManager から呼ばれる
##
## 連戦中なら勝敗を集計してシーンを読み直し、次の対局を始める。
func on_duel_finished(finished_winner: Faction) -> void:
	if batch_remaining <= 1:
		if batch_index > 0:
			_tally(finished_winner)
			var summary := "連戦終了: 青%d勝 赤%d勝 引き分け%d" % [
				batch_wins["blue"], batch_wins["red"],
				batch_wins["draw"],
			]
			board.add_log(summary)
			print(summary)
			if board.profile_enabled:
				Board.print_profile()
			if timer_enabled:
				var elapsed := (
					Time.get_ticks_msec() - batch_start_msec
				) / 1000.0
				print("消費時間: %.1f秒（1戦平均 %.1f秒）" % [
					elapsed, elapsed / maxi(batch_index + 1, 1)
				])
			board.get_tree().quit.call_deferred()
		return
	_tally(finished_winner)
	batch_remaining -= 1
	batch_index += 1
	print("第%d戦終了（残り%d戦）: 青%d勝 赤%d勝 引き分け%d" % [
		batch_index, batch_remaining,
		batch_wins["blue"], batch_wins["red"], batch_wins["draw"],
	])
	# 対局が _ready の中で終わる場合があるため、シーン切替は遅延させる
	# Board単体ではなく、Overlordを含む現在のシーンを読み直す
	board.get_tree().reload_current_scene.call_deferred()

func _tally(finished_winner: Faction) -> void:
	if finished_winner == null:
		batch_wins["draw"] += 1
	elif finished_winner == board.blue:
		batch_wins["blue"] += 1
	else:
		batch_wins["red"] += 1
