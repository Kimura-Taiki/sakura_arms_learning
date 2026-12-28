## ダメージ系列効果の処理を統合
##
## Card 非由来のダメージの場合、 source = null で解決
## 再構成ダメージの判定は Damage クラス自体の継承で弁別する予定
class_name DamageReceive
extends RefCounted
var damage: Card
var board: Board
var source: Card

func _init(d: Card, b: Board, s: Card = null):
	damage = d
	board = b
	source = s

func receive():
	await EffectExecute.new().execute(damage, board)
	await board.resolve_triggers(DamagedEvent.new(
		source, damage,
	))
