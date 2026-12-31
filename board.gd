## 決闘盤面の中心。陣営・フェイズ・選択の窓口を持つ
##
## 担当の切り分け:
## - 盤面記録（shots保存・result.json）: managers/shot_recorder.gd
## - CPU設定・連戦: managers/cpu_batch.gd
## - 行動選択: managers/action_select.gd
## - 決闘の進行: managers/duel_manager.gd
## - 学習: ai/board_trainer.gd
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
## 陣営ごとに指定された評価ネットワーク。無ければ eval_network を使う
var eval_networks: Dictionary = {}

## その陣営が判断に使う評価ネットワーク
func network_for(faction: Faction) -> NetworkParameters:
	return eval_networks.get(faction, eval_network)
## メインフェイズ終了用信号。当座 board 側でこれを持つ
signal main_phase_end
## 勝敗が決したら勝者の陣営が入る。決闘ループの終了条件
var winner: Faction = null
## CPU設定・連戦の担当
var cpu_batch: CpuBatch
## 盤面記録の担当
var shot_recorder: ShotRecorder
## CPUのメインフェイズの担当
var cpu_main_phase: CpuMainPhase
## CPUが操作する陣営。人間同士なら空
var cpu_factions: Array[Faction]:
	get:
		return cpu_batch.cpu_factions
## CPUの乱数
var rng: RandomNumberGenerator:
	get:
		return cpu_batch.rng

## その陣営をCPUが操作するか
func is_cpu(faction: Faction) -> bool:
	return cpu_batch.is_cpu(faction)

## その陣営を貪欲CPUが操作するか
func is_greedy(faction: Faction) -> bool:
	return cpu_batch.is_greedy(faction)

## 貪欲CPUの試し実行中か。選択は全てランダムに即答する
var trial_mode: bool = false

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
	shot_recorder = ShotRecorder.new()
	shot_recorder.init_recorder(self)
	cpu_main_phase = CpuMainPhase.new()
	cpu_main_phase.init_cpu_main_phase(self)
	cpu_batch = CpuBatch.new()
	shot_recorder.enabled = cpu_batch.init_batch(self)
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

## 消費時間の内訳を測るか（--profile）
var profile_enabled: bool = false:
	set(value):
		profile_enabled = value
		profile_enabled_static = value
static var profile_enabled_static: bool = false
## 内訳の集計。シーン再読み込みを跨ぐため static
static var profile_times: Dictionary = {}
static var profile_counts: Dictionary = {}

## 内訳に時間を加える
static func profile_add(key: String, usec: int) -> void:
	if not profile_enabled_static:
		return
	profile_times[key] = profile_times.get(key, 0) + usec
	profile_counts[key] = profile_counts.get(key, 0) + 1

## 内訳を表示する
static func print_profile() -> void:
	for key in profile_times:
		print("内訳 %s: %.2f秒（%d回）" % [
			key, profile_times[key] / 1000000.0,
			profile_counts[key],
		])

## カード省略フラグ。CPU同士戦ではGUIを見る人がいないため、
## Cardの表示処理と複製を略化する（--card-viewで無効化）
static var card_omit: bool = false

## ログ操作を行うか。CPU同士の連戦で記録もしない場合は
## CpuBatch が false にして、ログ操作を全て省略する
var log_enabled: bool = true

func add_log(row: String):
	if not log_enabled:
		return
	$Log.add(row)

func clear_log():
	if not log_enabled:
		return
	$Log.clear()

func get_all() -> Array[String]:
	return $Log.get_all()

func set_all(new_rows: Array[String]) -> void:
	if not log_enabled:
		return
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
	cards: Array[Card], chooser: Faction = null,
	trial: Callable = Callable()
) -> Card:
	assert(chooser != null, "chooser が未指定です")
	#if chooser == null:
	#	chooser = cards[0].controller
	# 勝敗が決していたら選択を省略して巻き戻す
	if winner != null:
		return cards[0].root
	# 貪欲CPUは各選択肢を試し実行して評価が最も高いものを選ぶ
	if is_greedy(chooser) and not trial_mode \
			and cards.size() > 1:
		var best_index := 0
		var best_score := -1.0
		for index in range(cards.size()):
			var score := await _trial_choice(
				cards[index], chooser, trial
			)
			if cpu_batch.greedy_debug:
				add_log("  貪欲選択 %.3f %s" % [
					score, cards[index].name(self),
				])
			if score > best_score:
				best_score = score
				best_index = index
		return _remap_card(cards[best_index])
	# CPUの選択はUIを出さずランダムに1枚返す
	if trial_mode or is_cpu(chooser):
		return cards[rng.randi_range(0, cards.size() - 1)].root
	var ret = await options_choice.choice_card(cards)
	return ret

