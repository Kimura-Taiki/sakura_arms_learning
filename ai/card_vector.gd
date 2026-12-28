class_name CardVector
extends RefCounted

## 構築デッキに含まれているか
var in_deck: bool = false

## 山札に存在するか
var in_library: bool = false

## 手札または未使用切札に存在するか
var in_hand_or_unused_ultimate: bool = false

## 伏せ札に存在するか
var in_discard: bool = false

## 捨て札または使用済切札に存在するか
var in_played_or_devoted_ultimate: bool = false

## 付与領域に存在するか
var in_enchant: bool = false

## 保有している桜花結晶数
var sakura: int = 0

## 保有している種結晶数
var seed: int = 0

func _init(card: Card, deck: bool) -> void:
	in_deck = deck
	if not in_deck or card == null: return

	in_library = card.zone == Card.Zone.Library

	in_hand_or_unused_ultimate = (
		card.zone == Card.Zone.Hand
		or (
			card.zone == Card.Zone.Ultimate
			and card.usage == Card.UsageState.Unused
		)
	)

	in_discard = card.zone == Card.Zone.Discard

	in_played_or_devoted_ultimate = (
		card.zone == Card.Zone.Played
		or (
			card.zone == Card.Zone.Ultimate
			and card.usage == Card.UsageState.Devoted
		)
	)

	in_enchant = card.zone == Card.Zone.Enchant

	sakura = card.sakura
	seed = card.seed

func to_array() -> Array[float]:
	return [
		float(in_deck),
		float(in_library),
		float(in_hand_or_unused_ultimate),
		float(in_discard),
		float(in_played_or_devoted_ultimate),
		float(in_enchant),
		float(sakura) / 5.0,
		float(seed) / 5.0,
	]
