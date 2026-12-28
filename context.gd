## Card だけでは足りない一時属性の集積先
##
## 理不尽拡張に対する防波堤の側面が大きい
## 誘発効果の処理に対応する為の event 属性も追加
class_name Context
extends RefCounted


## 誘発イベントのみを文脈とした Context を生成
static func trigger_ctx(tg_ev: Event) -> Context:
	var ctx = new()
	ctx.trigger_event = tg_ev
	return ctx

## 現物カード。使用中攻撃中ネストに送られるカード
var physical_card: Card = null

## 効果カード。実際の効果を担当するカード
##
## 基本的にはnull。全力化や欺瞞の霧を想定
var effect_card: Card = null

## 対応扱い。このカードが対応扱いか否か
##
## 対応したカードには対応できないというルール上の対応不可も判定
## PlayCard 側で代入され Ability 固有の対応不可とは違う
## 二次対応不可なら AttackExecute の対応捜索を打ち切り
var as_reaction: bool = false

## 被対応カード。対応されるカード
##
## 対応捜索時に代入される
var reacted_card: Card = null

## 対応中カード。被対応カードに対応しているカード
##
## 基本的にnull。対応プレイ時に代入される
var reacting_card: Card = null

## 誘発効果の起動元となった起動元イベント。誘発効果処理で使用
var trigger_event: Event = null

## 封印の紐付け
##
## 主に論破といんだすとりあが対象。複数回紐付けがあり得るので配列
var sealed: Array[Card] = []

## Contextの浅いコピーを生成
func shallow_copy() -> Context:
	var copied := Context.new()
	copied.physical_card = physical_card
	copied.effect_card = effect_card
	copied.as_reaction = as_reaction
	copied.reacted_card = reacted_card
	copied.reacting_card = reacting_card
	copied.trigger_event = trigger_event
	return copied
