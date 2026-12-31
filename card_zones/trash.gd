extends Button

signal show_cards(cards: Array[Card])

func count_again():
	if Board.card_omit:
		return
	$DiscardValue.text = "伏"+str(
		$DiscardPile.get_card_count()
	)
	$PlayedValue.text = "捨"+str(
		$PlayedPile.get_card_count()
	)

func add_discard(card: Card):
	$DiscardPile.add_card(card, Card.Zone.Discard)
	card.darkened = true
	count_again()
	#$DiscardValue.text = "伏"+str(
	#	$DiscardPile.get_card_count()
	#)

func add_played(card: Card):
	$PlayedPile.add_card(card, Card.Zone.Played)
	count_again()
	#$PlayedValue.text = "捨"+str(
	#	$PlayedPile.get_card_count()
	#)

func _on_pressed() -> void:
	show_cards.emit(
		$DiscardPile.get_cards()+
		$PlayedPile.get_cards()
	)
