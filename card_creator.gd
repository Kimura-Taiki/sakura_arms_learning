## カード生成の一元管理と、IDからカードを引く辞書
##
## 生成経路は3種（現物カード、基本動作カード、複製）。
## IDの唯一性を守るため、生成はここを通す。
## 辞書は弱い参照で持ち、最終参照になって解放を妨げない。
## 死んだ参照は生成枚数ごとに掃除する
class_name CardCreator
extends RefCounted

const CARD_SCENE = preload("res://card.tscn")
## 死んだ参照を掃除する生成枚数の間隔
const CLEANUP_INTERVAL := 1000

var board: Board
var next_id: int = 1
## ID -> WeakRef(Card)
var cards_by_id: Dictionary = {}
var created_since_cleanup: int = 0


func init_creator(new_board: Board) -> void:
	board = new_board


## 現物カードを生成する（旧 Faction.new_card）
func new_card(faction: Faction, texture: String) -> Card:
	var card: Card = Card.new() if Board.card_omit \
		else CARD_SCENE.instantiate()
	card.init_by_texture(texture)
	card.root = card
	card.holder = faction
	card.controller = faction
	if not Board.card_omit:
		card.card_clicked.connect(board.action_select.select_cost)
		card.enlarge_card.connect(board._on_enlarge_card)
	_register(card)
	return card


## 基本動作カードを生成する（旧 ActionSelect の直接生成）
func new_basic_action(index: int) -> Card:
	var card: Card = CARD_SCENE.instantiate()
	card.init_by_texture("00_kihondousa_" + str(index + 1))
	_register(card)
	return card


## カードを複製する（旧 Card.copy の入口）
##
## 複製は写しなので、元のIDは引き継がず新しいIDを振る
func copy_card(card: Card) -> Card:
	var dpl := card.copy_without_id()
	_register(dpl)
	return dpl


## ダメージ選択肢カードを生成する（旧 AttackStats._new_damage）
func new_damage(path: String, value: int, recipient: Faction) -> Damage:
	var scene := load(path) as PackedScene
	assert(scene != null, "Damage scene の読み込み失敗: " + path)
	var dmg := scene.instantiate() as Damage
	dmg.value = value
	dmg.holder = recipient
	dmg.controller = recipient
	dmg.root = dmg
	_register(dmg)
	return dmg


## IDからカードを引く。解放済みなら null
func get_card(id: int) -> Card:
	var ref: WeakRef = cards_by_id.get(id)
	if ref == null:
		return null
	return ref.get_ref() as Card


## 復元されたカードを既存IDで登録する
func register_restored(card: Card, id: int) -> void:
	card.id = id
	cards_by_id[id] = weakref(card)
	next_id = maxi(next_id, id + 1)


func _register(card: Card) -> void:
	card.id = next_id
	next_id += 1
	cards_by_id[card.id] = weakref(card)
	created_since_cleanup += 1
	if created_since_cleanup >= CLEANUP_INTERVAL:
		_cleanup()


## 弱い参照しか残っていないキーを辞書から除く
func _cleanup() -> void:
	created_since_cleanup = 0
	var dead: Array = []
	for id in cards_by_id:
		if cards_by_id[id].get_ref() == null:
			dead.append(id)
	for id in dead:
		cards_by_id.erase(id)
