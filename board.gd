class_name Board
extends Control

const CARD_SCENE = preload("res://card.tscn")
var is_view_mode: bool = false
var view_source: CanvasItem = null
var blue: Faction:
	get:
		return $Blue
var red: Faction:
	get:
		return $Red
var distance: SakuraZone:
	get:
		return $Distance
var shadow: SakuraZone:
	get:
		return $Shadow
var distancable: bool:
	get:
		return distance.distancable(self)
var nest: Nest:
	get:
		return $Nest
var mulligan: Mulligan:
	get:
		return $Mulligan
var factions: Array[Faction]:
	get:
		return [$Blue, $Red]
var action_select: ActionSelect
#var choice: Choice
var choice_effect: ChoiceEffect
var duel_manager: DuelManager
var enchant_charge_pay: EnchantChargePay
var options_choice: OptionsChoice
var resolve_triggers_manager: ResolveTriggers
## 拡大カード用の変数
var enlarged_card: Card
## ターンプレイヤー
var turn_player: Faction
## ターンカウント
var turn_count: int
## アクションカウント
##
## ActionSelect から起動した行動の回数
## 主務は BoardSnapshot を各アクション毎に弁別して保存する為のIDであり
## 故に対応とか効果によるプレイや基本動作は含まない
var action_count: int
## フェイズの状態
##
## 開始・メイン・終了の３フェイズに加えて、マリガン前とターン開始前を含む
enum Phase {
	PreMulligan, PreTurn, InStartPhase, InMainPhase, InEndPhase
}
## 現在のフェイズ状況
var phase: Phase
## 勝率80%が評価値500になる換算係数（500 / ln4）
const EVAL_SCALE: float = 360.67
## 評価用ネットワーク
var eval_network := NetworkParameters.new()
## メインフェイズ終了用信号。当座 board 側でこれを持つ
signal main_phase_end
## CPUが操作する陣営。人間同士なら空
var cpu_factions: Array[Faction] = []
## 勝敗が決したら勝者の陣営が入る。決闘ループの終了条件
var winner: Faction = null
## CPUの乱数。--seed=数値 で固定できる
var rng := RandomNumberGenerator.new()
## 盤面記録を行うか。連戦時は既定で切る（高速化のため）
var record_shots: bool = true
## 連戦の状態。シーンを読み直しても残るよう static にする
static var batch_remaining: int = 0
static var batch_index: int = 0
static var batch_base_seed: int = -1
static var batch_wins := {"blue": 0, "red": 0, "draw": 0}

## その陣営をCPUが操作するか
func is_cpu(faction: Faction) -> bool:
	return faction in cpu_factions

func _ready() -> void:
	action_select = ActionSelect.new()
	action_select.init_action_select(self)
	choice_effect = ChoiceEffect.new()
	#choice = Choice.new()
	#choice.init_choice(self)
	enchant_charge_pay = EnchantChargePay.new()
	enchant_charge_pay.init_enchant_charge(self)
	options_choice = OptionsChoice.new()
	options_choice.init_choice(self)
	resolve_triggers_manager = ResolveTriggers.new()
	resolve_triggers_manager.init_resolve_triggers(self)
	turn_player = $Blue
	# 起動引数でCPU対局にできる。例: -- --cpu-vs-cpu --seed=42
	rng.randomize()
	var games := 1
	var record_arg := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--cpu-vs-cpu":
			cpu_factions = [$Blue, $Red]
		elif arg == "--cpu-blue":
			cpu_factions = [$Blue]
		elif arg == "--cpu-red":
			cpu_factions = [$Red]
		elif arg.begins_with("--seed="):
			batch_base_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--games="):
			games = maxi(1, int(arg.trim_prefix("--games=")))
		elif arg == "--record":
			record_arg = true
		elif arg == "--no-record":
			record_shots = false
	if batch_index == 0 and batch_remaining == 0:
		batch_remaining = games
	if games > 1 and not record_arg:
		record_shots = false
	if batch_base_seed >= 0:
		rng.seed = batch_base_seed + batch_index
	# CPU同士では描画待ちで遅くならないようフレーム上限を外す
	if cpu_factions.size() == 2:
		Engine.max_fps = 0
	$Blue.init_board(self, $Red, Faction.FactionColor.Blue)
	$Red.init_board(self, $Blue, Faction.FactionColor.Red)
	$Blue.connect_show_cards(show_cards)
	$Red.connect_show_cards(show_cards)
	#setup_mock_faction($Blue)
	#setup_mock_faction($Red)
	#$Distance.sakura = 1
	#$Shadow.sakura = 9
	#$Blue/Params/Flare.sakura = 5
	#$Red/Params/Flare.sakura = 5
	##$Blue/Params/Life.sakura = 2
	##$Red/Params/Life.sakura = 2
	$SceneBack.scene_back.connect(_on_scene_back)
	$ViewBoard.view_board.connect(enter_view_mode)
	$ChoiceBack.choice_back.connect(exit_view_mode)
	free_view_mode()
	_on_scene_back()
	$Nest.hide()
	#$Log.show()
	#$Log.clear()
	clear_log()
	add_log("Board の準備が完了しました")
	# 学習済み重みがあれば読み込む。無ければランダム初期化のまま
	if eval_network.load_weights():
		add_log("学習済み重みを読み込みました")
	setup_mock_by_duel_setup()

