class_name Modifier
extends RefCounted
## 数値修正の発生元カード
##
## 代入して欲しいので null 初期値
var source: Card = null
## 数値修正の優先度。デフォルトは5(加減算)
##
## 優先度は、1:代入、2:入替、3:乗算、4:除算、5:加減算、6:適正化, 7:超克
var priority: int = 5
## パイプライン関数。 variable に入った AttackStats を書き換える
##
## func(
##	variable: AttackStats,
##	ref: AttackStats,
##	card(source): Card,
##	board: Board
## ) -> void: pass
var pipe: Callable = func(
	variable: AttackStats, ref: AttackStats,
	card: Card, board: Board,
) -> void: pass

## hoge
func _init(
	s: Card,
	p: int = 5,
	f: Callable = func(
		variable: AttackStats,
		ref: AttackStats,
		card: Card,
		board: Board
	): pass
):
	source = s
	priority = p
	pipe = f

## 土管関数の実行
##
## Modifier.source を土管関数の引数に入れる処理をブラックボックス化
func apply(
	variable: AttackStats,
	ref: AttackStats,
	board: Board
) -> void:
	pipe.call(variable, ref, source, board)


## 盤面から攻撃数値修正を集める
##
## 両陣営の付与の常在・使用済修正、超克、対応修正
static func collect(
	board: Board, card: Card, reacting_card: Card = null
) -> Array[Modifier]:
	var ms: Array[Modifier] = []
	for f in board.factions:
		for c in f.enchant.get_cards():
			ms.append_array(c.ongoing_modifiers(board))
			ms.append_array(c.devoted_modifiers(board))
	ms.append(_overcome(card))
	if reacting_card != null:
		ms.append_array(reacting_card.reacting_modifiers(board))
	return ms


## 超克の修正。オーラダメージは5まで
static func _overcome(card: Card) -> Modifier:
	return Modifier.new(card, 7, _overcome_pipe)


static func _overcome_pipe(
	v: AttackStats, r: AttackStats, c: Card, b: Board,
):
	if r.aura_damage > 5 and not r.overcome:
		v.aura_damage = 5


## 修正群を優先度順にstatsへ適用する
static func apply_all(
	stats: AttackStats,
	modifiers: Array[Modifier],
	board: Board
) -> void:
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