## 選択肢を試し実行し、評価を返して盤面を復元する
##
## trial が渡されればそれを、無ければ既定の帰結
## （ダメージ・効果は EffectExecute、カードは使用）を実行する。
func _trial_choice(
	card: Card, chooser: Faction, trial: Callable
) -> float:
	var t0 := Time.get_ticks_usec()
	var snapshot := BoardSnapshot.capture(self)
	profile_add("盤面記録", Time.get_ticks_usec() - t0)
	var record_was := shot_recorder.enabled
	shot_recorder.enabled = false
	trial_mode = true
	t0 = Time.get_ticks_usec()
	if trial.is_valid():
		await trial.call(card)
	else:
		await _default_consequence(card)
	profile_add("試し実行の実行部", Time.get_ticks_usec() - t0)
	var score := evaluate(chooser)
	t0 = Time.get_ticks_usec()
	snapshot.restore(self)
	profile_add("盤面復元", Time.get_ticks_usec() - t0)
	winner = null
	trial_mode = false
	shot_recorder.enabled = record_was
	return score

## 選択肢の既定の帰結。呼び出し側の実行内容と揃える
func _default_consequence(card: Card) -> void:
	match card.actual(self):
		Ability.Actual.Card:
			await PlayCard.new().play(
				card.root, card, self, null
			)
		_:
			await EffectExecute.new().execute(card, self)

## 試し実行の復元で作り直された盤面から、同じカードを探して返す
##
## 手札・切札の実物は復元で別個体になるため、
## テクスチャとゾーンで対応付ける。見つからなければ複製を返す。
func _remap_card(card: Card) -> Card:
	var root := card.root
	for zone in [
		Faction.FCZ.AllyHand, Faction.FCZ.AllyUltimate,
		Faction.FCZ.AllyEnchant, Faction.FCZ.AllyPlayed,
		Faction.FCZ.AllyDiscard, Faction.FCZ.AllyLibrary,
	]:
		for candidate in root.controller.get_cards(zone):
			if candidate.texture == root.texture:
				return candidate
	var copy := card.copy()
	copy.root = copy
	return copy

## その陣営から見た現在の勝率評価
func evaluate(faction: Faction) -> float:
	if winner == faction:
		return 1.0
	if winner != null:
		return 0.0
	var t0 := Time.get_ticks_usec()
	var t1 := Time.get_ticks_usec()
	var input := BoardVector.new(faction).to_array()
	profile_add("評価 ベクトル化", Time.get_ticks_usec() - t1)
	# 非零次元の数を数える。profileの「秒」欄に合計が入り、
	# 回数で割ると1回あたりの平均非零次元数になる
	var nonzero := 0
	for value in input:
		if value != 0.0:
			nonzero += 1
	profile_add("評価 非零次元数(千分)", nonzero * 1000)
	t1 = Time.get_ticks_usec()
	var result := network_for(faction).predict(input)
	profile_add("評価 順伝播", Time.get_ticks_usec() - t1)
	profile_add("評価", Time.get_ticks_usec() - t0)
	return result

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
	var win_rate := network_for(faction).predict(input)
	# 評価値は出力層のシグモイド適用前の値Zを拡大したもの
	var score := roundi(network_for(faction).layers[-1].Z[0] * EVAL_SCALE*10)
	return "%s:%d%%(%d)" % [label, roundi(win_rate * 100.0), score]

var board_snapshot: BoardSnapshot

## 盤面記録フォルダを未決定に戻す（ShotRecorderへ委譲）
func reset_shots_dir() -> void:
	shot_recorder.reset_shots_dir()

## 現在の盤面を記録する（ShotRecorderへ委譲）
func save_snapshot_shot() -> void:
	shot_recorder.save_snapshot_shot()

## 勝敗をresult.jsonへ書く（ShotRecorderへ委譲）
func save_result(winner_faction: Faction) -> void:
	shot_recorder.save_result(winner_faction)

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


## 決闘終了時に DuelManager から呼ばれる（CpuBatchへ委譲）
func on_duel_finished(finished_winner: Faction) -> void:
	cpu_batch.on_duel_finished(finished_winner)
