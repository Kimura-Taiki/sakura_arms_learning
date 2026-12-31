## 評価ネットワークの保持・勝率評価・学習を担当する
##
## Boardの責務（盤面情報・視覚表現・カードからの要求対応）から
## 外れているため、Overlordが所有する。Boardは評価表示の
## 描画だけを受け持つ
class_name Evaluator
extends RefCounted

## 勝率80%が評価値500になる換算係数（500 / ln4）
const EVAL_SCALE: float = 360.67

## 評価用ネットワーク
var network := NetworkParameters.new()
## 陣営ごとに指定された評価ネットワーク。無ければ network を使う
var networks: Dictionary = {}


## その陣営が判断に使う評価ネットワーク
func network_for(faction: Faction) -> NetworkParameters:
	return networks.get(faction, network)


## 学習済み重みがあれば読み込む
func load_weights() -> bool:
	return network.load_weights()


## その陣営から見た現在の勝率評価
func evaluate(board: Board, faction: Faction) -> float:
	if board.winner == faction:
		return 1.0
	if board.winner != null:
		return 0.0
	var t0 := Time.get_ticks_usec()
	var t1 := Time.get_ticks_usec()
	var input := BoardVector.new(faction).to_array()
	Board.profile_add("評価 ベクトル化", Time.get_ticks_usec() - t1)
	var nonzero := 0
	for value in input:
		if value != 0.0:
			nonzero += 1
	Board.profile_add("評価 非零次元数(千分)", nonzero * 1000)
	t1 = Time.get_ticks_usec()
	var result := network_for(faction).predict(input)
	Board.profile_add("評価 順伝播", Time.get_ticks_usec() - t1)
	Board.profile_add("評価", Time.get_ticks_usec() - t0)
	return result


## 一陣営分の評価文字列を「青:80%(500)」の形式で作る
func eval_text(faction: Faction, label: String) -> String:
	var input := BoardVector.new(faction).to_array()
	var win_rate := network_for(faction).predict(input)
	var score := roundi(
		network_for(faction).layers[-1].Z[0] * EVAL_SCALE * 10
	)
	return "%s:%d%%(%d)" % [label, roundi(win_rate * 100.0), score]


## shots の盤面記録で学習し、重みを保存する。結果の文言を返す
func train_from_shots(board: Board) -> String:
	var result := BoardTrainer.train(board, network)
	if int(result.get("samples", 0)) == 0:
		return "学習サンプルがありません"
	network.save_weights()
	return "学習完了: %dサンプル 損失 %.4f → %.4f" % [
		result["samples"],
		result["initial_loss"],
		result["final_loss"],
	]
