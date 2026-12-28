class_name DamagedEvent
extends Event
## ダメージを生成したカード
var from_card: Card
## 実際のダメージカード
var damage_card: Damage
static func _name_func() -> String:
	return "ダメージの被弾"
## fc: ダメージを生成したカード, dc: 実際のダメージカード
func _init(fc: Card, dc: Damage):
	from_card = fc
	damage_card = dc
