class_name AttackFrame
extends RefCounted
## 攻撃1回分の共有状態。
##
## AttackExecuteの段階機械が読み書きする。
## 将来のStackSnapshotでは、この内容をデータ化して保存・復元する。
## 選択肢走査では原型を不変に保ち、分岐ごとに複製を渡す想定。

## 攻撃処理の段階。awaitで止まる選択境界が段階の切れ目になる
enum Stage {
	## 対応・ダメージ選択の前
	ReactionChoice,
	## 対応解決の後、2回目のダメージ選択の前
	AfterReaction,
	## 2回目のダメージ選択
	DamageChoice,
	## 実際のダメージ被弾
	DamageReceive,
	## 処理完了
	Done,
}

var stage: Stage = Stage.ReactionChoice
## 実際に解決する攻撃を示す Ability
var attack: Attack
## root に現物を持つ選択肢として選ばれた Card
var card: Card
## 実際の攻撃の性能。主に対応や残存効果で修正される
var stats: AttackStats
## 初回の被弾対応で生成されたダメージ群
var first_damages: Array[Card] = []
## 対応後の被弾対応で生成されたダメージ群
var second_damages: Array[Card] = []
## 対応・ダメージ選択で選ばれたカード
var chosen: Card


## 辞書化。StackSnapshot保存用
##
## ダメージ群は保存せず、復元時に再生成する。
## attackはcard.abilityと別物の事がある（全力化、攻撃トークン、
## 基本行動、欺瞞の霧）ので、スクリプトの住所で保存する。
## reactable_funcsはCallableなので保存できず、復元時に移植する
func to_dict() -> Dictionary:
	return {
		"stage": stage,
		"card_id": card.id if card != null else -1,
		"chosen_id": chosen.id if chosen != null else -1,
		"attack_script": attack.get_script().resource_path \
			if attack != null else "",
		"stats": _stats_to_dict(),
	}


func _stats_to_dict() -> Dictionary:
	if stats == null:
		return {}
	return {
		"controller": stats.controller.faction_color,
		"appropriate_range": stats.appropriate_range.duplicate(),
		"auraless": stats.auraless,
		"aura_damage": stats.aura_damage,
		"overcome": stats.overcome,
		"lifeless": stats.lifeless,
		"life_damage": stats.life_damage,
	}


## 辞書から復元する。カード参照はIDで結び直す
static func from_dict(data: Dictionary, board: Board) -> AttackFrame:
	var frame := AttackFrame.new()
	frame.stage = data["stage"] as Stage
	frame.card = board.card_creator.get_card(int(data["card_id"]))
	assert(frame.card != null, "AttackFrame復元: cardがIDで引けない")
	var chosen_id := int(data["chosen_id"])
	if chosen_id >= 0:
		frame.chosen = board.card_creator.get_card(chosen_id)
	var attack_script: String = data.get("attack_script", "")
	if attack_script.is_empty() or attack_script == \
			frame.card.ability.get_script().resource_path:
		# 通常の攻撃札ではcard.abilityそのものを使う
		frame.attack = frame.card.ability as Attack
	else:
		frame.attack = load(attack_script).new() as Attack
	frame.stats = _stats_from_dict(data["stats"], frame, board)
	frame._regenerate_damages()
	return frame


static func _stats_from_dict(
	data: Dictionary, frame: AttackFrame, board: Board
) -> AttackStats:
	if data.is_empty():
		return null
	var restored := AttackStats.new()
	restored.controller = board.get_faction(
		data["controller"] as Faction.FactionColor
	)
	restored.appropriate_range.assign(data["appropriate_range"])
	restored.auraless = data["auraless"]
	restored.aura_damage = data["aura_damage"]
	restored.overcome = data["overcome"]
	restored.lifeless = data["lifeless"]
	restored.life_damage = data["life_damage"]
	# reactable_funcsは保存できないので、作り直して移植する。
	# 数値は修正適用後の保存値を使う
	var fresh := frame.attack.stats(frame.card, board)
	restored.reactable_funcs = fresh.reactable_funcs.duplicate()
	return restored


## ダメージ群は保存しないので、statsから再生成する
func _regenerate_damages() -> void:
	if stats == null or stage == Stage.Done:
		return
	var recipient := card.controller.opposite
	first_damages = stats.get_damage_choices(recipient)
	if stage == Stage.DamageChoice or stage == Stage.DamageReceive:
		second_damages = stats.get_damage_choices(recipient)
