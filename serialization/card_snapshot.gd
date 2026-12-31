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

	return snapshot

## CardSnapshot から具体的に Card 型を復元して返す関数
#func new_restore_card(board: Board) -> Card:
func new_restore_card(faction: Faction) -> Card:
	#var card := CARD_SCENE.instantiate() as Card
	#restore(card, board)
	var card := faction.new_card(texture)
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

	return snapshot


func _sealed_to_dict() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for sealed_card in sealed:
		result.append({
			"faction_color": sealed_card.faction_color,
			"texture": sealed_card.texture,
		})
	return result
