## 封印領域のカードの識別子
##
## 論破・完全論破・いんだすとりあが封印領域を参照するためのもの。
## 長期的に安定して保持する属性なので、Contextではなく
## Card.sealed に属する。陣営色+textureで弁別する
class_name SealedCard
extends RefCounted

var faction_color: Faction.FactionColor
var texture: String


func _init(
	new_faction_color: Faction.FactionColor,
	new_texture: String
) -> void:
	faction_color = new_faction_color
	texture = new_texture
