class_name AttackExecute
extends Node
#const AURA_DAMAGE_SCENE := preload(
#	"res://dmgs/aura_damage.tscn"
#)
#const LIFE_DAMAGE_SCENE := preload(
#	"res://dmgs/life_damage.tscn"
#)
var attack: Attack
var board: Board
var card: Card
var stats: AttackStats
## 初回の被弾対応で生成されたダメージ群
var first_damages: Array[Card]
## 対応後の被弾対応で生成されたダメージ群
var second_damages: Array[Card]

func execute(
	new_attack: Attack, new_card: Card, new_board: Board
) -> void:
	attack = new_attack
	card = new_card
	board = new_board
	#stats = attack.stats(card, board)
	first_damages = []
	second_damages = []
	_apply_modifiers(_modifiers())
	if not attack.in_appropriate_range(card, board):
		board.add_log("適正距離から逸脱した為に攻撃失敗")
		return
	_add_attack_log()
	first_damages = stats.get_damage_choices(
		card.controller.opposite
	)
	if first_damages.is_empty():
		board.add_log("ダメージが消滅した為に攻撃失敗")
		_destroy_options()
		return
	var cards = first_damages+_get_reaction_choices()
	var choiced_card: Card = await board.choice_card(
		cards, card.controller.opposite,
		func(c: Card):
			if c.actual(board) == Ability.Actual.Damage:
				await _receive_damage(c)
			else:
				await PlayCard.new().play(
					c.root, c, board, card
				)
				# 対応後の攻撃継続は近似: 打ち消されなければ
				# 元のダメージを受けるものとして評価する
				if not c.cancelable(board, card) \
						and not first_damages.is_empty():
					await _receive_damage(first_damages[0])
	)
	_add_react_log(choiced_card, cards)
	if choiced_card.actual(board) == Ability.Actual.Damage:
		await _receive_damage(choiced_card)
		_destroy_options()
		return
	board.add_log("")
	board.add_log(choiced_card.controller_name+"の対応")
	await PlayCard.new().play(
		choiced_card.root,
		choiced_card,
		board,
		card,
	)
	card.context.reacting_card = choiced_card
	if choiced_card.cancelable(board, card):
		board.add_log("打ち消された為に攻撃失敗")
		_destroy_options()
		return
	_apply_modifiers(_modifiers(choiced_card))
	if not attack.unavoidable(card, board) and \
	not attack.in_appropriate_range(card, board):
		board.add_log("適正距離から逸脱した為に攻撃失敗")
		_destroy_options()
		return
	second_damages = stats.get_damage_choices(
		card.controller.opposite
	)
	if second_damages.is_empty():
		board.add_log("ダメージが消滅した為に攻撃失敗")
		_destroy_options()
		return
	choiced_card = await board.choice_card(
		second_damages, card.controller.opposite,
		func(c: Card): await _receive_damage(c)
	)
	_add_react_log(choiced_card, second_damages)
	if choiced_card.actual(board) != Ability.Actual.Damage:
		assert(false, "Damage 以外がここに来る筈はない")
	await _receive_damage(choiced_card)
	_destroy_options()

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
		card.controller_name+"の"+"『"+card.name(board)+
		"』からの攻撃『"+str(stats.aura_damage)+"/"+
		str(stats.life_damage)+", "+
		str(stats.appropriate_range[0])+"-"+
		str(stats.appropriate_range[-1])+"』"
	)

func _add_react_log(choiced: Card, options: Array[Card]):
	board.add_log(
		choiced.controller_name+"は以下から『"+
		choiced.name(board)+"』で対応"
	)
	for option in options:
		board.add_log(" - 『"+option.name(board)+"』")

func _get_reaction_choices() -> Array[Card]:
	if card.context.as_reaction:
		return []
	var reactions: Array[Card] = []
	for c in \
	card.controller.get_cards(Faction.FCZ.EnemyHand)+ \
	card.controller.get_cards(Faction.FCZ.EnemyUltimate):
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
		for rf in stats.reactable_funcs:
			if not rf.call(c, card, board):
				reactable = false
				break
		if not reactable:
			continue
		reactions.append(c)
	return reactions

## 実際にダメージを受ける処理
##
## ダメージ誘発のトリガーとなり、主に隙伏せに使われる
## 森羅判証の誘発や晴舞台のような単純ダメージとの統合の為に
## 一部処理を DamageReceive へ独立させた
func _receive_damage(damage: Card):
	await DamageReceive.new(damage, board, card).receive()
	#await EffectExecute.new().execute(damage, board)
	#await board.resolve_triggers(DamagedEvent.new(
	#	card, damage,
	#))
	await attack.after_damage(damage, card, board)

func _overcome_modifier() -> Modifier:
	var modifier := Modifier.new(
		card, 7, _overcome_pipe
	)
	return modifier

func _overcome_pipe(
	v: AttackStats, r: AttackStats, c: Card, b: Board,
):
	if r.aura_damage > 5 and not r.overcome:
		v.aura_damage = 5

func _apply_modifiers(
	modifiers: Array[Modifier],
) -> void:
	stats = attack.stats(card, board)
	modifiers.sort_custom(func(a: Modifier, b: Modifier) -> bool:
		return a.priority < b.priority
	)
	var reference := stats.copy()
	var priority: int = 0
	for modifier in modifiers:
		if modifier.priority != priority:
			reference = stats.copy()
			priority = modifier.priority
		modifier.apply(stats, reference, board)
	# ダメージは負にならない。患い・苦ノ外套等で
	# 0未満になった場合は0として扱う
	stats.aura_damage = maxi(0, stats.aura_damage)
	stats.life_damage = maxi(0, stats.life_damage)

func _modifiers(reacting_card: Card = null) -> Array[Modifier]:
	var ms: Array[Modifier] = []
	for f in board.factions:
		for c in f.enchant.get_cards():
			ms.append_array(c.ongoing_modifiers(board))
			ms.append_array(c.devoted_modifiers(board))
	ms.append(_overcome_modifier())
	if reacting_card != null:
		ms.append_array(reacting_card.reacting_modifiers(board))
	return ms

## 生成した選択肢群候補を根こそぎ抹消するデストラクター
func _destroy_options():
	for d in first_damages+second_damages:
		d.queue_free()
