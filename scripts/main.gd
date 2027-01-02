extends Node3D

# URBANYX — first playable 3D foundation.
# All starter structures are generated from real 3D meshes so the project
# remains runnable even before external GLB packs are imported.

const ROAD_COST := 100
const HALL_COST := 1200
const ROAD_LENGTH := 12.0
const ROAD_WIDTH := 7.0

var money := 5000
var xp := 0
var level := 1
var city_hall_built := false
var road_count := 0
var population := 0
var jobs := 0
var employed_population := 0
var commercial_count := 0
var power_capacity := 0
var water_capacity := 0
var health_capacity := 0
var waste_capacity := 0
var service_counts := {"power": 0, "water": 0, "health": 0, "waste": 0}
var simulation_timer := 0.0
const TAX_INTERVAL := 15.0
const TAX_PER_RESIDENT := 2
const RESIDENTS_PER_HOUSE := 4
var road_nodes: Array[Node3D] = []
var hud_label: Label
var build_menu: PanelContainer
var message_label: Label
var camera_rig: Node3D
var camera: Camera3D
var dragging := false
var last_pointer := Vector2.ZERO
var touch_points: Dictionary = {}
var placement_kind := ""
var placement_preview: MeshInstance3D
var placement_world_position := Vector3.ZERO
var pointer_position := Vector2.ZERO
var placement_armed := false
var placement_rotation := 0.0
var placed_footprints: Array[Dictionary] = []
var placement_valid := false
var placement_controls: HBoxContainer

func _ready() -> void:
	_setup_environment()
	_build_ground()
	_setup_camera()
	_create_mobile_hud()
	_update_hud()
	message_label.text = "Seu território está vazio. Comece construindo a prefeitura."

func _process(delta: float) -> void:
	if not placement_kind.is_empty():
		_update_placement_preview(pointer_position)
	if city_hall_built and get_tree().get_nodes_in_group("residential").size() > 0:
		simulation_timer += delta
		if simulation_timer >= TAX_INTERVAL:
			simulation_timer -= TAX_INTERVAL
			_simulate_city_cycle()

func _setup_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#45647b")
	sky_material.sky_horizon_color = Color("#b8c7c1")
	sky_material.ground_bottom_color = Color("#53665b")
	sky_material.ground_horizon_color = Color("#9eafa5")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a4b3a8")
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	$WorldEnvironment.environment = environment
	$Sun.light_energy = 1.1
	$Sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(260.0, 260.0)
	ground.mesh = mesh
	ground.position.y = -0.18
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#66875b")
	material.roughness = 1.0
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	# A subtle boundary gives the player a readable buildable territory.
	_add_box(self, Vector3(0, -0.08, 0), Vector3(110, 0.12, 110), Color("#78966a"), false)

func _setup_camera() -> void:
	camera_rig = $CameraRig
	camera = $CameraRig/Camera3D
	camera_rig.position = Vector3(0.0, 76.0, 90.0)
	camera_rig.rotation_degrees = Vector3(-43.0, 0.0, 0.0)
	camera.fov = 48.0
	camera.current = true