func setup_mock_faction(faction: Faction) -> void:
	for i in range(3):
		faction.add_library(
			faction.new_card("00_hajimari_a_n_1")
		)
	for i in range(3):
		faction.add_discard(
			faction.new_card("00_hajimari_a_n_3")
		)
	for i in range(4):
		faction.add_played(
			faction.new_card("00_hajimari_a_n_4")
		)
	#for i in [2, 3, 4, 6, 7, 8]:
	#	faction.add_hand(faction.new_card(
	#		"00_hajimari_a_n_"+str(i)
	#	))
	for i in [1, 2, 3, 4]:
		faction.add_ultimate(
			faction.new_card("00_hajimari_a_s_"+str(i))
		)

func setup_mock_by_duel_setup():
	#var textures: Array[String] = []
	#for i in [1, 2, 3, 4, 5, 6, 7]:
	#	textures.append("00_hajimari_a_n_"+str(i))
	#for i in [1, 2, 3]:
	#	textures.append("00_hajimari_a_s_"+str(i))
	#DuelSetup.new().setup(self, textures, textures)
	duel_manager = DuelManager.new()
	#duel_manager.duel(self, textures, textures)
	duel_manager.duel(
		self,
		_create_00_b_deck_build(),
		_create_00_b_deck_build(),
		true
	)

static func _create_00_a_deck_build():
	var db := DeckBuild.new()
	db.megamis = [M00HajimariA.new()]
	for i in [1, 2, 3, 4, 5, 6, 7]:
		db.textures.append(db.megamis[0].card_pool[i+1])
	for i in [1, 2, 3]:
		db.textures.append(db.megamis[0].card_pool[i+8])
	return db

static func _create_00_b_deck_build():
	var db := DeckBuild.new()
	db.megamis = [M00HajimariB.new()]
	for i in [1, 2, 3, 4, 5, 6, 7]:
		db.textures.append(db.megamis[0].card_pool[i+1])
	for i in [1, 2, 3]:
		db.textures.append(db.megamis[0].card_pool[i+8])
	return db

## 復号の為の Faction 検索関数。 dict でも可能だが面倒だし当座これで
##
## assert を return の代用にできないので便宜上 return を末尾に設置
func get_faction(fc: Faction.FactionColor) -> Faction:
	if fc == Faction.FactionColor.Blue:
		return blue
	elif fc == Faction.FactionColor.Red:
		return red
	assert(false, "fcが想定外："+str(fc))
	return Faction.new()

func add_log(row: String):
	$Log.add(row)

func clear_log():
	$Log.clear()

func get_all() -> Array[String]:
	return $Log.get_all()

func set_all(new_rows: Array[String]) -> void:
	$Log.set_all(new_rows)

func add_nest(card: Card):
	var old_zone_name := card.zone_name
	var zone := Card.Zone.Attacking \
	if card.type(self) == Ability.Type.Attack \
	else Card.Zone.Playing
	$Nest.add_card(card, zone)
	add_log(
		card.holder_name+"の『"+card.name(self)+"』は"+
		old_zone_name+"から"+card.zone_name+"へ移動"
	)

func show_cards(cards: Array[Card]):
	$CardList.show_cards(cards, action_select.select_cost)
	$SceneBack.show()

## 不可逆選択一般用の非同期関数
##
## 選択肢全般はこれを基盤としているのでログは付けない
## 選択肢の削除はしない
func choice_card(
	cards: Array[Card], chooser: Faction = null
) -> Card:
	if chooser == null:
		chooser = cards[0].controller
	# 勝敗が決していたら選択を省略して巻き戻す
	if winner != null:
		return cards[0].root
	# CPUの選択はUIを出さずランダムに1枚返す
	if is_cpu(chooser):
		return cards[rng.randi_range(0, cards.size() - 1)].root
	var ret = await options_choice.choice_card(cards)
	return ret

