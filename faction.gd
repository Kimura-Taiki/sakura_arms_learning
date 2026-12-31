class_name Faction
extends Control

@onready var params: = $Params
@onready var hand: Fan = $Hand
@onready var ultimate: Fan = $Ultimate
@onready var enchant: CardList = $Enchant
const CARD_SCENE = preload("res://card.tscn")
enum FactionColor {Blue, Red, White}
const FC_NAME_MAP: Dictionary[FactionColor, String] = {
	FactionColor.Blue: "Blue",
	FactionColor.Red: "Red",
	FactionColor.White: "White",
	#FactionColor.Blue: "((青))",
	#FactionColor.Red: "((赤))",
	#FactionColor.White: "((白))",
}
var faction_color: FactionColor = FactionColor.White
## Faction の陣営名
var fc_name: String:
	get:
		return FC_NAME_MAP[faction_color]
enum FSZ {
	FromCard, ToCard,
	AllyAura, AllyFlare, AllyLife,
	EnemyAura, EnemyFlare, EnemyLife,
	Distance, Shadow
}
const FSZ_NAME_MAP: Dictionary[FSZ, String] = {
	FSZ.AllyAura: "自オーラ",
	FSZ.AllyFlare: "自フレア",
	FSZ.AllyLife: "自ライフ",
	FSZ.EnemyAura: "敵オーラ",
	FSZ.EnemyFlare: "敵フレア",
	FSZ.EnemyLife: "敵ライフ",
	FSZ.Distance: "間合",
	FSZ.Shadow: "ダスト",
}
var aura: SakuraZone:
	get:
		return $Params.aura
var flare: SakuraZone:
	get:
		return $Params.flare
var life: SakuraZone:
	get:
		return $Params.life
var vigor: Vigor:
	get:
		return $Params.vigor
enum FCZ {
	AllyLibrary, AllyHand, AllyUltimate,
	AllyDiscard, AllyPlayed, AllyEnchant,
	EnemyLibrary, EnemyHand, EnemyUltimate,
	EnemyDiscard, EnemyPlayed, EnemyEnchant,
}
var board: Board
var opposite: Faction
var fsz_map: Dictionary[FSZ, SakuraZone] = {}
var fcz_map: Dictionary[FCZ, Pile] = {}
## 標準行動をした印
##
## メインフェイズの全力行動ができなくなる
var has_standarded: bool:
	get:
		return $Params/Terminal.has_standarded
## 全力行動をした印
##
## メインフェイズの行動全般ができなくなる
var has_full_powered: bool:
	get:
		return $Params/Terminal.has_full_powered
## 終端を踏んだ印
##
## ターン中にカードの使用と基本動作ができない
var terminal: bool:
	get:
		return $Params/Terminal.terminal
## 宿しているメガミの一覧
var megamis: Array[Megami]
## 対戦相手が構築したデッキについて認識しているカード
##
## 印刷面は容易く変えれないので Card.texture で弁別
var recognized_textures: Array[String] = []

func _ready() -> void:
	$Params/FanSwitch.show_hand. \
	connect(_on_show_hand)
	$Params/FanSwitch.show_ultimate. \
	connect(_on_show_ultimate)
	$Params/Vigor.spend_vigor. \
	connect(_on_spend_vigor)
	$Params.init_default_params()
	_on_show_hand()

func connect_show_cards(
	callback: Callable
) -> void:
	$Params/Library.show_cards.connect(callback)
	$Params/Trash.show_cards.connect(callback)

func _on_show_hand():
	$Hand.show()
	$Ultimate.hide()

func _on_show_ultimate():
	$Hand.hide()
	$Ultimate.show()

func _on_spend_vigor():
	board.action_select.select_cost(null, self)

func init_board(b: Board, o: Faction, c: FactionColor):
	board = b
	opposite = o
	faction_color = c
	if faction_color == FactionColor.Blue:
		$Params.init_blue()
	elif faction_color == FactionColor.Red:
		$Params.init_red()
	fsz_map[FSZ.AllyAura] = aura
	fsz_map[FSZ.AllyFlare] = flare
	fsz_map[FSZ.AllyLife] = life
	fsz_map[FSZ.EnemyAura] = opposite.aura
	fsz_map[FSZ.EnemyFlare] = opposite.flare
	fsz_map[FSZ.EnemyLife] = opposite.life
	fsz_map[FSZ.Distance] = board.distance
	fsz_map[FSZ.Shadow] = board.shadow
	fcz_map[FCZ.AllyLibrary] = $Params/Library/Pile
	fcz_map[FCZ.AllyHand] = $Hand/Pile
	fcz_map[FCZ.AllyUltimate] = $Ultimate/Pile
	fcz_map[FCZ.AllyDiscard] = $Params/Trash/DiscardPile
	fcz_map[FCZ.AllyPlayed] = $Params/Trash/PlayedPile
	fcz_map[FCZ.AllyEnchant] = $Enchant/Pile
	fcz_map[FCZ.EnemyLibrary] = \
	opposite.get_node("Params/Library/Pile")
	fcz_map[FCZ.EnemyHand] = \
	opposite.get_node("Hand/Pile")
	fcz_map[FCZ.EnemyUltimate] = \
	opposite.get_node("Ultimate/Pile")
	fcz_map[FCZ.EnemyDiscard] = \
	opposite.get_node("Params/Trash/DiscardPile")
	fcz_map[FCZ.EnemyPlayed] = \
	opposite.get_node("Params/Trash/PlayedPile")
	fcz_map[FCZ.EnemyEnchant] = \
	opposite.get_node("Enchant/Pile")

