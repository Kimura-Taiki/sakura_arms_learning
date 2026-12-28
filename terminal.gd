class_name Terminal
extends Control
const ICON_STANDARD: Texture2D = preload(
	"res://pic/icon_standard.png"
)
const ICON_FULL_POWER: Texture2D = preload(
	"res://pic/icon_full_power.png"
)
const ICON_TERMINAL: Texture2D = preload(
	"res://pic/icon_terminal.png"
)
@export var has_standarded: bool = false
@export var has_full_powered: bool = false
@export var terminal: bool = false

func do_clear_restrictions(board: Board, faction: Faction):
	has_standarded = false
	has_full_powered = false
	terminal = false
	$Icon.texture = null

func do_standard_action(board: Board, faction: Faction):
	if has_standarded:
		return
	has_standarded = true
	board.add_log(faction.fc_name+"は標準行動を選択")
	board.add_log("")
	if has_full_powered or terminal:
		return
	$Icon.texture = ICON_STANDARD

func do_full_power_action(board: Board, faction: Faction):
	if has_full_powered:
		return
	has_full_powered = true
	board.add_log(faction.fc_name+"は全力行動を選択")
	board.add_log("")
	if terminal:
		return
	$Icon.texture = ICON_FULL_POWER

func do_terminate(board: Board, faction: Faction):
	if terminal:
		return
	terminal = true
	board.add_log(faction.fc_name+"は終端")
	board.add_log("")
	$Icon.texture = ICON_TERMINAL

## 三行動阻害を同時指定。ゲーム上の動きとしては用いず、写真の復元に使う
func init_terminals(hs: bool, hfp: bool, t: bool) -> void:
	has_standarded = hs
	has_full_powered = hfp
	terminal = t
	if terminal:
		$Icon.texture = ICON_TERMINAL
	elif has_full_powered:
		$Icon.texture = ICON_FULL_POWER
	elif has_standarded:
		$Icon.texture = ICON_STANDARD
	else:
		$Icon.texture = null