## テクスチャー文字列群から効果選択肢群を作って一つを実行する命令
func effect_by_textures(
	textures: Array[String], faction: Faction
) -> void:
	await choice_effect.choice(textures, faction, self)

## ターンプレイヤーを自動代入して ResolveTriggers.resolve する
func resolve_triggers(event: Event):
	await resolve_triggers_manager.resolve(event, turn_player)

func _on_scene_back():
	$SceneBack.hide()
	$CardList.hide()

func enter_view_mode() -> void:
	is_view_mode = true
	view_source.hide()
	#if view_source != null:
	#	view_source.hide()
	$ViewBoard.hide()
	$ChoiceBack.show()
	$MainPhaseEnd.hide()

func exit_view_mode() -> void:
	is_view_mode = false
	view_source.show()
	#if view_source != null:
	#	view_source.show()
	$ViewBoard.show()
	$ChoiceBack.hide()
	$MainPhaseEnd.show()

func free_view_mode() -> void:
	is_view_mode = false
	if view_source != null:
		view_source.hide()
	$ViewBoard.hide()
	$ChoiceBack.hide()
	$MainPhaseEnd.show()

func other_phase_mode() -> void:
	is_view_mode = true
	if view_source != null:
		view_source.hide()
	$ViewBoard.hide()
	$ChoiceBack.hide()
	$MainPhaseEnd.hide()

## MainPhaseEnd ボタンの外装を取り替える
func end_button_change() -> void:
	$MainPhaseEnd.text = turn_player.fc_name+"\n手番了"
	if turn_player == blue:
		$MainPhaseEnd.icon = load(
			"res://pic/icon_mpe_blue.png"
		)
	elif turn_player == red:
		$MainPhaseEnd.icon = load(
			"res://pic/icon_mpe_red.png"
		)
	else:
		assert(false, "turn_player がおかしい")

func _on_enlarge_card(card: Card, enlarged: bool) -> void:
	if enlarged:
		if enlarged_card:
			enlarged_card.queue_free()
		enlarged_card = card.copy()
		add_child(enlarged_card)
		enlarged_card.pivot_offset = enlarged_card.size / 2
		enlarged_card.set_anchors_preset(Control.PRESET_CENTER)
		enlarged_card.scale = Vector2(1.25, 1.25)
		enlarged_card.rotation = 0
		enlarged_card.position = (
			Vector2(1280, 240)
		)/2
	else:
		if enlarged_card:
			enlarged_card.queue_free()
			enlarged_card = null

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT \
		and not event.pressed:
			_on_enlarge_card(null, false)

## メインフェイズ終了ボタン
func _on_main_phase_end_pressed() -> void:
	main_phase_end.emit()

## 両陣営の現状の評価を $EvalLabel に書き出す
func update_eval_label() -> void:
	# CPU同士の連戦では評価表示を更新しない（高速化）
	if cpu_factions.size() == 2:
		return
	$EvalLabel.text = (
		_eval_text("青", blue) + "\n" +
		_eval_text("赤", red)
	)

## 一陣営分の評価文字列を「青:80%(500)」の形式で作る
func _eval_text(label: String, faction: Faction) -> String:
	var input := BoardVector.new(faction).to_array()
	var win_rate := eval_network.predict(input)
	# 評価値は出力層のシグモイド適用前の値Zを拡大したもの
	var score := roundi(eval_network.layers[-1].Z[0] * EVAL_SCALE*10)
	return "%s:%d%%(%d)" % [label, roundi(win_rate * 100.0), score]

var board_snapshot: BoardSnapshot

## 今回の対局の盤面記録フォルダ。対局ごとに時刻で分ける
var shots_dir: String = ""


## 盤面記録フォルダを未決定に戻す。対局開始時に呼ぶ
func reset_shots_dir() -> void:
	shots_dir = ""