func new_card(texture: String) -> Card:
	var t0 := Time.get_ticks_usec()
	var t1 := Time.get_ticks_usec()
	# カード省略時はシーン生成せず、表示を持たないCardを作る
	var card: Card = Card.new() if Board.card_omit \
		else CARD_SCENE.instantiate()
	Board.profile_add(
		"Faction new_card instantiate", Time.get_ticks_usec() - t1
	)
	t1 = Time.get_ticks_usec()
	card.init_by_texture(texture)
	Board.profile_add(
		"Faction new_card texture", Time.get_ticks_usec() - t1
	)
	card.root = card
	card.holder = self
	card.controller = self
	t1 = Time.get_ticks_usec()
	if not Board.card_omit:
		card.card_clicked.connect(board.action_select.select_cost)
		card.enlarge_card.connect(board._on_enlarge_card)
	Board.profile_add(
		"Faction new_card connect", Time.get_ticks_usec() - t1
	)
	Board.profile_add(
		"Faction new_card", Time.get_ticks_usec() - t0
	)
	return card

func add_library(card: Card):
	var old_zone_name := card.zone_name
	$Params.add_library(card)
	$Params.count_again()
	if not card.enlarge_card.is_connected(board._on_enlarge_card):
		card.enlarge_card.connect(board._on_enlarge_card)
	board.add_log(
		card.holder_name+"の『"+card.name(board)+"』は"+
		old_zone_name+"から"+card.zone_name+"へ移動"
	)

func add_discard(card: Card):
	var old_zone_name := card.zone_name
	$Params.add_discard(card)
	$Params.count_again()
	board.add_log(
		card.holder_name+"の『"+card.name(board)+"』は"+
		old_zone_name+"から"+card.zone_name+"へ移動"
	)

func add_played(card: Card):
	var old_zone_name := card.zone_name
	$Params.add_played(card)
	$Params.count_again()
	board.add_log(
		card.holder_name+"の『"+card.name(board)+"』は"+
		old_zone_name+"から"+card.zone_name+"へ移動"
	)

func add_hand(card: Card):
	var old_zone_name := card.zone_name
	$Hand.add_card(card, Card.Zone.Hand)
	$Params.count_again()
	board.add_log(
		card.holder_name+"の『"+card.name(board)+"』は"+
		old_zone_name+"から"+card.zone_name+"へ移動"
	)

func add_ultimate(card: Card, dkd: bool = false):
	var old_zone_name := card.zone_name
	$Ultimate.add_card(card, Card.Zone.Ultimate, dkd)
	board.add_log(
		card.holder_name+"の『"+card.name(board)+"』は"+
		old_zone_name+"から"+card.zone_name+"へ移動"
	)

func add_enchant(card: Card):
	var old_zone_name := card.zone_name
	$Enchant/Pile.add_card(card, Card.Zone.Enchant)
	# Pile.add_card はカードを隠す。付与は盤面に見せるものなので戻す。
	# 試し実行の復元でもここを通るため、復元後に消えない
	if not Board.card_omit:
		card.show()
	$Params.count_again()
	board.add_log(
		card.holder_name+"の『"+card.name(board)+"』は"+
		old_zone_name+"から"+card.zone_name+"へ移動"
	)

## Board.add_nest の転載
##
## ログは本体で取得
func add_nest(card: Card):
	board.add_nest(card)

func hand_arrange_cards():
	$Hand.arrange_cards()

func ultimate_arrange_cards():
	$Ultimate.arrange_cards()

func can_move_sakura(
	from_fsz: FSZ, to_fsz: FSZ, count: int,
) -> bool:
	if fsz_map[from_fsz].sakura < count:
		return false
	if fsz_map[to_fsz].headroom(board) < count:
		return false
	return true

