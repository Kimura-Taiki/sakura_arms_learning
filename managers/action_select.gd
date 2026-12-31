class_name ActionSelect
extends Node
const CARD_SCENE = preload("res://card.tscn")
var board: Board
var by_vigor: bool
var ctrl: Faction
var basic_actions: Array[Card]
## プレイするカード
var play_card: Card
## カード消費型行動時の消費するカード。 play_card.root が相当
var action_cost: Card
## 無尽蔵に選択肢 Card 群が増殖しない為の自殺用ストック
var available_actions_stock: Array[Card] = []

## 初期化処理
func init_action_select(new_board: Board) -> void:
	board = new_board
	basic_actions = _init_basic_actions()

## 複製元の基本動作群を準備
func _init_basic_actions() -> Array[Card]:
	var bas := [] as Array[Card]
	for i in range(5):
		var card: Card = CARD_SCENE.instantiate()
		card.init_by_texture(
			"00_kihondousa_"+str(i+1)
		)
		bas.append(card)
	return bas

## ActionSelect の第一段階。手札をクリックした際の処理
##
## 手札全般に掛かる処理なので Board.is_view_mode 中は凍結
## 長期的にはメインフェイズ限定となる可能性が高い
## Board 以外に Faction.new_card でもデフォルト値として参照されている
## 旧 Board._on_card_clicked()
func select_cost(card: Card, faction: Faction = null) -> void:
	if board.is_view_mode:
		return
	_set_by_vigor(card, faction)
	if ctrl != board.turn_player:
		return
	if not _spendable(card):
		return
	for stock in available_actions_stock:
		stock.queue_free()
	var actions := _available_actions()
	if actions.size() == 0:
		return
	_show_actions(actions)
	available_actions_stock = actions

## カード消費型行動か集中力消費型行動かを設定
##
## ついでに ctrl, play_card, action_cost も設定
func _set_by_vigor(card: Card, faction: Faction):
	if card == null:
		if faction == null:
			assert(false, "card も faction も null はダメ")
		ctrl = faction
		by_vigor = true
	else:
		ctrl = card.controller
		by_vigor = false
		play_card = card
		action_cost = card.root

## カードがコストとして使用・消費可能かを返す関数
##
## 集中力(card!=null)は全力・終端以外なら集中力保持でtrue
func _spendable(card: Card) -> bool:
	if ctrl.has_full_powered or ctrl.terminal:
		return false
	if by_vigor:
		return ctrl.vigor.vigor > 0
	if action_cost.zone == Card.Zone.Hand:
		return true
	#if action_cost.zone == Card.Zone.Ultimate:
	#	if not action_cost.usage == Card.UsageState.Unused:
	#		return false
	#	return action_cost.flare_cost(board) <= \
	#	action_cost.controller.flare.sakura
	if action_cost.zone == Card.Zone.Ultimate:
		return card.can_ultimate_play(board)
	return false

## 選択可能な行動一覧
func _available_actions() -> Array[Card]:
	var actions := [] as Array[Card]
	if by_vigor or action_cost.zone != Card.Zone.Ultimate:
		for ba in basic_actions:
			#actions += _basic_action_array(ba, action_cost)
			actions += _basic_action_array(ba)
	if not by_vigor:
		var play_actions := _play_card_array()
		var mid := int(actions.size() / 2.0)
		for i in range(play_actions.size()):
			actions.insert(mid + i, play_actions[i])
		#actions += _play_card_array()
	return actions

## 該当基本動作がプレイ可能かの判断
##
## 現在は基本動作側に設定した can_play を参照
## 選択肢に入らなかった copy は忘れずに queue_free で削除するように
#func _basic_action_array(ba: Card, root: Card) -> Array[Card]:
func _basic_action_array(ba: Card) -> Array[Card]:
	# 複製は重いので、まず複製元のまま can_play を聞く。
	# 基本動作の can_play は controller と盤面を読むだけ
	ba.holder = ctrl
	ba.controller = ctrl
	if not ba.can_play(board):
		return []
	var copy := ba.copy() as Card
	copy.root = copy
	copy.holder = ctrl
	copy.controller = ctrl
	return [copy]

