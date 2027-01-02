# 34567890123456789012345678901234567890123456789012345678901234567890

## 攻撃処理の段階機械。
##
## 状態はAttackFrameに集め、段階enumで進める。
## 選択待ちの境界で止まれる形にしておくことで、
## 将来のStackSnapshot保存・分岐探索に繋げる。
class_name AttackExecute
extends Node
const Actual = Ability.Actual
const FCZ = Faction.FCZ
const Stage = AttackFrame.Stage
var board: Board
var frame: AttackFrame

func execute(
	new_attack: Attack,
	new_card: Card,
	new_board: Board
) -> void:
	board = new_board
	frame = AttackFrame.new()
	frame.attack = new_attack
	frame.card = new_card
	await _run()

## 段階機械の本体。Doneになるまで段階を進める
func _run() -> void:
	while frame.stage != Stage.Done:
		match frame.stage:
			Stage.ReactionChoice:
				await _stage_reaction_choice()
			Stage.AfterReaction:
				await _stage_after_reaction()
			Stage.DamageChoice:
				await _stage_damage_choice()
			Stage.DamageReceive:
				await _stage_damage_receive()

## 段階: 対応・ダメージ選択
func _stage_reaction_choice() -> void:
	frame.stats = frame.attack.stats(frame.card, board)
	Modifier.apply_all(
		frame.stats, Modifier.collect(board, frame.card), board
	)
	if not frame.attack.in_appropriate_range(frame.card, board):
		_finish("適正距離から逸脱した為に攻撃失敗")
		return
	_add_attack_log()
	frame.first_damages = frame.stats.get_damage_choices(
		frame.card.controller.opposite
	)
	if frame.first_damages.is_empty():
		_finish("ダメージが消滅した為に攻撃失敗")
		return
	_snapshot_check()
	var cards = frame.first_damages + _get_reaction_choices()
	var choiced_card: Card = await board.choice_card(
		cards, frame.card.controller.opposite,
		func(c: Card):
			if c.actual(board) == Actual.Damage:
				await _receive_damage(c)
			else:
				await PlayCard.new().play(
					c.root, c, board, frame.card
				)
				# 対応後の攻撃継続は近似: 打ち消されなければ
				# 元のダメージを受けるものとして評価する
				if not c.cancelable(board, frame.card) \
						and not frame.first_damages.is_empty():
					await _receive_damage(frame.first_damages[0])
	)
	_add_react_log(choiced_card, cards)
	frame.chosen = choiced_card
	board.add_pseudo(choiced_card)
	if choiced_card.actual(board) == Actual.Damage:
		frame.stage = Stage.DamageReceive
		return
	frame.stage = Stage.AfterReaction

## 2b検証: 選択直前で盤面とフレームを保存し、即復元して続行する
##
## --stack-snapshot-check のときだけ動く。復元後に通常通り
## 進んで同じ結果になるかを見るための経路
func _snapshot_check() -> void:
	if not Board.stack_snapshot_check:
		return
	var board_snapshot := BoardSnapshot.capture(board)
	var frame_dict := frame.to_dict()
	board_snapshot.restore(board)
	frame = AttackFrame.from_dict(frame_dict, board)


## 段階: 対応解決と攻撃継続判定
func _stage_after_reaction() -> void:
	var choiced_card := frame.chosen
	board.add_log("")
	board.add_log(choiced_card.controller_name + "の対応")
	await PlayCard.new().play(
		choiced_card.root,
		choiced_card,
		board,
		frame.card,
	)
	if choiced_card.cancelable(board, frame.card):
		_finish("打ち消された為に攻撃失敗")
		return
	frame.stats = frame.attack.stats(frame.card, board)
	Modifier.apply_all(
		frame.stats,
		Modifier.collect(board, frame.card, choiced_card),
		board
	)
	if not frame.attack.unavoidable(frame.card, board) and \
			not frame.attack.in_appropriate_range(frame.card, board):
		_finish("適正距離から逸脱した為に攻撃失敗")
		return
	frame.second_damages = frame.stats.get_damage_choices(
		frame.card.controller.opposite
	)
	if frame.second_damages.is_empty():
		_finish("ダメージが消滅した為に攻撃失敗")
		return
	frame.stage = AttackFrame.Stage.DamageChoice

