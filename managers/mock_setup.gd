## モックのセットアップ。制作側の都合で盤面を初期配置する処理
##
## Boardから分離した。将来はOverlord側から呼ぶ想定
class_name MockSetup
extends RefCounted


static func setup_mock_faction(faction: Faction) -> void:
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

static func setup_by_duel_setup(board: Board):
	#var textures: Array[String] = []
	#for i in [1, 2, 3, 4, 5, 6, 7]:
	#	textures.append("00_hajimari_a_n_"+str(i))
	#for i in [1, 2, 3]:
	#	textures.append("00_hajimari_a_s_"+str(i))
	#DuelSetup.new().setup(self, textures, textures)
	board.duel_manager = DuelManager.new()
	#duel_manager.duel(self, textures, textures)
	board.duel_manager.duel(
		board,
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

