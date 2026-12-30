class_name NetworkParameters
extends RefCounted

## 盤面ベクトルの次数
const INPUT_SIZE: int = 438
## １次隠れベクトルの次数
const HIDDEN_SIZE_0: int = 64
## ２次隠れベクトルの次数
const HIDDEN_SIZE_1: int = 16
## 評価値の次数
const OUTPUT_SIZE: int = 1
## 学習済み重みの既定の保存先
const WEIGHTS_PATH: String = "res://ai/weights.json"

## 入力層から出力層までの各層
var layers: Array[NeuralLayer] = []


func _init(seed_value: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value

	# 第1隠れ層
	layers.append(NeuralLayer.new(
		INPUT_SIZE,
		HIDDEN_SIZE_0,
		NeuralLayer.Activation.RELU,
		rng
	))

	# 第2隠れ層
	layers.append(NeuralLayer.new(
		HIDDEN_SIZE_0,
		HIDDEN_SIZE_1,
		NeuralLayer.Activation.RELU,
		rng
	))

	# 出力層
	layers.append(NeuralLayer.new(
		HIDDEN_SIZE_1,
		OUTPUT_SIZE,
		NeuralLayer.Activation.SIGMOID,
		rng
	))


## 盤面ベクトルから勝率を予測
func predict(input: Array[float]) -> float:
	assert(input.size() == INPUT_SIZE, "盤面ベクトルの次数が違う")
	assert(layers.size() == 3, "ネットワークの層数が不正")
	assert(layers[2].output_size == OUTPUT_SIZE, "出力層の次数が不正")

	# Array[float]からPackedFloat32Arrayへ変換
	var value := PackedFloat32Array(input)

	# 第一層は盤面ベクトルの非零次元だけを読む
	# （438次元のうち非零は平均47次元ほど）
	var indices := PackedInt32Array()
	for i in range(value.size()):
		if value[i] != 0.0:
			indices.append(i)
	value = layers[0].forward_sparse(value, indices)
	# 残りの層を順番に通す
	for layer in layers.slice(1):
		value = layer.forward(value)

	return value[0]


## 1サンプルで学習して交差エントロピー損失を返す
##
## target は視点陣営が勝ったなら1.0、負けたなら0.0。
## 出力層はシグモイド＋交差エントロピーの組み合わせなので、
## 生ベクトルZに対する勾配は「予測 - target」に簡約できる。
## そのため出力層では backward() を呼ばずDへ直接代入する。
func train_sample(
	input: Array[float],
	target: float,
	learning_rate: float
) -> float:
	var prediction := predict(input)
	var clamped := clampf(prediction, 0.000001, 0.999999)
	var loss := -(
		target * log(clamped)
		+ (1.0 - target) * log(1.0 - clamped)
	)

	layers[2].D[0] = prediction - target
	layers[1].backward(layers[2].W, layers[2].D)
	layers[0].backward(layers[1].W, layers[1].D)

	# 逆伝播が重みを使うので、更新は全層の逆伝播の後に行う
	for layer in layers:
		layer.apply_gradient(learning_rate)

	return loss


## 重みとバイアスをJSONへ保存する
func save_weights(path: String = WEIGHTS_PATH) -> bool:
	var layer_dicts: Array = []
	for layer in layers:
		var rows: Array = []
		for row in layer.W:
			rows.append(Array(row))
		layer_dicts.append({
			"W": rows,
			"B": Array(layer.B),
		})

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("重み保存ファイルを開けません: " + path)
		return false
	file.store_string(JSON.stringify({"layers": layer_dicts}))
	file.close()
	return true


## JSONから重みとバイアスを読み込む。ファイルが無ければfalse
func load_weights(path: String = WEIGHTS_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("重み保存ファイルを開けません: " + path)
		return false
	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()
	if error != OK or not json.data is Dictionary:
		push_error("重み保存ファイルのJSON形式が不正です: " + path)
		return false

	var layer_dicts: Array = json.data.get("layers", [])
	if layer_dicts.size() != layers.size():
		push_error("重み保存ファイルの層数が不正です: " + path)
		return false

	for i in range(layers.size()):
		var layer := layers[i]
		var rows: Array = layer_dicts[i].get("W", [])
		var biases: Array = layer_dicts[i].get("B", [])
		if rows.size() != layer.output_size \
				or biases.size() != layer.output_size:
			push_error("重み保存ファイルの次元が不正です: " + path)
			return false
		for q in range(layer.output_size):
			var row_values: Array = rows[q]
			if row_values.size() != layer.input_size:
				push_error("重み保存ファイルの次元が不正です: " + path)
				return false
			var row := PackedFloat32Array()
			row.resize(layer.input_size)
			for p in range(layer.input_size):
				row[p] = float(row_values[p])
			layer.W[q] = row
			layer.B[q] = float(biases[q])

	return true
