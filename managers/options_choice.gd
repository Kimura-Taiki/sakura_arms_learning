## カード群を受け取り、プレイヤーに１枚選択させる関数
##
## ActionSelect との違いは不可逆でありプレイヤーに選択を強いる点
class_name OptionsChoice
extends Node

var board: Board
var cards: Array[Card] = []
var choice_list: CardList:
	get:
		return board.get_node("ChoiceList")
signal choiced_complete(card: Card)

func init_choice(new_board: Board):
	board = new_board

## 不可逆選択一般用の非同期関数
##
## 選択肢全般はこれを基盤としているのでログは付けない
## 選択肢の削除はしない
func choice_card(
	new_cards: Array[Card]
) -> Card:
	cards = new_cards
	choice_list.show_cards(cards, callback)
	board.view_source = choice_list
	board.exit_view_mode()
	var choiced_card: Card = await choiced_complete
	board.free_view_mode()
	return choiced_card.root

func callback(card: Card):
	choiced_complete.emit(card)
