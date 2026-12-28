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

	# 各層を順番に通す
	for layer in layers:
		value = layer.forward(value)

	return value[0]