## 今回の対局の盤面記録フォルダを返す
##
## res://shots/game_{年月日}_{時分秒} 形式。同じ秒に始まった対局や
## 既存フォルダと重なったら末尾に連番を付けて重複を避ける。
func current_shots_dir() -> String:
	if shots_dir != "":
		return shots_dir
	var now := Time.get_datetime_dict_from_system()
	var base := "res://shots/game_%04d%02d%02d_%02d%02d%02d" % [
		now["year"], now["month"], now["day"],
		now["hour"], now["minute"], now["second"],
	]
	shots_dir = base
	var suffix := 2
	while DirAccess.dir_exists_absolute(shots_dir):
		shots_dir = base + "_" + str(suffix)
		suffix += 1
	return shots_dir


## 逆伝播用の手作業プレイ記録として現在の盤面を保存する
##
## 保存先は res://shots/game_{時刻}/ss_{ターン数}_{プレイ回数}.json
## ターン開始時はプレイ回数0、ActionSelect による行動を
## 終える度にプレイ回数を増やしてから呼ぶ想定
func save_snapshot_shot() -> void:
	if not record_shots:
		return
	var path := current_shots_dir().path_join(
		"ss_%02d_%02d.json" % [turn_count, action_count]
	)
	BoardSnapshot.capture(self).save_to_file(path)
	add_log("盤面を保存: " + path.get_file())


## 勝敗が決したら盤面記録フォルダへ result.json を書く
##
## 学習時に教師ラベルとして読む。既に書かれていたら上書きしない。
func save_result(winner: Faction) -> void:
	if not record_shots:
		return
	var dir := current_shots_dir()
	var path := dir.path_join("result.json")
	if FileAccess.file_exists(path):
		return
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert(file != null, "result.jsonを開けません")
	file.store_string(JSON.stringify({
		"winner": "blue" if winner == blue else "red",
	}))
	file.close()
	add_log("勝敗を保存: " + winner.fc_name + "の勝ち")

## ボタンを押していろんなトリガーや命令の挙動を確認
func _on_first_button_pressed() -> void:
	#print("生存カード数:"+str(Card.get_instance_count()))
	#board_snapshot = BoardSnapshot.capture(self)
	#board_snapshot.save_to_file()
	#print("hand")
	#print(
	#	CardVector.new(blue.hand.get_cards()[0], true).to_array()
	#)
	#print("board's vector")
	#var bv: Array[float] = BoardVector.new(blue).to_array()
	#print(str(bv.size())+"次ベクトル")
	train_from_shots()
	update_eval_label()


## shots の盤面記録で評価ネットワークを学習し、重みを保存する
##
## 勝者は shots/result.json（{"winner": "blue"} 形式）があればそれを、
## 無ければ青勝ちとして扱う。学習中は盤面を一時的に書き換えるので、
## 対局の開始前か終了後に押す想定。
func train_from_shots() -> void:
	var result := BoardTrainer.train(self, eval_network)
	if int(result.get("samples", 0)) == 0:
		add_log("学習サンプルがありません")
		return
	eval_network.save_weights()
	add_log(
		"学習完了: %dサンプル 損失 %.4f → %.4f" % [
			result["samples"],
			result["initial_loss"],
			result["final_loss"],
		]
	)


## ボタンを押していろんなトリガーや命令の挙動を確認
func _on_second_button_pressed() -> void:
	#assert(false, "第２未実装")
	board_snapshot = BoardSnapshot.load_from_file(
		"res://save/board_snapshot.json"
	)
	board_snapshot.restore(self)


## 決闘終了時に DuelManager から呼ばれる
##
## 連戦中なら勝敗を集計してシーンを読み直し、次の対局を始める。
func on_duel_finished(finished_winner: Faction) -> void:
	if batch_remaining <= 1:
		if batch_index > 0:
			_tally(finished_winner)
			add_log("連戦終了: 青%d勝 赤%d勝 引き分け%d" % [
				batch_wins["blue"], batch_wins["red"],
				batch_wins["draw"],
			])
			print("連戦終了: 青%d勝 赤%d勝 引き分け%d" % [
				batch_wins["blue"], batch_wins["red"],
				batch_wins["draw"],
			])
			get_tree().quit()
		return
	_tally(finished_winner)
	batch_remaining -= 1
	batch_index += 1
	print("第%d戦終了（残り%d戦）: 青%d勝 赤%d勝 引き分け%d" % [
		batch_index, batch_remaining,
		batch_wins["blue"], batch_wins["red"], batch_wins["draw"],
	])
	get_tree().change_scene_to_file(scene_file_path)

func _tally(finished_winner: Faction) -> void:
	if finished_winner == null:
		batch_wins["draw"] += 1
	elif finished_winner == blue:
		batch_wins["blue"] += 1
	else:
		batch_wins["red"] += 1
