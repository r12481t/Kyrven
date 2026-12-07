extends Control
## Test-only world slot selector. No campaign, deletion or overwrite UI.
const Slots = preload("res://scripts/world_slots.gd")
var slots = Slots.new()
var slot_input: LineEdit
var message: Label

func _ready() -> void:
	var panel := VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -220
	panel.offset_right = 220
	panel.offset_top = -200
	panel.offset_bottom = 200
	add_child(panel)
	var title := Label.new()
	title.text = "WORLD SANDBOX — NOT FINAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var description := Label.new()
	description.text = "Use lowercase letters, numbers, hyphen or underscore.\nA slot saves its structure seed and flight position.\nUse Save & Exit in flight to save."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(description)
	slot_input = LineEdit.new()
	slot_input.placeholder_text = "Save slot name"
	slot_input.max_length = 32
	slot_input.custom_minimum_size.y = 52
	panel.add_child(slot_input)
	var create_button := Button.new()
	create_button.text = "CREATE NEW SLOT"
	create_button.custom_minimum_size.y = 52
	create_button.pressed.connect(func(): _open_slot(true))
	panel.add_child(create_button)
	var load_button := Button.new()
	load_button.text = "CONTINUE EXISTING SLOT"
	load_button.custom_minimum_size.y = 52
	load_button.pressed.connect(func(): _open_slot(false))
	panel.add_child(load_button)
	var back_button := Button.new()
	back_button.text = "BACK TO FLIGHT TEST"
	back_button.custom_minimum_size.y = 52
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://flight_test.tscn"))
	panel.add_child(back_button)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(message)

func _prepare_slot(slot: String, create_new: bool) -> Dictionary:
	return slots.create_random(slot) if create_new else slots.load_slot(slot)

func _open_slot(create_new: bool) -> void:
	var slot := slot_input.text.strip_edges()
	var result: Dictionary = _prepare_slot(slot, create_new)
	if not result.ok:
		message.text = result.error
		return
	Engine.set_meta("kyrven_world_slot", slot)
	Engine.set_meta("kyrven_map_prototype", true)
	var error := get_tree().change_scene_to_file("res://world_test.tscn")
	if error != OK:
		message.text = "Cannot open sandbox: %s" % error_string(error)
