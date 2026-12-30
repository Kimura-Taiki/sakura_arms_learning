class_name Damage
extends Card
@export var value: int = 0:
	set(v):
		value = v
		if has_node("Value") and not Board.card_omit:
			$Value.text = str(value)
			$LeftTop.text = str(value)
var from_fsz_name: String:
	get:
		return Faction.FSZ_NAME_MAP[from_fsz()]
var to_fsz_name: String:
	get:
		return Faction.FSZ_NAME_MAP[to_fsz()]
var by_reshuffle: bool = false

func from_fsz() -> Faction.FSZ:
	return Faction.FSZ.AllyLife

func to_fsz() -> Faction.FSZ:
	return Faction.FSZ.AllyAura

func name(board: Board) -> String:
	return "被弾："+from_fsz_name+str(value)+"→"+to_fsz_name

func type(board: Board) -> Ability.Type:
	return Ability.Type.None

func sub_type(board: Board) -> Ability.SubType:
	return Ability.SubType.None

func actual(board: Board) -> Ability.Actual:
	return Ability.Actual.Damage

func can_play(board: Board) -> bool:
	return true

func effect(board: Board):
	self.controller.move_sakura(
		from_fsz(), to_fsz(), value
	)