## 段階: 2回目のダメージ選択
func _stage_damage_choice() -> void:
	_snapshot_check()
	var choiced_card: Card = await board.choice_card(
		frame.second_damages, frame.card.controller.opposite,
		func(c: Card): await _receive_damage(c)
	)
	_add_react_log(choiced_card, frame.second_damages)
	if choiced_card.actual(board) != Actual.Damage:
		assert(false, "Damage 以外がここに来る筈はない")
	frame.chosen = choiced_card
	board.add_pseudo(choiced_card)
	frame.stage = Stage.DamageReceive

func execute_temporary(
	textures: Array[String], source: Card, new_board: Board
) -> void:
	board = new_board
	var reverse_textures := textures.duplicate()
	reverse_textures.reverse()
	var attack_cards: Array[Card] = []
	for texture in reverse_textures:
		var attack_card := source.controller.new_card(texture)
		attack_cards.append(attack_card)
		attack_card.zone = Card.Zone.Outside
		board.add_nest(attack_card)
	for _i in attack_cards.size():
		var pop_card: Card = attack_cards.pop_back()
		pop_card.context = Context.new()
		var atk = pop_card.ability as Attack
		await AttackExecute.new().execute(
			atk, pop_card, board
		)
		pop_card.queue_free()

func _add_attack_log():
	board.add_log(
		frame.card.controller_name+"の"+\
		"『"+frame.card.name(board)+
		"』からの攻撃『"+str(frame.stats.aura_damage)+"/"+
		str(frame.stats.life_damage)+", "+
		str(frame.stats.appropriate_range[0])+"-"+
		str(frame.stats.appropriate_range[-1])+"』"
	)

func _add_react_log(choiced: Card, options: Array[Card]):
	board.add_log(
		choiced.controller_name+"は以下から『"+
		choiced.name(board)+"』で対応"
	)
	for option in options:
		board.add_log(" - 『"+option.name(board)+"』")

# 
func _get_reaction_choices() -> Array[Card]:
	if frame.card.context.as_reaction:
		return []
	var reactions: Array[Card] = []
	for c in \
	frame.card.controller.get_cards(FCZ.EnemyHand)+ \
	frame.card.controller.get_cards(FCZ.EnemyUltimate):
		if c.controller.terminal:
			continue
		if c.sub_type(board) != Ability.SubType.Reaction:
			continue
		if c.is_ultimate(board) and (c.flare_cost(board) \
		> c.controller.flare.sakura or c.usage != \
		Card.UsageState.Unused):
			continue
		if not c.can_play(board):
			continue
		var reactable := true
		for rf in frame.stats.reactable_funcs:
			if not rf.call(c, frame.card, board):
				reactable = false
				break
		if not reactable:
			continue
		reactions.append(c)
	return reactions

## 段階: 実際のダメージ被弾
##
## ダメージ誘発のトリガーとなり、主に隙伏せに使われる
## 森羅判証の誘発や晴舞台のような単純ダメージとの統合の為に
## 一部処理を DamageReceive へ独立させた
func _stage_damage_receive() -> void:
	var damage = frame.chosen as Damage
	await DamageReceive.new(damage, board, frame.card).receive()
	await frame.attack.after_damage(damage, frame.card, board)
	_finish()

## 実際にダメージを受ける処理
##
## ダメージ誘発のトリガーとなり、主に隙伏せに使われる
## 森羅判証の誘発や晴舞台のような単純ダメージとの統合の為に
## 一部処理を DamageReceive へ独立させた
func _receive_damage(damage: Card):
	await DamageReceive.new(damage, board, frame.card).receive()
	#await EffectExecute.new().execute(damage, board)
	#await board.resolve_triggers(DamagedEvent.new(
	#	card, damage,
	#))
	await frame.attack.after_damage(damage, frame.card, board)

## 攻撃処理の終了。ログと後片付けをしてDoneへ移る
func _finish(message: String = "") -> void:
	if not message.is_empty():
		board.add_log(message)
	_destroy_options()
	frame.stage = Stage.Done


## 生成した選択肢群候補を根こそぎ抹消するデストラクター
func _destroy_options():
	for d in frame.first_damages + frame.second_damages:
		board.remove_pseudo(d)
		d.queue_free()