func _create_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	var top := PanelContainer.new()
	top.anchor_left = 0.015
	top.anchor_top = 0.02
	top.anchor_right = 0.985
	top.anchor_bottom = 0.135
	top.add_theme_stylebox_override("panel", _panel_style(Color("#172b32"), 0.96))
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	top.add_child(row)
	hud_label = Label.new()
	hud_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_label.add_theme_font_size_override("font_size", 21)
	row.add_child(hud_label)
	var build_button := _make_button("CONSTRUIR", Color("#e4a83d"))
	build_button.pressed.connect(_toggle_build_menu)
	row.add_child(build_button)

	build_menu = PanelContainer.new()
	build_menu.anchor_left = 0.02
	build_menu.anchor_top = 0.16
	build_menu.anchor_right = 0.38
	build_menu.anchor_bottom = 0.94
	build_menu.add_theme_stylebox_override("panel", _panel_style(Color("#172b32"), 0.98))
	root.add_child(build_menu)
	var menu_scroll := ScrollContainer.new()
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_menu.add_child(menu_scroll)
	var menu_column := VBoxContainer.new()
	menu_column.add_theme_constant_override("separation", 8)
	menu_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.add_child(menu_column)
	var menu_title := Label.new()
	menu_title.text = "CONSTRUÇÕES"
	menu_title.add_theme_font_size_override("font_size", 20)
	menu_column.add_child(menu_title)
	var hall_button := _make_button("Prefeitura  •  $1.200", Color("#d69a36"))
	hall_button.pressed.connect(_build_city_hall)
	menu_column.add_child(hall_button)
	var road_button := _make_button("Rua reta  •  $100", Color("#8a9da4"))
	road_button.pressed.connect(_build_road)
	menu_column.add_child(road_button)
	var corner_button := _make_button("Curva  •  $100", Color("#8a9da4"))
	corner_button.pressed.connect(_build_road_corner)
	menu_column.add_child(corner_button)
	var junction_button := _make_button("Cruzamento  •  $150", Color("#8a9da4"))
	junction_button.pressed.connect(_build_road_intersection)
	menu_column.add_child(junction_button)
	var home_button := _make_button("Casa  •  $350", Color("#79a77b"))
	home_button.pressed.connect(_build_house)
	menu_column.add_child(home_button)
	var shop_button := _make_button("Comércio  •  $700", Color("#6eabc0"))
	shop_button.pressed.connect(_build_commercial)
	menu_column.add_child(shop_button)
	var power_button := _make_button("Usina elétrica • $900", Color("#e2c45b"))
	power_button.pressed.connect(_build_power)
	menu_column.add_child(power_button)
	var water_button := _make_button("Estação de água • $800", Color("#65a9d1"))
	water_button.pressed.connect(_build_water)
	menu_column.add_child(water_button)
	var health_button := _make_button("Posto de saúde • $1.000", Color("#d77f83"))
	health_button.pressed.connect(_build_health)
	menu_column.add_child(health_button)
	var waste_button := _make_button("Coleta de lixo • $750", Color("#8eb18a"))
	waste_button.pressed.connect(_build_waste)
	menu_column.add_child(waste_button)
	build_menu.visible = false

	placement_controls = HBoxContainer.new()
	placement_controls.anchor_left = 0.62
	placement_controls.anchor_top = 0.76
	placement_controls.anchor_right = 0.98
	placement_controls.anchor_bottom = 0.86
	placement_controls.add_theme_constant_override("separation", 8)
	root.add_child(placement_controls)
	var rotate_button := _make_button("GIRAR 90°", Color("#e4a83d"))
	rotate_button.pressed.connect(_rotate_placement)
	placement_controls.add_child(rotate_button)
	var cancel_button := _make_button("CANCELAR", Color("#bd7770"))
	cancel_button.pressed.connect(_cancel_placement)
	placement_controls.add_child(cancel_button)
	placement_controls.visible = false

	message_label = Label.new()
	message_label.anchor_left = 0.02
	message_label.anchor_top = 0.87
	message_label.anchor_right = 0.82
	message_label.anchor_bottom = 0.97
	message_label.add_theme_font_size_override("font_size", 19)
	message_label.add_theme_color_override("font_color", Color.WHITE)
	message_label.text = "Seu território está vazio."
	root.add_child(message_label)

	var hint := Label.new()
	hint.anchor_left = 0.70
	hint.anchor_top = 0.91
	hint.anchor_right = 0.98
	hint.anchor_bottom = 0.98
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("#e4eee8"))
	hint.text = "Arraste para mover • pinça/roda para zoom"
	root.add_child(hint)

func _panel_style(color: Color, alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, alpha)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _make_button(caption: String, color: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 50)
	button.add_theme_font_size_override("font_size", 17)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_left = 10
	normal.corner_radius_bottom_right = 10
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", normal)
	button.add_theme_color_override("font_color", Color("#17232a"))
	return button

func _add_box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color, shadow := true) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	item.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	item.material_override = material
	if not shadow:
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

