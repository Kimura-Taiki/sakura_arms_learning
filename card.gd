class_name Card
extends Control
## 生存 Card 数を数える為の配列
static var instances: Array[WeakRef] = []
var ability: Variant = preload(
	"res://abilities/ability.gd"
).new()
enum Zone {
	Library, Played, Discard, Enchant, Hand,
	Ultimate, Additional, Sealed, Playing,
	Attacking, Outside, Pseudo,
}
const ZONE_NAME_MAP: Dictionary[Zone, String] = {
	Zone.Library: "＜山札＞",
	Zone.Played: "＜捨て札＞",
	Zone.Discard: "＜伏せ札＞",
	Zone.Enchant: "＜付与＞",
	Zone.Hand: "＜手札＞",
	Zone.Ultimate: "＜切札＞",
	Zone.Additional: "＜追加札＞",
	Zone.Sealed: "＜封印＞",
	Zone.Playing: "＜使用中＞",
	Zone.Attacking: "＜攻撃中＞",
	Zone.Pseudo: "＜擬似＞",
	Zone.Outside: "＜ゲーム外＞",
}
@export var zone: Zone = Zone.Hand
enum UsageState {Unused, InUse, Devoted}
const USAGE_NAME_MAP: Dictionary[UsageState, String] = {
	UsageState.Unused: "未使用",
	UsageState.InUse: "使用中",
	UsageState.Devoted: "使用済"
}
@export var usage: UsageState = UsageState.Unused:
	set(value):
		var t0 := Time.get_ticks_usec()
		usage = value
		if has_node("Darkened") and not Board.card_omit:
			if usage == UsageState.Devoted:
				$Darkened.show()
			else:
				$Darkened.hide()
		Board.profile_add("Card setter表示", Time.get_ticks_usec() - t0)
var holder: Faction
var controller: Faction
var opposite: Faction:
	get:
		return controller.opposite
@export var root: Card
## 効果の対象カード。一般選択肢が発生源カードを指すのに使う
##
## root（現物カード）とは別物。Abilityに属性を持たせない為に
## 参照はCard側に置く
var target_card: Card
@export var darkened: bool = false:
	set(value):
		var t0 := Time.get_ticks_usec()
		darkened = value
		if has_node("Darkened") and not Board.card_omit:
			if darkened:
				$Darkened.show()
			else:
				$Darkened.hide()
		Board.profile_add("Card setter表示", Time.get_ticks_usec() - t0)
@export var texture: String = "00_hajimari_a_n_1":
	set(value):
		var t0 := Time.get_ticks_usec()
		texture = value
		if has_node("TextureRect") and not Board.card_omit:
			$TextureRect.texture = load(
				"res://cards/" + value + ".png"
			)
		Board.profile_add("Card texture設定", Time.get_ticks_usec() - t0)
## カードが保有している桜花結晶数
##
## 基本は付与の納だが一部切札がカウント用に保持している
@export var sakura: int = 0:
	set(value):
		var t0 := Time.get_ticks_usec()
		sakura = value
		if has_node("Charge") and not Board.card_omit:
			$Charge/Value.text = str(sakura)
			if sakura > 0:
				$Charge.show()
			else:
				$Charge.hide()
		Board.profile_add("Card setter表示", Time.get_ticks_usec() - t0)
## カードが保有している種結晶数
##
## 後々描画処理が入るが今は生数値
@export var seed: int = 0
## 付与が開始フェイズの結晶支払いをしたか否か
@export var has_reaped: bool = false
var context: Context

## 盤面内で一意な識別子。CardCreatorが振る。未割り当ては-1
var id: int = -1

## 封印領域のカード群。長期保持する属性なのでCardに属する
var sealed: Array[SealedCard] = []
## Card.controller の陣営名
var controller_name: String:
	get:
		return controller.fc_name
## Card.holder の陣営名
var holder_name: String:
	get:
		return holder.fc_name
## Card.zone の領域名
var zone_name: String:
	get:
		return ZONE_NAME_MAP[zone]
## 手札・切札・選択領域のカードを選択した事を示す信号
##
## 左クリックを想定
signal card_clicked(card: Card)
## カードの拡大表示を要求する信号
##
## 右クリック長押しを想定
signal enlarge_card(card: Card, enlarged: bool)

## 解放漏れ Card の有無を把握する為の _init 命令
func _init():
	instances.append(weakref(self))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT \
		and event.pressed:
			card_clicked.emit(self)
		if event.button_index == MOUSE_BUTTON_RIGHT:
			enlarge_card.emit(self, event.pressed)

## 具体的な生存 Card 数を返す関数
static func get_instance_count() -> int:
	var alive: Array[WeakRef] = []

	for ref in instances:
		if is_instance_valid(ref.get_ref()):
			alive.append(ref)

	instances = alive
	return instances.size()
