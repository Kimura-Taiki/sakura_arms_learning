## 手作業プレイ・CPU対局の盤面記録を担当する
##
## 保存先は res://shots/game_{年月日}_{時分秒}/ で、
## 盤面は ss_{ターン数}_{プレイ回数}.json、
## 勝敗は result.json に書く。学習時の教師ラベルになる。
class_name ShotRecorder
extends RefCounted

var board: Board
## 記録を行うか。連戦時は既定で切る（高速化のため）
var enabled: bool = true
## 今回の対局の盤面記録フォルダ
var shots_dir: String = ""

func init_recorder(new_board: Board) -> void:
	board = new_board

## 盤面記録フォルダを未決定に戻す。対局開始時に呼ぶ
func reset_shots_dir() -> void:
	shots_dir = ""

## 今回の対局の盤面記録フォルダを返す
##
## 同じ秒に始まった対局や既存フォルダと重なったら
## 末尾に連番を付けて重複を避ける。
func current_shots_dir() -> String:
	if shots_dir != "":
		return shots_dir
	var now := Time.get_datetime_dict_from_system()
	var base := "res://shots/game_%04d%02d%02d_%02d%02d%02d" % [
		now["year"], now["month"], now["day"],
		now["hour"], now["minute"], now["second"],
	]
	shots_dir = base
	var suffix := 2
	while DirAccess.dir_exists_absolute(shots_dir):
		shots_dir = base + "_" + str(suffix)
		suffix += 1
	return shots_dir

## 現在の盤面を記録する
##
## ターン開始時はプレイ回数0、行動を終える度に
## プレイ回数を増やしてから呼ぶ想定。
func save_snapshot_shot() -> void:
	if not enabled:
		return
	var path := current_shots_dir().path_join(
		"ss_%02d_%02d.json" % [board.turn_count, board.action_count]
	)
	BoardSnapshot.capture(board).save_to_file(path)
	board.add_log("盤面を保存: " + path.get_file())

## 勝敗が決したら対局フォルダへ result.json を書く
##
## 既に書かれていたら上書きしない。
func save_result(winner: Faction) -> void:
	if not enabled:
		return
	var dir := current_shots_dir()
	var path := dir.path_join("result.json")
	if FileAccess.file_exists(path):
		return
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert(file != null, "result.jsonを開けません")
	file.store_string(JSON.stringify({
		"winner": "blue" if winner == board.blue else "red",
	}))
	file.close()
	board.add_log("勝敗を保存: " + winner.fc_name + "の勝ち")
