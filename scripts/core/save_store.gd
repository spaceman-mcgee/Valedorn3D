class_name ValSave3D
extends RefCounted

const VERSION := 1
const FILE := "user://adventure.cfg"

static func write(data: Dictionary, path := FILE) -> Error:
	var file := ConfigFile.new()
	file.set_value("save", "version", VERSION)
	for key: String in data:
		file.set_value("game", key, data[key])
	var pending := path + ".pending"
	var error := file.save(pending)
	if error != OK:
		return error
	var backup := path + ".backup"
	if FileAccess.file_exists(path):
		error = DirAccess.rename_absolute(path, backup)
		if error != OK:
			return error
	error = DirAccess.rename_absolute(pending, path)
	if error != OK and FileAccess.file_exists(backup):
		DirAccess.rename_absolute(backup, path)
	return error

static func read(path := FILE) -> Dictionary:
	for candidate in [path, path + ".backup"]:
		var file := ConfigFile.new()
		if file.load(candidate) != OK or file.get_value("save", "version", 0) != VERSION or not file.has_section("game"):
			continue
		var data := {}
		for key: String in file.get_section_keys("game"):
			data[key] = file.get_value("game", key)
		return data
	return {}
