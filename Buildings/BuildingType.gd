class_name BuildingType
extends RefCounted

var build_type: String = "" # класс постройки
var build_name: String = "" # название постройки
var allowed_parts: Array[String] = []  # разрешенные части постройки

func _init(build_type: String = "", build_name: String = "", parts: Array[String] = []) -> void:
	build_type = build_type
	build_name = build_name
	allowed_parts = parts
	
func allows(part_id: String) -> bool:
	return part_id in allowed_parts
