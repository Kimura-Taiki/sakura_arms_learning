class_name StartPhase
extends RefCounted
var board: Board
var tp: Faction:
	get:
		return board.turn_player

## ４つの開始フェイズ既定処理を順に行う
func execute(b: Board):
	board = b
	board.add_log(" ---------------- ")
	board.add_log(tp.fc_name+"の開始フェイズ")
	board.add_log(" ---------------- ")
	_gain_vigor()
	await _reap_enchant()
	await _choice_reshuffle_or_not()
	await _draw()
	#board.add_log("")
	#pass

## ⅰ： ターンプレイヤーは集中力を１得る
func _gain_vigor():
	tp.add_vigor()

## ⅱ： ＜付与札＞から１ずつ結晶を刈り取る
func _reap_enchant():
	await board.resolve_triggers(EnchantReapEvent.new())

## ⅲ： ターンプレイヤーは山札の再構成を１回行ってもよい
func _choice_reshuffle_or_not():
	await board.effect_by_textures(
		["00_x_damaged_reshuffle", "00_x_pass"], tp
	)

## ⅳ： ターンプレイヤーはカードを２枚引く
func _draw():
	await tp.draw()
	await tp.draw()
