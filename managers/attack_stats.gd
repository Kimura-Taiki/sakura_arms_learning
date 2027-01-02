## 攻撃が持つ実際の内部属性
##
## 主に対応や残存効果で修正される際に変更される
class_name AttackStats
extends RefCounted
#const AURA_DAMAGE_SCENE := preload(
#	"res://dmgs/aura_damage.tscn"
#)
#const LIFE_DAMAGE_SCENE := preload(
#	"res://dmgs/life_damage.tscn"
#)
const AURA_DAMAGE_PATH := "res://dmgs/aura_damage.tscn"
const LIFE_DAMAGE_PATH := "res://dmgs/life_damage.tscn"
const RESHUFFLE_DAMAGE_PATH := \
"res://dmgs/reshuffle_damage.tscn"
var controller: Faction = null
var appropriate_range: Array[int] = []
var auraless: bool = false
var aura_damage: int = 0
var overcome: bool = false
var lifeless: bool = false
var life_damage: int = 0
## 対応不可判定をする関数群
##
## func(reacting: Card, reacted: Card, board: Board) -> bool:
var reactable_funcs: Array[Callable] = []

## コピー。 RefCounted 継承なので duplicate は無し
func copy() -> AttackStats:
	var stats := AttackStats.new()
	stats.controller = controller
	stats.appropriate_range = appropriate_range.duplicate()
	stats.auraless = auraless
	stats.aura_damage = aura_damage
	stats.overcome = overcome
	stats.lifeless = lifeless
	stats.life_damage = life_damage
	stats.reactable_funcs = reactable_funcs.duplicate()
	return stats

## 純粋なダメージ選択肢群の生成
##
## 焦燥ダメージやえれきてる等を AttackExecute から分離するのが主眼
## よって外部から参照されるのでこの関数は_を付けない
func get_damage_choices(
	recipient: Faction
) -> Array[Card]:
	var cards: Array[Card] = []

	if not auraless and recipient.aura.sakura >= aura_damage:
		cards.append(_new_damage(
			#AURA_DAMAGE_SCENE, aura_damage, recipient
			AURA_DAMAGE_PATH, aura_damage, recipient
		))

	if not lifeless:
		cards.append(_new_damage(
			#LIFE_DAMAGE_SCENE, life_damage, recipient
			LIFE_DAMAGE_PATH, life_damage, recipient
		))

	return cards

## 再構成ダメージ専用コンストラクター
##
## 再構成ダメージを含まないライフダメージを参照する事が多い為
func new_reshuffle_damage(recipient: Faction) -> Card:
	return _new_damage(RESHUFFLE_DAMAGE_PATH, 1, recipient)

## 具体的なダメージ選択肢カードの作成はCardCreatorに任せる
func _new_damage(
	path: String,
	value: int,
	recipient: Faction
) -> Damage:
	return recipient.board.card_creator.new_damage(
		path, value, recipient
	)