## queue_freeの予約自体を計測する（実際の解放はフレーム終わり）
func queue_free_profiled() -> void:
	var t0 := Time.get_ticks_usec()
	queue_free()
	Board.profile_add("Card queue_free予約", Time.get_ticks_usec() - t0)

func init_by_texture(new_texture: String):
	var t0 := Time.get_ticks_usec()
	self.texture = new_texture
	self.ability = load(
		"res://abilities/a_"+new_texture+".gd"
	).new() as Ability
	Board.profile_add("Card init_by_texture", Time.get_ticks_usec() - t0)

## 複製する。ID割り当てはCardCreatorを通す
func copy() -> Card:
	if controller != null and controller.board != null:
		return controller.board.card_creator.copy_card(self)
	return copy_without_id()


func copy_without_id() -> Card:
	if Board.card_omit:
		return copy_light()
	var t0 := Time.get_ticks_usec()
	var dpl = self.duplicate() as Card
	Board.profile_add("Card duplicate", Time.get_ticks_usec() - t0)
	dpl.ability = self.ability
	dpl.root = root
	dpl.target_card = target_card
	dpl.holder = holder
	dpl.controller = controller
	if controller != null:
		t0 = Time.get_ticks_usec()
		dpl.enlarge_card.connect(
			controller.board._on_enlarge_card
		)
		Board.profile_add("Card シグナル接続", Time.get_ticks_usec() - t0)
	if context is Context:
		dpl.context = context.shallow_copy()
	for sealed_card in sealed:
		dpl.sealed.append(SealedCard.new(
			sealed_card.faction_color, sealed_card.texture
		))
	return dpl

## 表示を持たない軽量複製。候補列挙と試し実行用
func copy_light() -> Card:
	var t0 := Time.get_ticks_usec()
	# Damage等のサブクラスを保つため、自分のスクリプトから作る
	var dpl: Card = get_script().new()
	dpl.ability = ability
	dpl.texture = texture
	dpl.zone = zone
	dpl.usage = usage
	dpl.darkened = darkened
	dpl.sakura = sakura
	dpl.seed = seed
	dpl.has_reaped = has_reaped
	dpl.root = root
	dpl.target_card = target_card
	dpl.holder = holder
	dpl.controller = controller
	if context is Context:
		dpl.context = context.shallow_copy()
	for sealed_card in sealed:
		dpl.sealed.append(SealedCard.new(
			sealed_card.faction_color, sealed_card.texture
		))
	if self is Damage:
		(dpl as Damage).value = (self as Damage).value
		(dpl as Damage).by_reshuffle = (self as Damage).by_reshuffle
	Board.profile_add("Card 軽量複製", Time.get_ticks_usec() - t0)
	return dpl

func name(board: Board) -> String:
	return self.ability.name(self, board)

func default_name() -> String:
	return self.ability.default_name()

func is_ultimate(board: Board) -> bool:
	return self.ability.is_ultimate(self, board)

func default_is_ultimate() -> bool:
	return self.ability.default_is_ultimate()

func type(board: Board) -> Ability.Type:
	return self.ability.type(self, board)

func sub_type(board: Board) -> Ability.SubType:
	return self.ability.sub_type(self, board)

func actual(board: Board) -> Ability.Actual:
	return self.ability.actual(self, board)

func can_play(board: Board) -> bool:
	return self.ability.can_play(self, board)

## 手札プレイと対応プレイで同条件がダブったので Card 側に分離
func can_ultimate_play(board: Board) -> bool:
	if flare_cost(board) > self.controller.flare.sakura \
	or usage != UsageState.Unused:
		return false
	return can_play(board)

## can_play のシグネチャーを汚したくなかったのでフレア計算を分離
func flare_cost(board: Board) -> int:
	return self.ability.flare_cost(self, board)

func effect(board: Board):
	await self.ability.effect(self, board)

## 展開中の攻撃数値修正一覧
func ongoing_modifiers(board: Board) -> Array[Modifier]:
	return self.ability.ongoing_modifiers(self, board)

## 使用済の攻撃数値修正一覧
func devoted_modifiers(board: Board) -> Array[Modifier]:
	return self.ability.devoted_modifiers(self, board)

## 対応したカードによる攻撃数値修正
func reacting_modifiers(board: Board) -> Array[Modifier]:
	return self.ability.reacting_modifiers(self, board)

## 該当誘発イベントを Card 形式で採集する関数
func get_trigger_cards(
	board: Board, event: Event
) -> Array[Card]:
	return ability.get_trigger_cards(self, board, event)

## 対応した攻撃を打ち消せるかを判断する関数
func cancelable(board: Board, reacted: Card) -> bool:
	return ability.cancelable(board, self, reacted)
