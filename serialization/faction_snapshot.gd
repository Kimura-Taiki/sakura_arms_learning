class_name FactionSnapshot
extends RefCounted

var faction_color: Faction.FactionColor

var aura: int
var flare: int
var life: int
var vigor: int
var has_shrunk: bool
var has_standarded: bool
var has_full_powered: bool
var terminal: bool

## 宿しているメガミのファイル名
var megami_paths: Array[String] = []
## 対戦相手の構築カードについて認識しているテクスチャ
var recognized_textures: Array[String] = []

var library: Array[CardSnapshot] = []
var hand: Array[CardSnapshot] = []
var ultimate: Array[CardSnapshot] = []
var discard: Array[CardSnapshot] = []
var played: Array[CardSnapshot] = []
var enchant: Array[CardSnapshot] = []


static func capture(faction: Faction) -> FactionSnapshot:
	var snapshot := FactionSnapshot.new()

	snapshot.faction_color = faction.faction_color

	snapshot.aura = faction.aura.sakura
	snapshot.flare = faction.flare.sakura
	snapshot.life = faction.life.sakura
	snapshot.vigor = faction.vigor.vigor
	snapshot.has_shrunk = faction.vigor.has_shrunk
	snapshot.has_standarded = faction.has_standarded
	snapshot.has_full_powered = faction.has_full_powered
	snapshot.terminal = faction.terminal

	for megami in faction.megamis:
		snapshot.megami_paths.append(megami.path)
	snapshot.recognized_textures = \
		faction.recognized_textures.duplicate()

	snapshot.library = _capture_cards(
		faction.get_cards(Faction.FCZ.AllyLibrary)
	)
	snapshot.hand = _capture_cards(
		faction.get_cards(Faction.FCZ.AllyHand)
	)
	snapshot.ultimate = _capture_cards(
		faction.get_cards(Faction.FCZ.AllyUltimate)
	)
	snapshot.discard = _capture_cards(
		faction.get_cards(Faction.FCZ.AllyDiscard)
	)
	snapshot.played = _capture_cards(
		faction.get_cards(Faction.FCZ.AllyPlayed)
	)
	snapshot.enchant = _capture_cards(
		faction.get_cards(Faction.FCZ.AllyEnchant)
	)

	return snapshot


static func _capture_cards(cards: Array[Card]) -> Array[CardSnapshot]:
	var snapshots: Array[CardSnapshot] = []

	for card in cards:
		snapshots.append(CardSnapshot.capture(card))

	return snapshots


func restore(faction: Faction) -> void:
	var t0 := Time.get_ticks_usec()
	assert(
		faction.faction_color == faction_color,
		"FactionSnapshotの復元先が異なる陣営です"
	)

	# 数値パラメータ
	var t1 := Time.get_ticks_usec()
	faction.aura.sakura = aura
	faction.flare.sakura = flare
	faction.life.sakura = life
	faction.vigor.vigor = vigor
	faction.vigor.has_shrunk = has_shrunk
	faction.init_terminals(
		has_standarded, has_full_powered, terminal
	)
	Board.profile_add("陣営復元 数値復元", Time.get_ticks_usec() - t1)

	# メガミを復元
	t1 = Time.get_ticks_usec()
	faction.megamis.clear()
	for path in megami_paths:
		faction.megamis.append(Megami.create(path))
	Board.profile_add("陣営復元 メガミ復元", Time.get_ticks_usec() - t1)
	# 敵カードの記憶を復元
	t1 = Time.get_ticks_usec()
	faction.recognized_textures = \
		recognized_textures.duplicate()
	Board.profile_add("陣営復元 敵記憶復元", Time.get_ticks_usec() - t1)

	# 既存カードを片付ける
	t1 = Time.get_ticks_usec()
	_clear_cards(faction)
	Board.profile_add("陣営復元 既存カード片付け", Time.get_ticks_usec() - t1)

	# カードを復元して各Pileへ配置
	t1 = Time.get_ticks_usec()
	_restore_cards(library, faction, faction.add_library)
	_restore_cards(hand, faction, faction.add_hand)
	_restore_cards(ultimate, faction, faction.add_ultimate)
	_restore_cards(discard, faction, faction.add_discard)
	_restore_cards(played, faction, faction.add_played)
	_restore_cards(enchant, faction, faction.add_enchant)
	Board.profile_add("陣営復元 カード再配備", Time.get_ticks_usec() - t1)
	Board.profile_add("陣営復元", Time.get_ticks_usec() - t0)


