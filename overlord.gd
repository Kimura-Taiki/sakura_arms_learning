## 上位階梯。盤面描画を担当するBoardを隷下に置き、
## 進行統括・CPU・学習などの制作側の都合を引き受ける
##
## 当座は雛形として、First/Secondボタンの処理だけを持つ。
## CPUまわりと評価の移転は次の段階
class_name Overlord
extends Node

@onready var board: Board = $Board


func _ready() -> void:
	MockSetup.setup_by_duel_setup(board)


func _on_first_button_pressed() -> void:
	board.train_from_shots()
	board.update_eval_label()


func _on_second_button_pressed() -> void:
	board.board_snapshot = BoardSnapshot.load_from_file(
		"res://save/board_snapshot.json"
	)
	board.board_snapshot.restore(board)
