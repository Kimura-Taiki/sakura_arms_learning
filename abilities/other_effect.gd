class_name OtherEffect
extends Ability

func actual(card: Card, board: Board) -> Ability.Actual:
	return Actual.Others

func can_play(card: Card, board: Board) -> bool:
	return true

func effect(card: Card, board: Board):
	print("Others")
