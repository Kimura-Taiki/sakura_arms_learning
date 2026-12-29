class_name ChoiceEffect
extends Node

func choice(
	textures: Array[String], faction: Faction, board: Board
) -> void:
	var options: Array[Card] = []
	for texture in textures:
		options.append(faction.new_card(texture))
	await choice_by_cards(options, faction, board)
	for c in options:
		c.queue_free()

## カード群が予め作成された状態での選択。選んだカードを戻り値とする
##
## 選択肢のカード群の削除まではしないので注意
func choice_by_cards(
	options: Array[Card], faction: Faction, board: Board
) -> Card:
	var choiced_card: Card
	if options.is_empty():
		board.add_log(faction.fc_name+"には選択肢が無かった")
	elif options.size() == 1:
		# board.choice_card は root を返すので、単一選択肢でも
		# 戻り値の同一性を揃える。揃えないと呼び出し側で
		# root 側のカードが解放されずリークする
		choiced_card = options[0].root
	else:
		choiced_card = await board.choice_card(options, faction)
	board.add_log(
		faction.fc_name+"は以下から【"+
		choiced_card.name(board)+"】を選択"
	)
	for option in options:
		board.add_log(" - 【"+option.name(board)+"】")
	await EffectExecute.new().execute(choiced_card, board)
	return choiced_card
