
class_name BoardVector
extends RefCounted

var distance: int = 0
var shadow: int = 0
var phase: int = 0
var is_turn_player: bool = false

var ally_vector: FactionVector
var enemy_vector: FactionVector


## 視点陣営から見た盤面ベクトルを生成
func _init(faction: Faction) -> void:
	var board := faction.get_parent() as Board
	assert(board != null, "Factionの親ノードがBoardではない")

	distance = board.distance.sakura
	shadow = board.shadow.sakura
	phase = board.phase
	is_turn_player = board.turn_player == faction

	ally_vector = FactionVector.new(faction)
	enemy_vector = FactionVector.new(faction, true)


func to_array() -> Array[float]:
	var result: Array[float] = [
		float(distance)/10,
		float(shadow)/10,
		float(phase)/4,
		float(is_turn_player),
	]

	result.append_array(ally_vector.to_array())
	result.append_array(enemy_vector.to_array())

	return result
