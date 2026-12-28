class_name Utility
extends Ability

func type(card: Card, board: Board) -> Type:
	return Type.Utility

func actual(card: Card, board: Board) -> Ability.Actual:
	return Actual.Card

func can_play(card: Card, board: Board) -> bool:
	return true

func effect(card: Card, board: Board):
	print("Utility")
