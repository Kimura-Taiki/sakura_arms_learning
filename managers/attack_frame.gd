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
