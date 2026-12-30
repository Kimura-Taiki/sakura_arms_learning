
class_name NeuralLayer
extends RefCounted

enum Activation {
	## ReLU: 隠し層で使用 z<=0時にh=0
	RELU,
	## Sigmoid: 出力層で使用、実数評価値を0~1の勝率に丸める
	SIGMOID,
}

## 入力ノード数（重み行列の列数）
var input_size: int

## 出力ノード数（重み行列の行数）
var output_size: int

## 前層からの重み行列。行が出力ノード、列が入力ノード
var W: Array[PackedFloat32Array] = []

## バイアスベクトル
var B: PackedFloat32Array

## 活性化関数適用前の生ベクトル
var Z: PackedFloat32Array

## 活性化関数適用後の出力ベクトル
var H: PackedFloat32Array

## 損失関数に対する生ベクトルZの勾配
var D: PackedFloat32Array

## 直近の順伝播で受け取った入力ベクトル。重み更新に使う
var last_input: PackedFloat32Array

## 活性化関数
var activation: Activation


func _init(
	input_size_value: int,
	output_size_value: int,
	activation_type: Activation,
	rng: RandomNumberGenerator
) -> void:
	assert(input_size_value > 0, "入力ノード数は正数でなければならない")
	assert(output_size_value > 0, "出力ノード数は正数でなければならない")
	assert(rng != null, "乱数生成器が指定されていない")
	assert(
		activation_type == Activation.RELU
		or activation_type == Activation.SIGMOID,
		"不正な活性化関数"
	)

	input_size = input_size_value
	output_size = output_size_value
	activation = activation_type

	# 重みの初期化
	var stddev: float
	if activation == Activation.RELU:
		stddev = sqrt(2.0 / input_size)
	else:
		stddev = 0.01

	W = _make_matrix(rng, output_size, input_size, stddev)

	# バイアスと作業用ベクトルの初期化
	B = _make_vector(output_size)
	Z = _make_vector(output_size)
	H = _make_vector(output_size)
	D = _make_vector(output_size)


## 指定したサイズと標準偏差で行列を生成
static func _make_matrix(
	rng: RandomNumberGenerator,
	rows: int,
	cols: int,
	stddev: float
) -> Array[PackedFloat32Array]:
	assert(rng != null, "乱数生成器が指定されていない")
	assert(rows > 0, "行数は正数でなければならない")
	assert(cols > 0, "列数は正数でなければならない")
	assert(stddev > 0.0, "標準偏差は正数でなければならない")

	var result: Array[PackedFloat32Array] = []

	for _i in range(rows):
		var row := PackedFloat32Array()
		row.resize(cols)

		for j in range(cols):
			row[j] = rng.randfn(0.0, stddev)

		result.append(row)

	return result


## ゼロ初期化したベクトルを生成
static func _make_vector(size: int) -> PackedFloat32Array:
	assert(size > 0, "ベクトルのサイズは正数でなければならない")

	var result := PackedFloat32Array()
	result.resize(size)
	result.fill(0.0)
	return result


## 順伝播
func forward(input: PackedFloat32Array) -> PackedFloat32Array:
	assert(input.size() == input_size, "入力ベクトルの次元が不一致")
	assert(W.size() == output_size, "重み行列の行数が不一致")
	assert(B.size() == output_size, "バイアスの次元が不一致")
	assert(Z.size() == output_size, "Zの次元が不一致")
	assert(H.size() == output_size, "Hの次元が不一致")
	assert(D.size() == output_size, "Dの次元が不一致")

	last_input = input.duplicate()

	for q in range(output_size):
		assert(W[q].size() == input_size, "重み行列の列数が不一致")
		Z[q] = _dot(W[q], input) - B[q]

		match activation:
			Activation.RELU:
				H[q] = maxf(Z[q], 0.0)
			Activation.SIGMOID:
				H[q] = _sigmoid(Z[q])

	return H


## 非零次元だけを読む順伝播。第一層用
##
## inputのうち indices に挙がった次元だけが非零である前提。
## 行列はそのままで、触る列を絞ることで計算量を減らす
func forward_sparse(
	input: PackedFloat32Array,
	indices: PackedInt32Array
) -> PackedFloat32Array:
	assert(input.size() == input_size, "入力ベクトルの次元が不一致")
	last_input = input.duplicate()
	for q in range(output_size):
		var row := W[q]
		var sum := -B[q]
		for p in indices:
			sum += row[p] * input[p]
		Z[q] = sum
		match activation:
			Activation.RELU:
				H[q] = maxf(Z[q], 0.0)
			Activation.SIGMOID:
				H[q] = _sigmoid(Z[q])
	return H


## 次層から誤差を逆伝播
## next_W: 次層の重み行列
## next_D: 次層の生ベクトルに対する勾配
func backward(
	next_W: Array[PackedFloat32Array],
	next_D: PackedFloat32Array
) -> void:
	assert(next_W.size() == next_D.size(), "次層の重み行列と勾配の次元が不一致")
	assert(next_W.size() > 0, "次層の重み行列が空")

	assert(D.size() == output_size, "Dの次元が不一致")
	assert(Z.size() == output_size, "Zの次元が不一致")
	assert(H.size() == output_size, "Hの次元が不一致")

	for q in range(next_W.size()):
		assert(next_W[q].size() == output_size, "次層の重み行列の列数が不一致")

	for p in range(output_size):
		var value: float = 0.0

		for q in range(next_W.size()):
			value += next_W[q][p] * next_D[q]

		match activation:
			Activation.RELU:
				if Z[p] <= 0.0:
					value = 0.0
			Activation.SIGMOID:
				value *= H[p] * (1.0 - H[p])

		D[p] = value


## 勾配Dを使って重みとバイアスを1回更新する
##
## 順伝播は Z = W・input - B なので、
## dL/dW[q][p] = D[q] * last_input[p]、dL/dB[q] = -D[q] になる。
## 呼び出す前に forward() と backward()（出力層はDの直接設定）が
## 済んでいることが前提。逆伝播が重みを使うので、
## 全層の backward() が終わってから各層で呼ぶこと。
func apply_gradient(learning_rate: float) -> void:
	assert(last_input.size() == input_size, "順伝播前の重み更新")
	assert(D.size() == output_size, "勾配Dの次元が不一致")

	for q in range(output_size):
		var dq := D[q]
		if dq == 0.0:
			continue
		var step := learning_rate * dq
		var row := W[q]
		for p in range(input_size):
			var x := last_input[p]
			if x != 0.0:
				row[p] -= step * x
		W[q] = row
		B[q] += step


## ベクトル同士の内積
static func _dot(
	a: PackedFloat32Array,
	b: PackedFloat32Array
) -> float:
	assert(a.size() > 0, "内積を取るベクトルが空")
	assert(a.size() == b.size(), "内積を取るベクトルの次元が不一致")

	var result: float = 0.0

	for i in range(a.size()):
		result += a[i] * b[i]

	return result


## シグモイド関数
static func _sigmoid(x: float) -> float:
	return 1.0 / (1.0 + exp(-x))