func _add_cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> void:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	item.mesh = mesh
	item.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	item.material_override = material
	parent.add_child(item)

func _add_kenney_model(parent: Node3D, scene_path: String, local_position: Vector3, model_scale: Vector3) -> bool:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_warning("URBANYX: modelo Kenney indisponível: " + scene_path)
		return false
	var instance := packed.instantiate()
	if not instance is Node3D:
		instance.queue_free()
		push_warning("URBANYX: o modelo não possui raiz Node3D: " + scene_path)
		return false
	var model := instance as Node3D
	model.position = local_position
	model.scale = model_scale
	parent.add_child(model)
	return true

func _toggle_build_menu() -> void:
	build_menu.visible = not build_menu.visible

func _build_city_hall() -> void:
	if city_hall_built:
		message_label.text = "A prefeitura já foi construída."
		return
	if money < HALL_COST:
		message_label.text = "Dinheiro insuficiente para a prefeitura."
		return
	_create_city_hall(Vector3.ZERO)
	city_hall_built = true
	money -= HALL_COST
	xp += 50
	message_label.text = "Prefeitura inaugurada! Agora você pode abrir ruas e bairros."
	_check_level()
	_update_hud()
	build_menu.visible = false

func _create_city_hall(origin: Vector3) -> void:
	var building := Node3D.new()
	building.name = "Prefeitura"
	building.position = origin
	add_child(building)
	_add_box(building, Vector3(0, 0.35, 0), Vector3(25, 0.7, 21), Color("#c8c3b2"))
	_add_box(building, Vector3(0, 5.1, 0), Vector3(18, 9.0, 15), Color("#e2d8c2"))
	_add_box(building, Vector3(0, 9.8, 0), Vector3(19, 0.7, 16), Color("#4e6269"))
	_add_box(building, Vector3(0, 11.0, 0), Vector3(8, 2.0, 7), Color("#d5c7a9"))
	_add_box(building, Vector3(0, 12.5, 0), Vector3(9, 0.45, 8), Color("#465b61"))
	_add_box(building, Vector3(0, 14.2, 0), Vector3(0.25, 3.0, 0.25), Color("#d8d5c8"))
	_add_box(building, Vector3(0, 15.8, 0), Vector3(0.2, 0.8, 0.2), Color("#d6a63e"))
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_add_box(building, Vector3(x, 4.8, -7.62), Vector3(1.5, 5.7, 0.22), Color("#6e9ca5"), false)
		_add_box(building, Vector3(x, 4.8, 7.62), Vector3(1.5, 5.7, 0.22), Color("#6e9ca5"), false)
	_add_box(building, Vector3(0, 1.8, -10.7), Vector3(10, 2.5, 0.35), Color("#b5ad9d"))
	_add_box(building, Vector3(0, 3.2, -10.9), Vector3(5, 0.35, 0.15), Color("#d5a83e"))
	_add_box(building, Vector3(0, 0.3, 13.5), Vector3(36, 0.35, 8), Color("#b8b6a8"), false)
	_add_tree(building, Vector3(-16, 0, 12))
	_add_tree(building, Vector3(16, 0, 12))
	_add_tree(building, Vector3(-16, 0, -12))
	_add_tree(building, Vector3(16, 0, -12))

