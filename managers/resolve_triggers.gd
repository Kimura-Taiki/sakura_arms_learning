class_name ResolveTriggers
extends Node
var board: Board

## board 代入
func init_resolve_triggers(new_board: Board) -> void:
	board = new_board

## 実働
func resolve(event: Event, turn_player: Faction):
	var triggers := _collect_triggers(event)
	if triggers.is_empty():
		return
	board.add_log("誘発："+event.name)
	await _resolve_triggers(
		#event, _collect_triggers(event), turn_player
		event, triggers, turn_player
	)

## イベントに誘発する効果を採集
func _collect_triggers(event: Event) -> Array[Card]:
	var triggers: Array[Card] = []
	for faction in board.factions:
		for enchant in faction.enchant.get_cards():
			triggers.append_array(enchant.get_trigger_cards(
				board, event
			))
		for ultimate in faction.ultimate.get_cards():
			if ultimate.usage != Card.UsageState.Devoted:
				continue
			triggers.append_array(ultimate.get_trigger_cards(
				board, event
			))
	return triggers

## 誘発効果群を順次解決
func _resolve_triggers(
	event: Event, triggers: Array[Card], faction: Faction
):
	for trigger in triggers:
		trigger.context = Context.trigger_ctx(event)
	while not triggers.is_empty():
		var options := _options(event, triggers)
		var choiced = await ChoiceEffect.new().choice_by_cards(
			options, faction, faction.board
		)
		for option in options:
			option.queue_free()
		triggers.erase(choiced.root)
		choiced.queue_free()

## 複製の選択肢群を作成
func _options(
	event: Event, triggers: Array[Card]
) -> Array[Card]:
	var options: Array[Card] = []
	for original in triggers:
		options.append(original.copy())
	return options
