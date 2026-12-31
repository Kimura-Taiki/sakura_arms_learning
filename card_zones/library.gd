extends Button
var pile: Pile:
	get:
		return $Pile
signal show_cards(cards: Array[Card])

func count_again():
	if Board.card_omit:
		return
	$Value.text = str($Pile.get_card_count())

func add_card(card: Card):
	$Pile.add_card(card, Card.Zone.Library)
	count_again()
	#$Value.text = str($Pile.get_card_count())

### 山札からカードを１枚引く
###
### 焦燥処理も便宜的に実装
#func draw():
#	var cards := pile.get_cards()
#	if cards.is_empty():
#		assert(false, "焦燥")
#	var pile_top := cards[0]
#	var ctrl := pile_top.controller
#	var board := ctrl.board
#	ctrl.add_hand(pile_top)
#	$Value.text = str($Pile.get_card_count())
#	board.add_log(
#		ctrl.fc_name+"は『"+pile_top.name(board)+"』を引く"
#	)

func _on_pressed() -> void:
	show_cards.emit($Pile.get_cards())