func _add_tree(parent: Node3D, pos: Vector3) -> void:
	_add_cylinder(parent, pos + Vector3(0, 2.0, 0), 0.55, 4.0, Color("#76533b"))
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 3.0
	mesh.height = 6.0
	crown.mesh = mesh
	crown.position = pos + Vector3(0, 5.5, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#397a48")
	crown.material_override = material
	parent.add_child(crown)

func _build_road() -> void:
	_begin_placement("road_straight")

func _build_road_corner() -> void:
	_begin_placement("road_corner")

func _build_road_intersection() -> void:
	_begin_placement("road_intersection")

func _build_house() -> void:
	_begin_placement("house")

func _build_commercial() -> void:
	_begin_placement("commercial")

func _build_power() -> void:
	_begin_placement("power")

func _build_water() -> void:
	_begin_placement("water")

func _build_health() -> void:
	_begin_placement("health")

func _build_waste() -> void:
	_begin_placement("waste")

func _begin_placement(kind: String) -> void:
	if not city_hall_built:
		message_label.text = "Primeiro construa a prefeitura."
		return
	var cost := _construction_cost(kind)
	if money < cost:
		message_label.text = "Dinheiro insuficiente para construir."
		return
	_cancel_placement()
	placement_kind = kind
	placement_armed = false
	placement_rotation = 0.0
	build_menu.visible = false
	placement_controls.visible = true
	placement_preview = MeshInstance3D.new()
	var preview_mesh := BoxMesh.new()
	preview_mesh.size = Vector3(12.0, 0.18, 9.0) if kind == "commercial" or _is_service_kind(kind) else (Vector3(9.0, 0.18, 9.0) if kind == "house" else Vector3(ROAD_WIDTH, 0.2, ROAD_LENGTH))
	placement_preview.mesh = preview_mesh
	var preview_material := StandardMaterial3D.new()
	preview_material.albedo_color = Color(0.25, 0.95, 0.55, 0.48)
	preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	placement_preview.material_override = preview_material
	placement_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(placement_preview)
	message_label.text = "Construções encaixam ao lado das ruas. Toque para escolher e novamente para confirmar." if kind == "house" or kind == "commercial" else "Toque no terreno para posicionar. Toque novamente para confirmar."

func _update_placement_preview(screen_position: Vector2) -> void:
	if placement_preview == null or camera == null:
		return
	var ray_origin := camera.project_ray_origin(screen_position)
	var ray_direction := camera.project_ray_normal(screen_position)
	var ground_plane := Plane(Vector3.UP, 0.0)
	var hit = ground_plane.intersects_ray(ray_origin, ray_direction)
	if hit == null:
		return
	var point: Vector3 = hit
	var grid_size := 1.5 if placement_kind != "house" else 3.0
	var snapped := Vector3(roundf(point.x / grid_size) * grid_size, 0.16, roundf(point.z / grid_size) * grid_size)
	placement_valid = true
	if placement_kind == "house" or placement_kind == "commercial" or _is_service_kind(placement_kind):
		var building_spot := _find_house_spot(snapped, placement_kind)
		placement_valid = bool(building_spot.get("valid", false))
		if placement_valid:
			snapped = building_spot.position
	placement_world_position = snapped
	placement_preview.position = placement_world_position
	placement_preview.rotation_degrees.y = placement_rotation
	if placement_kind != "house" and placement_kind != "commercial" and not _is_service_kind(placement_kind):
		placement_valid = _is_placement_valid(placement_world_position, placement_kind, placement_rotation)
	var mat := placement_preview.material_override as StandardMaterial3D
	mat.albedo_color = Color(0.25, 0.95, 0.55, 0.48) if placement_valid else Color(1.0, 0.2, 0.2, 0.5)

func _find_house_spot(near_position: Vector3, kind: String) -> Dictionary:
	var best_position := Vector3.ZERO
	var best_distance := INF
	var found := false
	var house_size := Vector2(12.0, 9.0) if kind == "commercial" or _is_service_kind(kind) else Vector2(9.0, 9.0)
	for footprint in placed_footprints:
		if str(footprint.get("kind", "")) != "road":
			continue
		var road_pos: Vector3 = footprint.position
		var road_size: Vector2 = footprint.size
		var candidates: Array[Vector3] = [
			Vector3(road_pos.x - (road_size.x + house_size.x) * 0.5 - 1.5, 0.16, road_pos.z),
			Vector3(road_pos.x + (road_size.x + house_size.x) * 0.5 + 1.5, 0.16, road_pos.z),
			Vector3(road_pos.x, 0.16, road_pos.z - (road_size.y + house_size.y) * 0.5 - 1.5),
			Vector3(road_pos.x, 0.16, road_pos.z + (road_size.y + house_size.y) * 0.5 + 1.5)
		]
		for candidate in candidates:
			candidate.x = roundf(candidate.x / 3.0) * 3.0
			candidate.z = roundf(candidate.z / 3.0) * 3.0
			if not _is_placement_valid(candidate, kind, placement_rotation):
				continue
			var distance := Vector2(candidate.x, candidate.z).distance_to(Vector2(near_position.x, near_position.z))
			if distance < best_distance:
				best_distance = distance
				best_position = candidate
				found = true
	return {"valid": found, "position": best_position}

func _placement_size(kind: String, rotation_y: float) -> Vector2:
	var size := Vector2(12.0, 9.0) if kind == "commercial" or _is_service_kind(kind) else (Vector2(9.0, 9.0) if kind == "house" else Vector2(ROAD_WIDTH, ROAD_LENGTH))
	if kind != "house" and int(roundf(rotation_y / 90.0)) % 2 != 0:
		size = Vector2(size.y, size.x)
	return size

func _is_placement_valid(target: Vector3, kind: String, rotation_y: float) -> bool:
	var size := _placement_size(kind, rotation_y)
	if absf(target.x) + size.x * 0.5 > 52.0 or absf(target.z) + size.y * 0.5 > 52.0:
		return false
	if absf(target.x) < (size.x + 25.0) * 0.5 and absf(target.z) < (size.y + 21.0) * 0.5:
		return false
	for footprint in placed_footprints:
		var other_pos: Vector3 = footprint.position
		var other_size: Vector2 = footprint.size
		if absf(target.x - other_pos.x) < (size.x + other_size.x) * 0.5 and absf(target.z - other_pos.z) < (size.y + other_size.y) * 0.5:
			return false
	if (kind == "road_straight" or kind == "road_corner" or kind == "road_intersection") and not _road_has_connection(target, size):
		return false
	return true

func _rectangles_touch(a_pos: Vector3, a_size: Vector2, b_pos: Vector3, b_size: Vector2) -> bool:
	var overlap_x := (a_size.x + b_size.x) * 0.5 - absf(a_pos.x - b_pos.x)
	var overlap_z := (a_size.y + b_size.y) * 0.5 - absf(a_pos.z - b_pos.z)
	return (absf(overlap_x) <= 1.6 and overlap_z >= -0.1) or (absf(overlap_z) <= 1.6 and overlap_x >= -0.1)

func _road_has_connection(target: Vector3, size: Vector2) -> bool:
	if _rectangles_touch(target, size, Vector3.ZERO, Vector2(25.0, 21.0)):
		return true
	for footprint in placed_footprints:
		if str(footprint.get("kind", "")) != "road":
			continue
		if _rectangles_touch(target, size, footprint.position, footprint.size):
			return true
	return false

func _rotate_placement() -> void:
	if placement_kind.is_empty():
		return
	placement_rotation = fposmod(placement_rotation + 90.0, 360.0)
	_update_placement_preview(pointer_position)
	message_label.text = "Rotação: %d°" % int(placement_rotation)

func _confirm_placement() -> void:
	if placement_kind.is_empty() or placement_preview == null:
		return
	var target := placement_world_position
	if not placement_valid:
		message_label.text = "Local ocupado ou fora do terreno. Escolha outra posição."
		return
	var kind := placement_kind
	var rotation := placement_rotation
	_cancel_placement()
	if kind == "house":
		_commit_house(target, rotation)
	elif kind == "commercial":
		_commit_commercial(target, rotation)
	elif _is_service_kind(kind):
		_commit_service(target, rotation, kind)
	else:
		var model_path := "res://assets/kenney_city_builder/models/road-straight-lightposts.glb"
		var label := "Rua reta"
		var cost := ROAD_COST
		if kind == "road_corner":
			model_path = "res://assets/kenney_city_builder/models/road-corner.glb"
			label = "Curva"
		elif kind == "road_intersection":
			model_path = "res://assets/kenney_city_builder/models/road-intersection.glb"
			label = "Cruzamento"
			cost = 150
		_commit_road(model_path, label, cost, rotation, target)

func _cancel_placement() -> void:
	placement_kind = ""
	placement_armed = false
	if is_instance_valid(placement_controls):
		placement_controls.visible = false
	if is_instance_valid(placement_preview):
		placement_preview.queue_free()
	placement_preview = null

func _commit_road(model_path: String, road_label: String, cost: int, rotation_y: float, target: Vector3) -> void:
	if money < cost:
		message_label.text = "Dinheiro insuficiente para construir."
		return
	var road := Node3D.new()
	road.name = "Rua_%02d_%s" % [road_count + 1, road_label.replace(" ", "_")]
	road.position = Vector3(target.x, 0.0, target.z)
	road.rotation_degrees.y = rotation_y
	placed_footprints.append({"position": road.position, "size": _placement_size("road", rotation_y), "kind": "road"})
	add_child(road)
	var added := _add_kenney_model(road, model_path, Vector3.ZERO, Vector3(ROAD_WIDTH, 1.0, ROAD_LENGTH))
	if not added:
		_add_box(road, Vector3(0, 0.04, 0), Vector3(ROAD_WIDTH, 0.22, ROAD_LENGTH), Color("#343d42"))
		_add_box(road, Vector3(-3.35, 0.18, 0), Vector3(0.3, 0.12, ROAD_LENGTH), Color("#c5c0a9"), false)
		_add_box(road, Vector3(3.35, 0.18, 0), Vector3(0.3, 0.12, ROAD_LENGTH), Color("#c5c0a9"), false)
		for mark in range(5):
			_add_box(road, Vector3(0, 0.18, -4.8 + float(mark) * 2.4), Vector3(0.16, 0.04, 1.25), Color("#e6d9a6"), false)
	road_nodes.append(road)
	road_count += 1
	money -= cost
	xp += 10
	message_label.text = "%s construída! +10 XP." % road_label
	_check_level()
	_update_hud()

func _commit_house(target: Vector3, rotation_y: float) -> void:
	if money < 350:
		message_label.text = "Dinheiro insuficiente para construir uma casa."
		return
	var house := Node3D.new()
	var index := get_tree().get_nodes_in_group("residential").size()
	house.name = "Casa_%02d" % (index + 1)
	house.position = Vector3(target.x, 0.0, target.z)
	house.rotation_degrees.y = rotation_y
	placed_footprints.append({"position": house.position, "size": _placement_size("house", rotation_y), "kind": "house"})
	add_child(house)
	house.add_to_group("residential")
	var house_models: Array[String] = [
		"res://assets/kenney_city_builder/models/building-small-a.glb",
		"res://assets/kenney_city_builder/models/building-small-b.glb",
		"res://assets/kenney_city_builder/models/building-small-c.glb",
		"res://assets/kenney_city_builder/models/building-small-d.glb"
	]
	var selected_model := house_models[index % house_models.size()]
	if not _add_kenney_model(house, selected_model, Vector3.ZERO, Vector3(8.0, 8.0, 8.0)):
		_add_box(house, Vector3(0, 2.0, 0), Vector3(9, 4, 8), Color("#e5d3b7"))
		_add_box(house, Vector3(0, 4.8, 0), Vector3(10, 1.5, 9), Color("#a64f42"))
		_add_box(house, Vector3(0, 1.5, -4.1), Vector3(1.5, 2.4, 0.15), Color("#6d9eaa"), false)
		_add_box(house, Vector3(0, 1.2, 4.1), Vector3(1.4, 2.4, 0.15), Color("#6d9eaa"), false)
	_add_tree(house, Vector3(6, 0, 5))
	money -= 350
	xp += 20
	message_label.text = "Casa construída! Capacidade residencial: %d moradores. +20 XP." % (get_tree().get_nodes_in_group("residential").size() * RESIDENTS_PER_HOUSE)
	_check_level()
	_update_hud()

func _commit_commercial(target: Vector3, rotation_y: float) -> void:
	if money < 700:
		message_label.text = "Dinheiro insuficiente para construir o comércio."
		return
	var shop := Node3D.new()
	shop.name = "Comercio_%02d" % (commercial_count + 1)
	shop.position = Vector3(target.x, 0.0, target.z)
	shop.rotation_degrees.y = rotation_y
	placed_footprints.append({"position": shop.position, "size": _placement_size("commercial", rotation_y), "kind": "commercial"})
	add_child(shop)
	if not _add_kenney_model(shop, "res://assets/kenney_city_builder/models/building-small-b.glb", Vector3.ZERO, Vector3(10.0, 8.0, 8.0)):
		_add_box(shop, Vector3(0, 2.5, 0), Vector3(12, 5, 9), Color("#c6b18b"))
		_add_box(shop, Vector3(0, 5.2, 0), Vector3(13, 1.2, 10), Color("#547d88"))
		_add_box(shop, Vector3(0, 1.5, -4.6), Vector3(5, 2.0, 0.18), Color("#6eabc0"), false)
	shop.add_to_group("commercial")
	commercial_count += 1
	jobs += 6
	money -= 700
	xp += 30
	message_label.text = "Comércio inaugurado! +6 empregos e +30 XP."
	_check_level()
	_update_hud()

func _is_service_kind(kind: String) -> bool:
	return kind == "power" or kind == "water" or kind == "health" or kind == "waste"

func _construction_cost(kind: String) -> int:
	match kind:
		"house": return 350
		"commercial": return 700
		"power": return 900
		"water": return 800
		"health": return 1000
		"waste": return 750
		"road_intersection": return 150
		_: return ROAD_COST

func _commit_service(target: Vector3, rotation_y: float, kind: String) -> void:
	var cost := _construction_cost(kind)
	if money < cost:
		message_label.text = "Dinheiro insuficiente para este serviço."
		return
	var service := Node3D.new()
	var label := ""
	var tint := Color("#d8c66b")
	var capacity := 40
	match kind:
		"power":
			label = "Usina_Eletrica"
			tint = Color("#d8c66b")
			power_capacity += 40
		"water":
			label = "Estacao_de_Agua"
			tint = Color("#62a9d4")
			water_capacity += 40
		"health":
			label = "Posto_de_Saude"
			tint = Color("#d77f83")
			capacity = 80
			health_capacity += capacity
		"waste":
			label = "Coleta_de_Lixo"
			tint = Color("#8eb18a")
			capacity = 80
			waste_capacity += capacity
	service.name = "%s_%02d" % [label, int(service_counts[kind]) + 1]
	service.position = Vector3(target.x, 0.0, target.z)
	service.rotation_degrees.y = rotation_y
	placed_footprints.append({"position": service.position, "size": _placement_size(kind, rotation_y), "kind": "service"})
	add_child(service)
	_add_box(service, Vector3(0, 2.2, 0), Vector3(11.0, 4.4, 8.0), tint)
	_add_box(service, Vector3(0, 4.6, 0), Vector3(12.0, 0.6, 9.0), Color("#52666a"))
	if kind == "power":
		_add_box(service, Vector3(-3.0, 6.0, 0), Vector3(1.2, 3.0, 1.2), Color("#e0d6b4"))
		_add_box(service, Vector3(3.0, 6.0, 0), Vector3(1.2, 3.0, 1.2), Color("#e0d6b4"))
	elif kind == "water":
		_add_cylinder(service, Vector3(0, 6.0, 0), 2.4, 3.0, Color("#8fc5d9"))
	elif kind == "health":
		_add_box(service, Vector3(0, 5.1, -4.2), Vector3(2.0, 1.2, 0.2), Color("#f3e9e5"))
		_add_box(service, Vector3(0, 5.1, -4.35), Vector3(0.5, 2.0, 0.25), Color("#c34e54"))
	elif kind == "waste":
		for bin_x in [-3.0, 0.0, 3.0]:
			_add_box(service, Vector3(bin_x, 1.2, 5.0), Vector3(1.8, 2.4, 1.8), Color("#526b59"))
	service_counts[kind] = int(service_counts[kind]) + 1
	jobs += 4
	money -= cost
	xp += 35
	message_label.text = "%s construído! Capacidade de atendimento ampliada." % label.replace("_", " ")
	_check_level()
	_update_hud()

func _simulate_city_cycle() -> void:
	var housing_capacity := get_tree().get_nodes_in_group("residential").size() * RESIDENTS_PER_HOUSE
	var service_capacity := mini(mini(power_capacity, water_capacity), mini(health_capacity, waste_capacity))
	var supported_population := mini(housing_capacity, service_capacity)
	if population < supported_population:
		population = mini(population + maxi(1, int(ceil(float(supported_population - population) / 3.0))), supported_population)
	employed_population = mini(population, jobs)
	var tax_income := population * TAX_PER_RESIDENT + commercial_count * 25
	money += tax_income
	message_label.text = "Impostos: $%d | Moradores: %d/%d | Empregados: %d/%d." % [tax_income, population, supported_population, employed_population, population]
	_update_hud()

func _check_level() -> void:
	while xp >= level * 100:
		level += 1
		money += 500
		message_label.text = "NÍVEL %d! Recompensa de $500 recebida." % level

func _update_hud() -> void:
	if hud_label:
		var housing_capacity := get_tree().get_nodes_in_group("residential").size() * RESIDENTS_PER_HOUSE
		var service_capacity := mini(mini(power_capacity, water_capacity), mini(health_capacity, waste_capacity))
		hud_label.text = "URBANYX   NÍV %d   XP %d   POP %d/%d   SERV %d   EMP %d   $%d" % [level, xp, population, housing_capacity, service_capacity, employed_population, money]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			camera.position.z = maxf(24.0, camera.position.z - 8.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			camera.position.z = minf(150.0, camera.position.z + 8.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not placement_kind.is_empty():
				pointer_position = event.position
				_update_placement_preview(pointer_position)
				_confirm_placement()
			else:
				dragging = event.pressed
				last_pointer = event.position
	elif event is InputEventMouseMotion:
		if not placement_kind.is_empty():
			pointer_position = event.position
			_update_placement_preview(pointer_position)
		elif dragging:
			_pan_camera(event.position - last_pointer)
			last_pointer = event.position
	elif event is InputEventScreenTouch:
		if event.pressed:
			if not placement_kind.is_empty() and touch_points.is_empty():
				pointer_position = event.position
				_update_placement_preview(pointer_position)
				if placement_armed:
					_confirm_placement()
				else:
					placement_armed = true
					message_label.text = "Local selecionado. Toque novamente para confirmar."
			touch_points[event.index] = event.position
		else:
			touch_points.erase(event.index)
			if touch_points.is_empty():
				dragging = false
	elif event is InputEventScreenDrag:
		if not placement_kind.is_empty() and touch_points.size() == 1:
			pointer_position = event.position
			_update_placement_preview(pointer_position)
		elif touch_points.size() == 1:
			var previous: Vector2 = touch_points.get(event.index, event.position)
			_pan_camera(event.position - previous)
			touch_points[event.index] = event.position
		elif touch_points.size() >= 2:
			# Pinch zoom: compare this finger's previous position with the
			# other finger's last known position before updating the touch map.
			var previous: Vector2 = touch_points.get(event.index, event.position)
			var other_position := Vector2.ZERO
			var found_other := false
			for touch_index in touch_points.keys():
				if int(touch_index) != event.index:
					other_position = touch_points[touch_index]
					found_other = true
					break
			if found_other:
				var old_distance := previous.distance_to(other_position)
				var new_distance := event.position.distance_to(other_position)
				var pinch_delta := new_distance - old_distance
				camera.position.z = clampf(camera.position.z - pinch_delta * 0.18, 24.0, 150.0)
			touch_points[event.index] = event.position

func _pan_camera(delta: Vector2) -> void:
	var speed := maxf(0.035, camera.position.z * 0.0012)
	camera_rig.position.x -= delta.x * speed
	camera_rig.position.z -= delta.y * speed
	camera_rig.position.x = clampf(camera_rig.position.x, -105.0, 105.0)
	camera_rig.position.z = clampf(camera_rig.position.z, -105.0, 105.0)
