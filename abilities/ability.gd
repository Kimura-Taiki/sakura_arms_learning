class_name Ability
extends RefCounted
enum Type {None, Attack, Utility, Enchant}
enum SubType {None, FullPower, Reaction}
enum Actual {Card, BasicAction, Damage, Others}
#enum Trigger {
#	None, LifeDamaged
#}

func name(card: Card, board: Board) -> String:
	return default_name()

func default_name() -> String:
	return "void name"

func is_ultimate(card: Card, board: Board) -> bool:
	return default_is_ultimate()

func default_is_ultimate() -> bool:
	return false

func type(card: Card, board: Board) -> Type:
	return Type.None

func sub_type(card: Card, board: Board) -> SubType:
	return SubType.None

func actual(card: Card, board: Board) -> Actual:
	return Actual.Others

func can_play(card: Card, board: Board) -> bool:
	return false

## can_play のシグネチャーを汚したくなかったのでフレア計算を分離
func flare_cost(card: Card, board: Board) -> int:
	return 0

func effect(card: Card, board: Board) -> void:
	pass

## 展開中の攻撃数値修正一覧
func ongoing_modifiers(
	source: Card, board: Board
) -> Array[Modifier]:
	return []

## 使用済の攻撃数値修正一覧
##
## まだ未使用の名前だけの関数
func devoted_modifiers(
	source: Card, board: Board
) -> Array[Modifier]:
	return []

## 対応したカードによる攻撃数値修正
func reacting_modifiers(
	source: Card, board: Board
) -> Array[Modifier]:
	return []

## 数値修正の雛形。数値修正が一つだけならこれへのオーバーライドで済む
func modifier(
	variable: AttackStats, ref: AttackStats,
	source: Card, board: Board
):
	pass

## 該当誘発イベントを Card 形式で採集する関数
func get_trigger_cards(
	card: Card, board: Board, event: Event
) -> Array[Card]:
	return []

## 対応した攻撃を打ち消せるかを判断する関数
func cancelable(
	board: Board, reacting: Card, reacted: Card
) -> bool:
	return false
