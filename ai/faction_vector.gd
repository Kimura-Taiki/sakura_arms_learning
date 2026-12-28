class_name FactionVector
extends RefCounted

var aura: int = 0
var flare: int = 0
var life: int = 0
var vigor: int = 0

var has_shrunk: bool = false
var has_standarded: bool = false
var has_full_powered: bool = false
var terminal: bool = false

var library_count: int = 0
var hand_count: int = 0
var discard_count: int = 0
var played_count: int = 0

var resource: int = 0
var tempo: int = 0
var ap: int = 0
var guard: int = 0
var stock: int = 0

## 眼前構築カードプール全体のカードベクトル。
##
## 自軍視点か敵軍視点かで情報の精度が変わる。 is_enemy で切り分けてね
var card_vectors: Array[CardVector] = []


## is_enemy で敵軍視点情報が取れるよ
func _init(faction: Faction, is_enemy: bool = false) -> void:
	var target: Faction = \
		faction.opposite if is_enemy else faction

	aura = target.aura.sakura
	flare = target.flare.sakura
	life = target.life.sakura
	vigor = target.vigor.vigor

	has_shrunk = target.vigor.has_shrunk
	has_standarded = target.has_standarded
	has_full_powered = target.has_full_powered
	terminal = target.terminal

	library_count = target.get_cards(
		Faction.FCZ.AllyLibrary).size()
	hand_count = target.get_cards(
		Faction.FCZ.AllyHand).size()
	discard_count = target.get_cards(
		Faction.FCZ.AllyDiscard).size()
	played_count = target.get_cards(
		Faction.FCZ.AllyPlayed).size()
	if is_enemy:
		#library_count = target.get_cards(
		#	Faction.FCZ.EnemyLibrary).size()
		#hand_count = target.get_cards(
		#	Faction.FCZ.EnemyHand).size()
		#discard_count = target.get_cards(
		#	Faction.FCZ.EnemyDiscard).size()
		#played_count = target.get_cards(
		#	Faction.FCZ.EnemyPlayed).size()
		card_vectors = create_enemy_card_vectors(faction)
	else:
		#library_count = target.get_cards(
		#	Faction.FCZ.AllyLibrary).size()
		#hand_count = target.get_cards(
		#	Faction.FCZ.AllyHand).size()
		#discard_count = target.get_cards(
		#	Faction.FCZ.AllyDiscard).size()
		#played_count = target.get_cards(
		#	Faction.FCZ.AllyPlayed).size()
		card_vectors = create_ally_card_vectors(faction)

	resource = vigor + hand_count
	tempo = resource + aura
	ap = tempo + flare * 2
	guard = aura + life
	stock = ap + life * 4


## 自軍眼前構築カードプール全体のCardVectorを生成
static func create_ally_card_vectors(
	faction: Faction
) -> Array[CardVector]:
	var result: Array[CardVector] = []
	for megami in faction.megamis:
		result.append_array(_create_ally_megami_card_vectors(
			faction, megami
		))
	return result


## 自軍の女神単位のCardVectorを生成
static func _create_ally_megami_card_vectors(
	faction: Faction, megami: Megami
) -> Array[CardVector]:
	var cards := _ally_zone_cards(faction)
	var result: Array[CardVector] = []
	for texture in megami.card_pool:
		var found := _matched_card_by_texture(cards, texture)
		result.append(CardVector.new(found, found != null))
	_compensate_card_vectors(result)
	return result


## 自軍の閲覧可能領域からカードを収集
static func _ally_zone_cards(faction: Faction) -> Array[Card]:
	var cards: Array[Card] = []
	for zone in [
		Faction.FCZ.AllyLibrary,
		Faction.FCZ.AllyHand,
		Faction.FCZ.AllyUltimate,
		Faction.FCZ.AllyDiscard,
		Faction.FCZ.AllyPlayed,
		Faction.FCZ.AllyEnchant,
	]:
		cards.append_array(faction.get_cards(zone))
	return cards


## 実体カードを検索
static func _matched_card_by_texture(
	cards: Array[Card], texture: String
) -> Card:
	var found: Card = null
	for card in cards:
		if card.texture == texture:
			found = card
			break
	return found


## 固定次元まで空要素を補充
static func _compensate_card_vectors(
	cvs: Array[CardVector]
) -> void:
	assert(cvs.size() <= 25, "女神のカードプールが25枚を超えた")
	for _i in range(25 - cvs.size()):
		cvs.append(CardVector.new(null, false))


## 敵軍眼前構築カードプール全体のCardVectorを生成
static func create_enemy_card_vectors(
	faction: Faction
) -> Array[CardVector]:
	var result: Array[CardVector] = []
	for megami in faction.opposite.megamis:
		result.append_array(_create_enemy_megami_card_vectors(
			faction, megami
		))
	return result


## 敵軍の女神単位のCardVectorを生成
##
## 未知のカードはデッキに存在しないものとして扱う
## 認識済みのカードはデッキに存在するものとして扱う
## 自陣営視点からの敵陣営限定情報なので自陣営を代入
static func _create_enemy_megami_card_vectors(
	faction: Faction, megami: Megami
) -> Array[CardVector]:
	var cards := _enemy_zone_cards(faction)
	var result: Array[CardVector] = []
	for texture in megami.card_pool:
		if not texture in faction.recognized_textures:
			result.append(CardVector.new(null, false))
			continue
		var found := _matched_card_by_texture(cards, texture)
		result.append(CardVector.new(found, true))
	_compensate_card_vectors(result)
	return result


## 敵軍の閲覧可能領域からカードを収集
static func _enemy_zone_cards(faction: Faction) -> Array[Card]:
	var cards: Array[Card] = []
	for zone in [
		Faction.FCZ.EnemyUltimate,
		Faction.FCZ.EnemyPlayed,
		Faction.FCZ.EnemyEnchant,
	]:
		cards.append_array(faction.get_cards(zone))
	return cards


func to_array() -> Array[float]:
	var result: Array[float] = [
		float(aura)/5,
		float(flare)/10,
		float(life)/10,
		float(vigor)/2,
		float(has_shrunk),
		float(has_standarded),
		float(has_full_powered),
		float(terminal),
		float(library_count)/5,
		float(hand_count)/4,
		float(discard_count)/7,
		float(played_count)/7,
		float(resource)/6,
		float(tempo)/11,
		float(ap)/31,
		float(guard)/15,
		float(stock)/51,
	]

	for card_vector in card_vectors:
		result.append_array(card_vector.to_array())

	return result
