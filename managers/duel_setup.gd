class_name DuelSetup
extends RefCounted

var board: Board


## 決闘盤面を設定し先手第１ターンができるようになるまで
##
## 暫定的に先手を青側固定にする。そっちの方がテストし易いから
func setup(new_board: Board, blue_db: DeckBuild, red_db: DeckBuild):
	board = new_board
	_init_factions(blue_db, red_db, 3, 0, 10)
	_init_field(10, 0, 1)
	for _i in range(3):
		for faction in board.factions:
			faction.draw()
	_log_start()


## 決闘盤面を設定し先手第５ターンができるようになるまで
##
## ４前進２宿し１集中、ライフ１を２回オーラ２を１回で１０Ap消費
## 開始フェイズ前のリソースは手札２集中０の後手集中１伏せ１
func quick_setup(new_board: Board, blue_db: DeckBuild, red_db: DeckBuild):
	board = new_board
	_init_factions(blue_db, red_db, 4, 3, 7)
	_init_field(2, 2, 9)
	for i in range(3):
		for faction in board.factions:
			faction.draw()
			# 最初に引いた１枚は伏せ札にする
			if i == 0:
				faction.add_discard(faction.hand.get_cards()[0])
	_log_start()


## 両陣営の初期化
func _init_factions(
	blue_db: DeckBuild, red_db: DeckBuild,
	aura: int, flare: int, life: int
):
	_init_params(board.blue, blue_db, aura, flare, life)
	_init_params(board.red, red_db, aura, flare, life)


## 一陣営のカードと各種値の初期化
func _init_params(
	faction: Faction, db: DeckBuild,
	aura: int, flare: int, life: int
):
	_remove_all_cards(faction)
	faction.recognized_textures.clear()
	for texture in db.textures:
		var card := faction.new_card(texture)
		if card.default_is_ultimate():
			faction.add_ultimate(card)
		else:
			faction.add_library(card)
	faction.reshuffle()
	faction.megamis = db.megamis.duplicate()
	faction.aura.sakura = aura
	faction.flare.sakura = flare
	faction.life.sakura = life
	faction.vigor.vigor = 0
	faction.vigor.has_shrunk = false


## 陣営が持つカードをすべて破棄
func _remove_all_cards(faction: Faction):
	for zone in [
		Faction.FCZ.AllyLibrary,
		Faction.FCZ.AllyHand,
		Faction.FCZ.AllyUltimate,
		Faction.FCZ.AllyDiscard,
		Faction.FCZ.AllyPlayed,
		Faction.FCZ.AllyEnchant,
	]:
		for card in faction.get_cards(zone):
			var parent := card.get_parent()
			if parent:
				parent.remove_child(card)
			card.queue_free()


## 間合・ダスト・手番の設定と後手への集中力付与
func _init_field(distance: int, shadow: int, turn_count: int):
	board.distance.sakura = distance
	board.shadow.sakura = shadow
	board.turn_player = board.blue
	board.turn_count = turn_count
	board.turn_player.opposite.add_vigor()


## それまでのログを消して開始を記録
func _log_start():
	board.clear_log()
	board.add_log(" ---------------- ")
	board.add_log("決闘開始")
	board.add_log(" ---------------- ")
	board.add_log("")
	board.add_log("")
