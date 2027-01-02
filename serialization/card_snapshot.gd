class_name CardSnapshot
extends RefCounted

const CARD_SCENE: PackedScene = preload("res://card.tscn")

var texture: String
## Card.id。旧形式の記録には無いので-1
var id: int = -1
var zone: Card.Zone
var usage: Card.UsageState
var holder: Faction.FactionColor
var controller: Faction.FactionColor
var darkened: bool
var sakura: int
var has_reaped: bool

## Card.sealed に格納されたカードの識別子
var sealed: Array[SealedCard] = []

## Abilityのスクリプト住所。textureと対応する通常カードでは空
##
## 一般選択肢のように画像と能力が乖離するカードだけ、
## 例外として住所を保存する
var ability_script: String = ""

## Card.target_cardのID。対象が無いカードでは-1
var target_id: int = -1

## Damage固有属性。Damageでないカードでは空・0・false
var damage_scene: String = ""
var damage_value: int = 0
var by_reshuffle: bool = false


## Card実体からスナップショットを作成する
static func capture(card: Card) -> CardSnapshot:
	var snapshot := CardSnapshot.new()

	snapshot.texture = card.texture
	snapshot.id = card.id
	snapshot.zone = card.zone
	snapshot.usage = card.usage
	snapshot.holder = card.holder.faction_color
	snapshot.controller = card.controller.faction_color
	snapshot.darkened = card.darkened
	snapshot.sakura = card.sakura
	snapshot.has_reaped = card.has_reaped

	for sealed_card in card.sealed:
		snapshot.sealed.append(SealedCard.new(
			sealed_card.faction_color, sealed_card.texture
		))

	var script_path: String = \
		card.ability.get_script().resource_path
	if script_path != "res://abilities/a_"+card.texture+".gd":
		snapshot.ability_script = script_path
	if card.target_card != null:
		snapshot.target_id = card.target_card.id
	if card is Damage:
		snapshot.damage_scene = card.scene_file_path
		snapshot.damage_value = card.value
		snapshot.by_reshuffle = card.by_reshuffle

	return snapshot

## CardSnapshot から具体的に Card 型を復元して返す関数
#func new_restore_card(board: Board) -> Card:
func new_restore_card(faction: Faction) -> Card:
	#var card := CARD_SCENE.instantiate() as Card
	#restore(card, board)
	var card: Card
	if damage_scene.is_empty():
		card = faction.new_card(texture)
	else:
		card = faction.board.card_creator.new_damage(
			damage_scene, damage_value, faction
		)
		card.by_reshuffle = by_reshuffle
	restore(card, faction.board)
	if id >= 0:
		faction.board.card_creator.register_restored(card, id)
	return card

## スナップショットの内容をCard実体に復元する
##
## cardは new_card(texture) で初期化済みである前提。
## ここで init_by_texture を重ねて呼ばない
func restore(card: Card, board: Board) -> void:
	card.zone = zone
	card.usage = usage
	card.holder = board.get_faction(holder)
	card.controller = board.get_faction(controller)
	card.darkened = darkened
	card.sakura = sakura
	card.has_reaped = has_reaped

	for sealed_card in sealed:
		card.sealed.append(SealedCard.new(
			sealed_card.faction_color, sealed_card.texture
		))

	if not ability_script.is_empty():
		card.ability = load(ability_script).new() as Ability
	# target_cardの結び直しは、全カード復元後に
	# BoardSnapshot.restoreから relink_target で行う

## target_cardをIDで結び直す
##
## 全カードが復元されてID辞書に登録された後で呼ぶ。
## 復元順序に依存しない為の二段階目
func relink_target(card: Card, board: Board) -> void:
	if target_id >= 0:
		card.target_card = board.card_creator.get_card(target_id)


## JSON用の dict 型を作る
func to_dict() -> Dictionary:
	return {
		"texture": texture,
		"id": id,
		"zone": zone,
		"usage": usage,
		"holder": holder,
		"controller": controller,
		"darkened": darkened,
		"sakura": sakura,
		"has_reaped": has_reaped,
		"sealed": _sealed_to_dict(),
		"ability_script": ability_script,
		"target_id": target_id,
		"damage_scene": damage_scene,
		"damage_value": damage_value,
		"by_reshuffle": by_reshuffle,
	}


## JSON用のDictionaryから復元
static func from_dict(data: Dictionary) -> CardSnapshot:
	var snapshot := CardSnapshot.new()

	snapshot.texture = data["texture"]
	snapshot.id = int(data.get("id", -1))
	snapshot.zone = data["zone"] as Card.Zone
	snapshot.usage = data["usage"] as Card.UsageState
	snapshot.holder = data["holder"] as Faction.FactionColor
	snapshot.controller = \
		data["controller"] as Faction.FactionColor
	snapshot.darkened = data["darkened"]
	snapshot.sakura = data["sakura"]
	snapshot.has_reaped = data["has_reaped"]
	for entry in data["sealed"]:
		snapshot.sealed.append(SealedCard.new(
			entry["faction_color"] as Faction.FactionColor,
			entry["texture"]
		))

	snapshot.ability_script = data.get("ability_script", "")
	snapshot.target_id = int(data.get("target_id", -1))
	snapshot.damage_scene = data.get("damage_scene", "")
	snapshot.damage_value = int(data.get("damage_value", 0))
	snapshot.by_reshuffle = data.get("by_reshuffle", false)

	return snapshot


func _sealed_to_dict() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for sealed_card in sealed:
		result.append({
			"faction_color": sealed_card.faction_color,
			"texture": sealed_card.texture,
		})
	return result
