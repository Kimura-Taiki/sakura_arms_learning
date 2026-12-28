class_name Event
extends RefCounted
var name: String:
	get:
		return _name_func()
static func _name_func() -> String:
	return "(無標)"
