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
