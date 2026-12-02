extends SceneTree
# CI-only helper to make an Android emulator screenshot small enough for logs.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(1)
		return
	var image := Image.new()
	if image.load(args[0]) != OK or image.is_empty():
		quit(1)
		return
	var h := maxi(1, roundi(float(image.get_height()) * 640.0 / float(image.get_width())))
	image.resize(640, h, Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGB8)
	quit(0 if image.save_jpg(args[1], 0.65) == OK else 1)
