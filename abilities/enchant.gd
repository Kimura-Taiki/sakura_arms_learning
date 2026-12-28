class_name Enchant
extends Ability

func type(card: Card, board: Board) -> Type:
	return Type.Enchant

func actual(card: Card, board: Board) -> Ability.Actual:
	return Actual.Card

## カードの使用可否
##
## 現在は全通し
func can_play(card: Card, board: Board) -> bool:
	return true

func effect(card: Card, board: Board) -> void:
	card.controller.add_enchant(card.root)
	card.root.show()
	await board.enchant_charge_pay.pay_charge(card)
	await initialize(card, board)
	if card.root.sakura == 0:
		await disenchant(card.root, board)

## 納
func charge(card: Card, board: Board) -> int:
	return 0

## 展開時効果
func initialize(card: Card, board: Board):
	pass

## 破棄時効果
func disenchant(card: Card, board: Board):
	pass

## デフォルトは納刈り取りカードのみ
func get_trigger_cards(
	card: Card, board: Board, event: Event
) -> Array[Card]:
	return _reap_trigger_card(card, event)

## 納刈り取りのみの誘発群を返す関数
##
## 納刈り取り＋固有誘発という付与を作り易くするのが主務
func _reap_trigger_card(
	card: Card, event: Event
) -> Array[Card]:
	if event is EnchantReapEvent:
		return [GenericEnchantReap.create(card)]
	return []

## 納刈り取り＋隙被弾カードを含む誘発群を返す関数
##
## 納刈り取り＋隙＋固有誘発という付与を作り易くするのが主務
func _unguarded_trigger_cards(
	card: Card, event: Event
) -> Array[Card]:
	var triggers := _reap_trigger_card(card, event)
	if (event is DamagedEvent
	and GenericUnguarded.breakable_unguarded(event, card)):
		triggers.append(GenericUnguarded.create(card))
	return triggers