## 該当カードがプレイ可能かの判断
##
## 現在は適正距離含むカード固有の条件に加え全力の発動可否を参照
## 加えて enlarge_card との接続もこの段階で実施
func _play_card_array() -> Array[Card]:
	if not play_card.can_play(board):
		return []
	if play_card.sub_type(board) == Ability.SubType.FullPower:
		if play_card.controller.has_standarded:
			return []
	return [play_card.copy()]

## 選択肢群を CardList に並べて対応誘発を設定する命令
##
## 旧 Board ではここ関連でしか呼ばれない命令だったので移転
func _show_actions(cards: Array[Card]):
	board.get_node("CardList").show_cards(
		cards, _select_action, board._on_enlarge_card,
	)
	board.get_node("SceneBack").show()

## ActionSelect の第二段階。使用法をクリックした際の処理
##
## 手札ではなく CardList から選択している
## 旧 _on_action_clicked()
func _select_action(card: Card) -> void:
	board._on_scene_back()
	var root := card.root as Card
	if root.actual(board) == Ability.Actual.BasicAction:
		#action_cost.holder.add_discard(action_cost)
		#action_cost.holder.hand_arrange_cards()
		#action_cost.controller.do_standard_action()
		_spend_basic_action_cost()
		await basic_action(root)
	elif root.actual(board) == Ability.Actual.Card:
		if card.sub_type(board) == Ability.SubType.FullPower:
			card.controller.do_full_power_action()
		else:
			card.controller.do_standard_action()
		await PlayCard.new().play(
			action_cost, card, board, null
		)
	else:
		assert(false, "基本動作でもカードでもないやつがいる")
	# 行動を終えた盤面を、プレイ回数を増やしてから記録する
	board.action_count += 1
	board.save_snapshot_shot()
	board.request_eval_update()

## 基本動作に必要なコストの支払い
func _spend_basic_action_cost():
	ctrl.do_standard_action()
	if by_vigor:
		ctrl.spend_vigor()
		return
	action_cost.holder.add_discard(action_cost)
	action_cost.holder.hand_arrange_cards()

## 基本動作を命令化
##
## 他のところでも多用するから最終的に ExecuteBasicAction へ独立かな
## 一応、終端による無効化も設定
func basic_action(card: Card):
	if card.controller.terminal:
		return
	board.add_log(
		card.controller_name+"は"+
		"基本動作《"+card.name(board)+"》を行う"
	)
	await card.effect(board)
	board.add_log("")

## CPU用：その陣営の合法な行動を列挙する
##
## 各要素は {"cost": コストのカード（集中力なら null）,
## "action": 使用法のカード}。action は複製なので、
## 実行しなかったものは呼び出し側で queue_free すること。
func enumerate_actions(faction: Faction) -> Array[Dictionary]:
	var t0 := Time.get_ticks_usec()
	var result: Array[Dictionary] = []
	var costs: Array[Card] = []
	var t1 := Time.get_ticks_usec()
	costs.append_array(faction.hand.get_cards())
	costs.append_array(faction.ultimate.get_cards())
	costs.append(null)
	faction.board.profile_add(
		"内訳 append_array", Time.get_ticks_usec() - t1
	)
	for cost in costs:
		t1 = Time.get_ticks_usec()
		_set_by_vigor(cost, faction)
		faction.board.profile_add(
			"内訳 _set_by_vigor", Time.get_ticks_usec() - t1
		)
		if ctrl != board.turn_player:
			continue
		if not _spendable(cost):
			continue
		t1 = Time.get_ticks_usec()
		for action in _available_actions():
			result.append({"cost": cost, "action": action})
		faction.board.profile_add(
			"内訳 _available_actions", Time.get_ticks_usec() - t1
		)
	faction.board.profile_add(
		"行動列挙", Time.get_ticks_usec() - t0
	)
	return result

## CPU用：列挙した行動を1つ実行する
func execute_action(
	faction: Faction, cost: Card, action: Card
) -> void:
	_set_by_vigor(cost, faction)
	await _select_action(action)
