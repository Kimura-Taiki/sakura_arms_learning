class_name Attack
extends Ability

func type(card: Card, board: Board) -> Type:
	return Type.Attack

func actual(card: Card, board: Board) -> Ability.Actual:
	return Actual.Card

## カードの使用可否
##
## 現在は終端判定と適正距離判定のみ
func can_play(card: Card, board: Board) -> bool:
	if card.controller.terminal:
		return false
	return in_appropriate_range(card, board)

## 適正距離判定
##
## 対応後に適正距離の確認を行う為に分離
func in_appropriate_range(card, board) -> bool:
	return board.distance.sakura in appropriate_range(card, board)

## 不可避
func unavoidable(card, board) -> bool:
	return false

func effect(card: Card, board: Board) -> void:
	await AttackExecute.new().execute(self, card, board)

## 適正距離
##
## 適正距離判定は can_play に任せる
func appropriate_range(card: Card, board: Board) -> Array[int]:
	return []

## オーラが「-」
func auraless(card: Card, board: Board) -> bool:
	return false

## オーラのダメージ値
func aura_damage(card: Card, board: Board) -> int:
	return 0

## 超克
func overcome(card: Card, board: Board) -> bool:
	return false

## ライフが「-」
func lifeless(card: Card, board: Board) -> bool:
	return false

## ライフのダメージ値
func life_damage(card: Card, board: Board) -> int:
	return 0

func stats(card: Card, board: Board) -> AttackStats:
	var result = AttackStats.new()
	result.controller = card.controller
	result.appropriate_range = appropriate_range(card, board)
	result.auraless = auraless(card, board)
	result.aura_damage = aura_damage(card, board)
	result.overcome = overcome(card, board)
	result.lifeless = lifeless(card, board)
	result.life_damage = life_damage(card, board)
	result.reactable_funcs.append(reactable)
	return result

func reactable(
	reacting: Card, reacted: Card, board: Board
) -> bool:
	return true	

func after_damage(damage: Damage, card: Card, board: Board):
	pass
