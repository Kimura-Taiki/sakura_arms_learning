class_name BoardSnapshot
extends RefCounted
const SAVE_PATH := "user://board_snapshot.json"

var turn_player: Faction.FactionColor
var turn_count: int
var action_count: int
var phase: Board.Phase
var log_rows: Array[String]

var distance: int
var shadow: int

var blue: FactionSnapshot
var red: FactionSnapshot

## 使用中・攻撃中カード（Board.$Nest）のスナップショット
var nest: Array[CardSnapshot] = []

## 擬似カード（Board.pseudo_cards）のスナップショット
var pseudo: Array[CardSnapshot] = []


static func capture(board: Board) -> BoardSnapshot:
	var snapshot := BoardSnapshot.new()

	snapshot.turn_player = board.turn_player.faction_color
	snapshot.turn_count = board.turn_count
	snapshot.action_count = board.action_count
	snapshot.phase = board.phase
	snapshot.log_rows = board.get_all()

	snapshot.distance = board.distance.sakura
	snapshot.shadow = board.shadow.sakura

	snapshot.blue = FactionSnapshot.capture(board.blue)
	snapshot.red = FactionSnapshot.capture(board.red)
	for card in board.nest.get_cards():
		snapshot.nest.append(CardSnapshot.capture(card))
	for card in board.get_pseudo_cards():
		snapshot.pseudo.append(CardSnapshot.capture(card))

	return snapshot


func restore(board: Board) -> void:
	# 既存の盤面と陣営の対応を確認
	assert(
		board.blue.faction_color == Faction.FactionColor.Blue,
		"Boardの青陣営が正しく初期化されていません"
	)
	assert(
		board.red.faction_color == Faction.FactionColor.Red,
		"Boardの赤陣営が正しく初期化されていません"
	)

	# 共有パラメータ
	board.distance.sakura = distance
	board.shadow.sakura = shadow

	# 陣営ごとの状態
	#blue.restore(board.blue)
	#red.restore(board.red)
	blue.restore(board.blue)
	red.restore(board.red)

	_restore_nest(board)
	_restore_pseudo(board)

	# 二段階目：全カードが揃ってからtarget_cardを結び直す
	var all_snapshots: Array[CardSnapshot] = []
	all_snapshots.append_array(blue.all_card_snapshots())
	all_snapshots.append_array(red.all_card_snapshots())
	all_snapshots.append_array(nest)
	all_snapshots.append_array(pseudo)
	for card_snapshot in all_snapshots:
		if card_snapshot.target_id < 0:
			continue
		var card := board.card_creator.get_card(card_snapshot.id)
		if card != null:
			card_snapshot.relink_target(card, board)

	# ターン情報
	board.turn_player = _get_faction(board, turn_player)
	board.turn_count = turn_count
	board.action_count = action_count
	board.phase = phase
	board.end_button_change()
	board.set_all(log_rows)
	#board.add_log("盤面読込")


## Nestの使用中・攻撃中カードを復元する
func _restore_nest(board: Board) -> void:
	for card in board.nest.get_cards():
		card.get_parent().remove_child(card)
		card.queue_free()
	for card_snapshot in nest:
		var faction := _get_faction(board, card_snapshot.controller)
		var card := card_snapshot.new_restore_card(faction)
		board.nest.add_card(card, card.zone)


## 擬似カードを復元する
func _restore_pseudo(board: Board) -> void:
	for card in board.get_pseudo_cards():
		card.queue_free()
	board.pseudo_cards.clear()
	for card_snapshot in pseudo:
		var faction := _get_faction(board, card_snapshot.controller)
		var card := card_snapshot.new_restore_card(faction)
		board.add_pseudo(card)


static func _get_faction(
	board: Board,
	color: Faction.FactionColor
) -> Faction:
	match color:
		Faction.FactionColor.Blue:
			return board.blue
		Faction.FactionColor.Red:
			return board.red
		_:
			assert(false, "ターンプレイヤーにWhiteは指定できません")
			return board.blue


func _nest_to_dict() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card_snapshot in nest:
		result.append(card_snapshot.to_dict())
	return result


func _pseudo_to_dict() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card_snapshot in pseudo:
		result.append(card_snapshot.to_dict())
	return result


## スナップショット保存用ファイルを作成
##
## 保存先フォルダが無ければ作る
func save_to_file(path: String = SAVE_PATH) -> void:
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert(file != null, "スナップショット保存ファイルを開けません")

	var json_text := JSON.stringify(to_dict(), "\t")
	file.store_string(json_text)
	file.close()

	print(
		"Snapshot保存: ", path, " (",
		FileAccess.get_file_as_bytes(path).size(), " bytes)"
	)

## スナップショット保存用ファイルから復元
static func load_from_file(path: String) -> BoardSnapshot:
	if not FileAccess.file_exists(path):
		push_error("スナップショット保存ファイルが存在しません")
		return null

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("スナップショット保存ファイルを開けません")
		return null

	var json_text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var error := json.parse(json_text)

	if error != OK:
		push_error(
			"JSON解析エラー: %s (行 %d)"
			% [json.get_error_message(), json.get_error_line()]
		)
		return null

	if not json.data is Dictionary:
		push_error("スナップショットのJSON形式が不正です")
		return null

	return from_dict(json.data)

## BoardSnapshot を辞書型に
##
## from_dict と同期を取るように
func to_dict() -> Dictionary:
	return {
		"turn_player": turn_player,
		"turn_count": turn_count,
		"action_count": action_count,
		"phase": phase,
		"log_rows": log_rows,
		"distance": distance,
		"shadow": shadow,
		"blue": blue.to_dict(),
		"red": red.to_dict(),
		"nest": _nest_to_dict(),
		"pseudo": _pseudo_to_dict(),
	}

## 辞書型を BoardSnapshot に
##
## to_dict と同期を取るように
static func from_dict(data: Dictionary) -> BoardSnapshot:
	var snapshot := BoardSnapshot.new()

	snapshot.turn_player = data["turn_player"] as Faction.FactionColor
	snapshot.turn_count = data["turn_count"]
	snapshot.action_count = data["action_count"]
	snapshot.phase = data["phase"] as Board.Phase
	snapshot.log_rows.assign(data["log_rows"])

	snapshot.distance = data["distance"]
	snapshot.shadow = data["shadow"]

	snapshot.blue = FactionSnapshot.from_dict(data["blue"])
	snapshot.red = FactionSnapshot.from_dict(data["red"])
	for entry in data.get("nest", []):
		snapshot.nest.append(CardSnapshot.from_dict(entry))
	for entry in data.get("pseudo", []):
		snapshot.pseudo.append(CardSnapshot.from_dict(entry))

	return snapshot
