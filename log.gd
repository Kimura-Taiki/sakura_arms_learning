#class_name Log
#extends Label
#func _ready() -> void:
#	add("Log の準備が完了しました")
#
#func add(row: String):
#	text += row+"\n"
#
#func clear():
#	text = ""

class_name Log
extends Control

@onready var history: RichTextLabel = $PanelContainer/VBoxContainer/ScrollContainer/History

var rows: Array[String] = []


func _ready() -> void:
	add("Log の準備が完了しました")
	for i in range(200):
		add("ログ加筆番号"+str(i))


func add(row: String) -> void:
	rows.append(row)
	_update_history()


func clear() -> void:
	rows.clear()
	_update_history()


func get_all() -> Array[String]:
	return rows.duplicate()


func set_all(new_rows: Array[String]) -> void:
	rows = new_rows.duplicate()
	_update_history()


func _update_history() -> void:
	history.text = "\n".join(rows)
