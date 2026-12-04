extends Control
## Local pack loading proof of concept, not the authenticated branch browser.
## Loading a pack runs its scripts with this app's privileges: trusted builds only.

var status: Label
var picker: FileDialog
var pack_loaded := false

func _ready() -> void:
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layout.offset_left = -300
	layout.offset_top = -120
	layout.offset_right = 300
	layout.offset_bottom = 120
	add_child(layout)
	var title := Label.new()
	title.text = "KYRVEN TEST HOST · EXPERIMENTAL"
	layout.add_child(title)
	status = Label.new()
	status.text = "Load a trusted Godot 4.4.1 test pack. Restart to switch builds."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(status)
	var button := Button.new()
	button.text = "Select local test pack"
	button.pressed.connect(_open_picker)
	layout.add_child(button)
	picker = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.add_filter("*.pck", "Godot test pack")
	picker.file_selected.connect(_launch_pack)
	add_child(picker)

func _open_picker() -> void:
	picker.popup_centered_ratio(0.85)

func _launch_pack(path: String) -> void:
	if pack_loaded:
		status.text = "Restart the host before loading a different pack."
		return
	if not ProjectSettings.load_resource_pack(path, false):
		status.text = "Could not load this pack. Check the engine version and file."
		return
	pack_loaded = true
	# A failed pack cannot be unloaded safely. Do not load another in this process.
	var packed := load("res://flight_test.tscn") as PackedScene
	if packed == null:
		status.text = "This pack has no compatible flight scene. Restart the host."
		return
	var result := get_tree().change_scene_to_packed(packed)
	if result != OK:
		status.text = "Unable to launch this build. Restart the host."
