class_name SakuraZone
extends Control
#const Board = preload("res://board.gd")

var sakura: int = 0:
	set(v):
		sakura = v
		$Value.text = str(sakura)

## 桜花結晶の受け入れ余力
func headroom(board: Board) -> int:
	return 99
