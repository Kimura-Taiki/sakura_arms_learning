class_name Megami
extends RefCounted
## メガミの名前
var name: String:
	get:
		return name_func()
## 眼前構築カードプールの一覧
var card_pool: Array[String]:
	get:
		return card_pool_func()
## メガミ関連クラスの呼び出し用ファイル名
var path: String:
	get:
		return path_func()

static func create(p: String) -> Megami:
	var script := load(
		"res://megamis/m_" + p + ".gd") as Script
	assert(
		script != null, "メガミのスクリプトが見つかりません: " + p)

	var megami := script.new() as Megami
	assert(megami != null, "Megamiを継承していません: " + p)

	return megami

## メガミの名前を定義する関数
##
## 実際には name プロパティが代行
func name_func() -> String:
	assert(false, "無色メガミの name 呼出は想定外")
	return ""

## メガミ関連クラスの呼び出し用ファイル名を定義する関数
##
## 実際には megami_path プロパティが代行
func path_func() -> String:
	assert(false, "無色メガミの megami_path 呼出は想定外")
	return ""

## 眼前構築カードプールの一覧を定義する関数
##
## 実際には card_pool プロパティが代行
func card_pool_func() -> Array[String]:
	assert(false, "無色メガミの card_pool 呼出は想定外")
	return []
