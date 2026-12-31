## 上位階梯。盤面描画を担当するBoardを隷下に置き、
## 進行統括・CPU・学習などの制作側の都合を引き受ける
##
## 当座は雛形として、First/Secondボタンの処理だけを持つ。
## CPUまわりと評価の移転は次の段階
class_name Overlord
extends Node

@onready var board: Board = $Board
var evaluator := Evaluator.new()


func _enter_tree() -> void:
	$Board.evaluator = evaluator


func _ready() -> void:
	board.eval_update_requested.connect(_on_eval_update_requested)
	if evaluator.load_weights():
		board.add_log("学習済み重みを読み込みました")
	MockSetup.setup_by_duel_setup(board)


func _on_eval_update_requested() -> void:
	# CPU同士の連戦では評価表示を更新しない（高速化）
	if board.cpu_factions.size() == 2:
		return
	board.show_eval_label(
		evaluator.eval_text(board.blue, "青") + "\n"
		+ evaluator.eval_text(board.red, "赤")
	)


func _on_first_button_pressed() -> void:
	board.add_log(evaluator.train_from_shots(board))
	board.request_eval_update()


func _on_second_button_pressed() -> void:
	board.board_snapshot = BoardSnapshot.load_from_file(
		"res://save/board_snapshot.json"
	)
	board.board_snapshot.restore(board)