## 基本動作や付与結晶支払いなどの矢印も含まない移動全般
##
## おそらく現在のカードプールの範囲では対人選択が無いので await 不要
func move_sakura(
	from_fsz: FSZ, to_fsz: FSZ, count: int,
	from_card: Card = null, to_card: Card = null,
):
	# 勝敗が決した後の結晶移動は行わない
	if board.winner != null:
		return
	var from_sakura = (
		from_card.sakura if from_card != null
		else fsz_map[from_fsz].sakura
	)
	var to_headroom = (
		99 if to_card != null
		else fsz_map[to_fsz].headroom(board)
	)
	var shift = min(from_sakura, to_headroom, count)

	if shift <= 0:
		return

	if from_card != null:
		from_card.sakura -= shift
	else:
		fsz_map[from_fsz].sakura -= shift

	if to_card != null:
		to_card.sakura += shift
	else:
		fsz_map[to_fsz].sakura += shift

	board.add_log(
		FC_NAME_MAP[faction_color] + "の" +
		(FSZ_NAME_MAP[from_fsz] if from_card == null else
		("『"+from_card.name(board))+"』") +
		"から" +
		(FSZ_NAME_MAP[to_fsz] if to_card == null else
		("『"+to_card.name(board))+"』") +
		"へ桜花結晶が" + str(shift) + "枚移動"
	)
	
	# 勝敗が決したら勝者を記録し、result.jsonへも書く
	# 決闘ループは board.winner を見て終了する
	if life.sakura <= 0:
		board.winner = opposite
		board.save_result(opposite)
		board.add_log(fc_name+"の負け")
	elif opposite.life.sakura <= 0:
		board.winner = self
		board.save_result(self)
		board.add_log(opposite.fc_name+"の負け")

## 矢印効果による桜花結晶移動を担う
##
## 八葉鏡の向こう側や虚魚で両方向になるので await 必須
func arrow_sakura(
	from_fsz: FSZ, to_fsz: FSZ, count: int,
	from_card: Card = null, to_card: Card = null,
):
	move_sakura(from_fsz, to_fsz, count, from_card, to_card)

func get_cards(fcz: FCZ) -> Array[Card]:
	return fcz_map[fcz].get_cards()

## Faction 段階での集中力１増加
##
## ログはここで取る
func add_vigor():
	params.add_vigor()
	board.add_log(fc_name+"の集中力が"+str(vigor.vigor)+"になった")

## Faction 段階での集中力１支払い
func spend_vigor():
	params.spend_vigor()
	board.add_log(fc_name+"は集中力を1支払う")

## Faction 段階での集中力抹消
func clear_vigor():
	params.clear_vigor()
	board.add_log(fc_name+"の集中力が0になった")

## 畏縮する
##
## 利用は稀。大概は畏縮させる intimidate が多用される
func shrink():
	params.shrink()
	board.add_log(fc_name+"は畏縮した")

## 畏縮させる
func intimidate():
	opposite.shrink()

## 標準行動・全力行動・終端の行動制限を解除する
func do_clear_restrictions():
	$Params/Terminal.do_clear_restrictions(board, self)

## 標準行動を選択したフラグを立てる
##
## 標準行動自体はしないので注意
func do_standard_action():
	$Params/Terminal.do_standard_action(board, self)

## 全力行動を選択したフラグを立てる
##
## 全力行動自体はしないので注意
func do_full_power_action():
	$Params/Terminal.do_full_power_action(board, self)

## 終端を得たフラグを立てる
##
## 終端を得た行動自体は阻害しないので注意
func do_terminate():
	$Params/Terminal.do_terminate(board, self)

## 三行動阻害を同時指定。ゲーム上の動きとしては用いず、写真の復元に使う
func init_terminals(hs: bool, hfp: bool, t: bool) -> void:
	$Params/Terminal.init_terminals(hs, hfp, t)

## 山札からカードを１枚引く
##
## コントローラー情報が必要な焦燥処理も便宜的に実装
func draw():
	var pile: Pile = $Params/Library/Pile
	var cards := pile.get_cards()
	if cards.is_empty():
		board.add_log(fc_name+"は焦燥")
		var stats := AttackStats.new()
		stats.aura_damage = 1
		stats.life_damage = 1
		var damage = await board.choice_card(
			stats.get_damage_choices(self), self
		)
		await EffectExecute.new().execute(damage, board)
		return
		#assert(false, "焦燥")
	var pile_top := cards[0]

	add_hand(pile_top)
	#$Value.text = str($Pile.get_card_count())
	board.add_log(
		fc_name+"は『"+pile_top.name(board)+"』を引く"
	)
	#params.draw()

## 再構成ダメージを除いた再構成
func reshuffle():
	board.add_log(fc_name+"は山札の再構成を行う")
	for card in get_cards(Faction.FCZ.AllyDiscard) \
	+get_cards(Faction.FCZ.AllyPlayed):
		add_library(card)
	$Params/Library/Pile.shuffle()

## 対戦相手のカードを覚える命令
##
## 印刷面は容易く変えれないので Card.texture を記憶
func recognize_texture(card: Card) -> void:
	if not card.holder.opposite == self:
		return
	if not recognized_textures.has(card.texture):
		recognized_textures.append(card.texture)
