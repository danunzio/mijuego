extends SceneTree

const SOURCE := "res://assets/generated/vanguard_commando_rigged_sheet_v3.png"
const OUTPUT_DIR := "res://assets/generated/vanguard_commando_rigged"
const FRAME_SIZE := Vector2i(480, 480)
const VISIBLE_HEIGHT := 400
const HEAD_ANCHOR_Y := 40
const CLEAN_BORDER := 2

func _initialize() -> void:
	var source := Image.load_from_file(SOURCE)
	if source == null or source.is_empty():
		printerr("No se pudo cargar: " + SOURCE)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var names := ["idle_0", "idle_1", "idle_2", "hit", "walk_0", "walk_1", "walk_2", "walk_3"]
	var figures: Array[Image] = []
	for index in 8:
		var x0 := roundi(float(index % 4) * float(source.get_width()) / 4.0)
		var x1 := roundi(float(index % 4 + 1) * float(source.get_width()) / 4.0)
		var y0 := roundi(float(index / 4) * float(source.get_height()) / 2.0)
		var y1 := roundi(float(index / 4 + 1) * float(source.get_height()) / 2.0)
		var cell := source.get_region(Rect2i(x0, y0, x1 - x0, y1 - y0))
		# Los generadores pueden dejar puntos aislados pegados al límite de una
		# celda. Limpiar sólo el margen exterior no toca ninguna silueta válida.
		var transparent := Color(0, 0, 0, 0)
		cell.fill_rect(Rect2i(0, 0, cell.get_width(), CLEAN_BORDER), transparent)
		cell.fill_rect(Rect2i(0, cell.get_height() - CLEAN_BORDER, cell.get_width(), CLEAN_BORDER), transparent)
		cell.fill_rect(Rect2i(0, 0, CLEAN_BORDER, cell.get_height()), transparent)
		cell.fill_rect(Rect2i(cell.get_width() - CLEAN_BORDER, 0, CLEAN_BORDER, cell.get_height()), transparent)
		var used := cell.get_used_rect()
		if used.size == Vector2i.ZERO:
			printerr("Frame vacío: %d" % index)
			quit(1)
			return
		figures.append(cell.get_region(used))
	# Todos los cuadros comparten la escala del idle principal y se alinean por
	# la cabeza. Las piernas pueden extenderse sin mover torso, brazos o manos.
	var ratio := float(VISIBLE_HEIGHT) / float(maxi(figures[0].get_height(), 1))
	for index in figures.size():
		var figure := figures[index]
		var target_width := maxi(1, roundi(float(figure.get_width()) * ratio))
		var target_height := maxi(1, roundi(float(figure.get_height()) * ratio))
		figure.resize(target_width, target_height, Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create_empty(FRAME_SIZE.x, FRAME_SIZE.y, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(0, 0, 0, 0))
		var destination := Vector2i((FRAME_SIZE.x - target_width) / 2, HEAD_ANCHOR_Y)
		canvas.blend_rect(figure, Rect2i(Vector2i.ZERO, figure.get_size()), destination)
		var output := "%s/%s.png" % [OUTPUT_DIR, names[index]]
		var error := canvas.save_png(output)
		if error != OK:
			printerr("No se pudo guardar %s: %s" % [output, error_string(error)])
			quit(1)
			return
	print("VANGUARD_SHEET_PREPARED frames=8 size=%s" % str(FRAME_SIZE))
	quit(0)
