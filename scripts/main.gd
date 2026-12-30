extends Node3D

const CITY_HALL := "res://assets/buildings/city-hall-light.glb"
const ROAD := "res://assets/roads/road-segment-straight.glb"

var money := 5000
var xp := 0
var level := 1
var city_hall_built := false
var road_count := 0
var hud_label: Label
var build_menu: PanelContainer
var message_label: Label

func _ready() -> void:
	_setup_environment()
	_build_ground()
	_setup_camera()
	_create_mobile_hud()
	_update_hud()
	print("URBANYX: new city ready — empty land, $5000, level 1.")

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
	environment.ambient_light_color = Color("#82918a")
	environment.ambient_light_energy = 0.32
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	$WorldEnvironment.environment = environment

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(220.0, 220.0)
	mesh.subdivide_width = 80
	mesh.subdivide_depth = 80
	ground.mesh = mesh
	ground.position.y = -0.12
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#64845b")
	material.roughness = 1.0
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

func _setup_camera() -> void:
	$CameraRig.position = Vector3(0.0, 92.0, 112.0)
	$CameraRig.rotation_degrees = Vector3(-39.0, 0.0, 0.0)
	$CameraRig/Camera3D.fov = 48.0

func _create_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	var top := PanelContainer.new()
	top.anchor_left = 0.02
	top.anchor_top = 0.025
	top.anchor_right = 0.98
	top.anchor_bottom = 0.14
	top.add_theme_stylebox_override("panel", _panel_style(Color("#172b32"), 0.94))
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	top.add_child(row)
	hud_label = Label.new()
	hud_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_label.add_theme_font_size_override("font_size", 22)
	row.add_child(hud_label)
	var build_button := _make_button("CONSTRUIR", Color("#e4a83d"))
	build_button.pressed.connect(_toggle_build_menu)
	row.add_child(build_button)

	build_menu = PanelContainer.new()
	build_menu.anchor_left = 0.02
	build_menu.anchor_top = 0.17
	build_menu.anchor_right = 0.36
	build_menu.anchor_bottom = 0.55
	build_menu.add_theme_stylebox_override("panel", _panel_style(Color("#172b32"), 0.97))
	root.add_child(build_menu)
	var menu_column := VBoxContainer.new()
	menu_column.add_theme_constant_override("separation", 12)
	build_menu.add_child(menu_column)
	var menu_title := Label.new()
	menu_title.text = "PRIMEIRAS CONSTRUÇÕES"
	menu_title.add_theme_font_size_override("font_size", 19)
	menu_column.add_child(menu_title)
	var hall_button := _make_button("Prefeitura  •  $1.200", Color("#d69a36"))
	hall_button.pressed.connect(_build_city_hall)
	menu_column.add_child(hall_button)
	var road_button := _make_button("Estrada  •  $100", Color("#668a9a"))
	road_button.pressed.connect(_build_road)
	menu_column.add_child(road_button)
	build_menu.visible = false

	message_label = Label.new()
	message_label.anchor_left = 0.02
	message_label.anchor_top = 0.88
	message_label.anchor_right = 0.75
	message_label.anchor_bottom = 0.96
	message_label.add_theme_font_size_override("font_size", 20)
	message_label.add_theme_color_override("font_color", Color("#ffffff"))
	message_label.text = "Um novo território espera por você. Construa sua cidade do zero!"
	root.add_child(message_label)

func _panel_style(color: Color, alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, alpha)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _make_button(caption: String, color: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 54)
	button.add_theme_font_size_override("font_size", 18)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.corner_radius_top_left = 10
	normal.corner_radius_top_right = 10
	normal.corner_radius_bottom_left = 10
	normal.corner_radius_bottom_right = 10
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", normal)
	button.add_theme_color_override("font_color", Color("#17232a"))
	return button

func _toggle_build_menu() -> void:
	build_menu.visible = not build_menu.visible

func _build_city_hall() -> void:
	if city_hall_built:
		message_label.text = "A prefeitura já foi construída."
		return
	if money < 1200:
		message_label.text = "Dinheiro insuficiente para construir a prefeitura."
		return
	if _add_asset(CITY_HALL, Vector3.ZERO):
		city_hall_built = true
		money -= 1200
		xp += 50
		message_label.text = "Prefeitura construída! Sua cidade começou a existir."
		_check_level()
		_update_hud()
		build_menu.visible = false

func _build_road() -> void:
	if not city_hall_built:
		message_label.text = "Construa a prefeitura primeiro para liberar as estradas."
		return
	if money < 100:
		message_label.text = "Dinheiro insuficiente para construir uma estrada."
		return
	var road_position := Vector3(0.0, 0.02, 13.0 + float(road_count) * 11.8)
	if _add_asset(ROAD, road_position):
		road_count += 1
		money -= 100
		xp += 10
		message_label.text = "Estrada construída! +10 XP."
		_check_level()
		_update_hud()

func _add_asset(asset_path: String, world_position: Vector3) -> bool:
	var packed := load(asset_path) as PackedScene
	if packed == null:
		push_error("URBANYX: asset unavailable: %s" % asset_path)
		message_label.text = "Não foi possível carregar este edifício."
		return false
	var instance := packed.instantiate()
	if instance == null:
		return false
	instance.position = world_position
	add_child(instance)
	return true

func _check_level() -> void:
	var next_level_xp := level * 100
	while xp >= next_level_xp:
		level += 1
		money += 500
		message_label.text = "NÍVEL %d! Você recebeu $500 de recompensa." % level
		next_level_xp = level * 100

func _update_hud() -> void:
	if hud_label:
		hud_label.text = "URBANYX     NÍVEL %d     XP %d     DINHEIRO  $%d" % [level, xp, money]