static func _clear_cards(faction: Faction) -> void:
	for zone in [
		Faction.FCZ.AllyLibrary,
		Faction.FCZ.AllyHand,
		Faction.FCZ.AllyUltimate,
		Faction.FCZ.AllyDiscard,
		Faction.FCZ.AllyPlayed,
		Faction.FCZ.AllyEnchant,
	]:
		for card in faction.get_cards(zone):
			card.get_parent().remove_child(card)
			card.queue_free()


func _restore_cards(
	snapshots: Array[CardSnapshot],
	#board: Board,
	faction: Faction,
	add_card: Callable
) -> void:
	for snapshot in snapshots:
		#var card := snapshot.new_restore_card(board)
		var t0 := Time.get_ticks_usec()
		var card := snapshot.new_restore_card(faction)
		Board.profile_add("レストア new_restore_card", Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		add_card.call(card)
		# Pile.add_cardがdarkenedを上書きするので、配置後に戻す
		card.darkened = snapshot.darkened
		Board.profile_add("レストア add_card", Time.get_ticks_usec() - t0)


## 全ゾーンのカードスナップショット一覧
func all_card_snapshots() -> Array[CardSnapshot]:
	var result: Array[CardSnapshot] = []
	result.append_array(library)
	result.append_array(hand)
	result.append_array(ultimate)
	result.append_array(discard)
	result.append_array(played)
	result.append_array(enchant)
	return result


## FactionSnapshot を辞書型に
##
## from_dict と同期を取るように
func to_dict() -> Dictionary:
	return {
		"faction_color": faction_color,
		"aura": aura,
		"flare": flare,
		"life": life,
		"vigor": vigor,
		"has_shrunk": has_shrunk,
		"has_standarded": has_standarded,
		"has_full_powered": has_full_powered,
		"terminal": terminal,
		"megami_paths": megami_paths,
		"recognized_textures": recognized_textures,
		"library": _cards_to_dict(library),
		"hand": _cards_to_dict(hand),
		"ultimate": _cards_to_dict(ultimate),
		"discard": _cards_to_dict(discard),
		"played": _cards_to_dict(played),
		"enchant": _cards_to_dict(enchant),
	}


static func _cards_to_dict(
	cards: Array[CardSnapshot]
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for card in cards:
		result.append(card.to_dict())
	return result


## 辞書型を FactionSnapshot に
##
## to_dict と同期を取るように
static func from_dict(data: Dictionary) -> FactionSnapshot:
	var snapshot := FactionSnapshot.new()

	snapshot.faction_color = data["faction_color"]
	snapshot.aura = data["aura"]
	snapshot.flare = data["flare"]
	snapshot.life = data["life"]
	snapshot.vigor = data["vigor"]
	snapshot.has_shrunk = data["has_shrunk"]
	snapshot.has_standarded = data["has_standarded"]
	snapshot.has_full_powered = data["has_full_powered"]
	snapshot.terminal = data["terminal"]

	for path in data["megami_paths"]:
		snapshot.megami_paths.append(path)
	for texture in data["recognized_textures"]:
		snapshot.recognized_textures.append(texture)

	snapshot.library = _cards_from_dict(data["library"])
	snapshot.hand = _cards_from_dict(data["hand"])
	snapshot.ultimate = _cards_from_dict(data["ultimate"])
	snapshot.discard = _cards_from_dict(data["discard"])
	snapshot.played = _cards_from_dict(data["played"])
	snapshot.enchant = _cards_from_dict(data["enchant"])

	return snapshot


static func _cards_from_dict(
	cards: Array
) -> Array[CardSnapshot]:
	var result: Array[CardSnapshot] = []

	for card_data in cards:
		result.append(CardSnapshot.from_dict(card_data))

	return result
