extends Control
var aura: SakuraZone:
	get:
		return $Aura
var flare: SakuraZone:
	get:
		return $Flare
var life: SakuraZone:
	get:
		return $Life
var vigor: Vigor:
	get:
		return $Vigor

func init_blue():
	$ColorRect.color = "lightskyblue"

func init_red():
	$ColorRect.color = "lightpink"

func init_default_params():
	aura.sakura = 3
	flare.sakura = 0
	life.sakura = 10
	vigor.vigor = 0
	vigor.has_shrunk = false

func add_library(card: Card):
	$Library.add_card(card)

func add_discard(card: Card):
	$Trash.add_discard(card)

func add_played(card: Card):
	$Trash.add_played(card)

# 集中力上限を鑑みつつ集中力を１得る
func add_vigor():
	vigor.add_vigor()

## 集中力下限をにらみつつ集中力を１支払う
func spend_vigor():
	vigor.spend()

## 集中力を０にする
func clear_vigor():
	vigor.clear()

## 畏縮する
func shrink():
	vigor.shrink()

### 山札からカードを１枚引く
#func draw():
#	$Library.draw()

## 山札・伏せ札・捨て札の枚数再描画
func count_again():
	$Library.count_again()
	$Trash.count_again()
