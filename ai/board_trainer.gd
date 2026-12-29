class_name BoardTrainer
extends RefCounted

## 手作業プレイの盤面記録（shots/ss_*.json）から評価ネットワークを学習させる
##
## 各盤面を青視点・赤視点の両方でベクトル化し、勝った陣営の視点には
## 教師1.0、負けた陣営の視点には教師0.0を付ける（モンテカルロ法）。
## 盤面ファイル自体に勝敗は入っていないので、勝者は呼び出し側が渡すか、
## 同じフォルダに result.json（{"winner": "blue"} 形式）を置いて示す。


## shotsフォルダから学習サンプルを集める
##
## 盤面を順に復元してベクトル化するため、Boardの状態を一時的に書き換える。
## 終わったら元の盤面へ戻すが、選択待ちのUIまでは復元できないので、
## 対局の開始前か終了後に呼ぶ想定。
static func collect_samples(
	board: Board,
	dir_path: String,
	winner_is_blue: bool
) -> Array[Dictionary]:
	var samples: Array[Dictionary] = []

	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("盤面記録フォルダを開けません: " + dir_path)
		return samples

	var file_names: Array[String] = []
	for file_name in dir.get_files():
		if file_name.begins_with("ss_") and file_name.ends_with(".json"):
			file_names.append(file_name)
	file_names.sort()

	var original := BoardSnapshot.capture(board)
	for file_name in file_names:
		var snapshot := BoardSnapshot.load_from_file(
			dir_path.path_join(file_name)
		)
		if snapshot == null:
			continue
		snapshot.restore(board)
		samples.append({
			"input": BoardVector.new(board.blue).to_array(),
			"target": 1.0 if winner_is_blue else 0.0,
			"label": file_name + "（青視点）",
		})
		samples.append({
			"input": BoardVector.new(board.red).to_array(),
			"target": 0.0 if winner_is_blue else 1.0,
			"label": file_name + "（赤視点）",
		})
	original.restore(board)

	return samples


## result.jsonがあれば勝者を読む。無ければ既定値を返す
static func read_winner_is_blue(
	dir_path: String,
	default_winner_is_blue: bool
) -> bool:
	var path := dir_path.path_join("result.json")
	if not FileAccess.file_exists(path):
		return default_winner_is_blue
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return default_winner_is_blue
	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	file.close()
	if error != OK or not json.data is Dictionary:
		push_error("result.jsonの形式が不正です: " + path)
		return default_winner_is_blue
	return str(json.data.get("winner", "")) != "red"


## サンプル全体の平均損失（交差エントロピー）
static func mean_loss(
	network: NetworkParameters,
	samples: Array[Dictionary]
) -> float:
	if samples.is_empty():
		return 0.0
	var total := 0.0
	for sample in samples:
		var prediction := clampf(
			network.predict(sample["input"]), 0.000001, 0.999999
		)
		var target: float = sample["target"]
		total += -(
			target * log(prediction)
			+ (1.0 - target) * log(1.0 - prediction)
		)
	return total / samples.size()


## shotsフォルダの盤面記録で学習し、結果の要約を返す
static func train(
	board: Board,
	network: NetworkParameters,
	dir_path: String = "res://shots",
	winner_is_blue: bool = true,
	# 既定値は1対局分（98サンプル）で損失が下がり切らない程度に調整した。
	# データが増えたら epochs を増やすこと
	epochs: int = 5,
	learning_rate: float = 0.02,
	seed_value: int = 1
) -> Dictionary:
	winner_is_blue = read_winner_is_blue(dir_path, winner_is_blue)
	var samples := collect_samples(board, dir_path, winner_is_blue)
	if samples.is_empty():
		push_error("学習サンプルがありません: " + dir_path)
		return {"samples": 0}

	var initial_loss := mean_loss(network, samples)
	print(
		"学習開始: ", samples.size(), "サンプル, 初期損失 ",
		snappedf(initial_loss, 0.0001)
	)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var indices: Array[int] = []
	for i in range(samples.size()):
		indices.append(i)

	for epoch in range(epochs):
		# 毎周シャッフルして、盤面の並び順への偏りを消す
		for i in range(indices.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := indices[i]
			indices[i] = indices[j]
			indices[j] = tmp

		for index in indices:
			var sample := samples[index]
			network.train_sample(
				sample["input"], sample["target"], learning_rate
			)

		if epochs <= 20 or (epoch + 1) % 10 == 0 or epoch == epochs - 1:
			print(
				"  epoch ", epoch + 1, "/", epochs,
				" 損失 ", snappedf(mean_loss(network, samples), 0.0001)
			)

	var final_loss := mean_loss(network, samples)
	print("学習終了: 最終損失 ", snappedf(final_loss, 0.0001))
	return {
		"samples": samples.size(),
		"initial_loss": initial_loss,
		"final_loss": final_loss,
	}
