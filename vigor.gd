class_name Vigor
extends Control
signal spend_vigor

var vigor: int = 0:
	set(value):
		vigor = value
		$Value.text = str(vigor)
		if vigor == 0:
			$Button.hide()
		else:
			$Button.show()

var has_shrunk: bool = false:
	set(value):
		has_shrunk = value
		if has_shrunk:
			$ShrinkIcon.show()
		else:
			$ShrinkIcon.hide()

## 集中力上限を鑑みつつ集中力を１得る
##
## 総合ルールでは集中力増加全般を畏縮が打ち消しているので畏縮処理を含む
func add_vigor():
	if has_shrunk:
		has_shrunk = false
		return
	if vigor < 2:
		vigor += 1

## 集中力下限をにらみつつ集中力を１支払う
func spend():
	assert(vigor > 0, "集中力が０以下なのに支払った")
	vigor -= 1

## 集中力を０にする
func clear():
	vigor = 0

## 畏縮する
func shrink():
	has_shrunk = true

## $Vigor/Button の _on_pressed を use_vigor に置換
func _on_button_pressed() -> void:
	spend_vigor.emit()
