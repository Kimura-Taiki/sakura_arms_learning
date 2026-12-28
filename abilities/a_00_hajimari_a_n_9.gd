extends Enchant
const DISENCHANT_ATTACK_TEXTURE := "00_hajimari_a_n_9_atk"

func default_name() -> String:
	return "影の罠"

func charge(card: Card, board: Board) -> int:
	return 2

func get_trigger_cards(
	card: Card, board: Board, event: Event
) -> Array[Card]:
	return _unguarded_trigger_cards(card, event)

func disenchant(card: Card, board: Board):
	await AttackExecute.new().execute_temporary(
		[DISENCHANT_ATTACK_TEXTURE], card, board
	)
