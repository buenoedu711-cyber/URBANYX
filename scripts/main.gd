extends Node3D

const GRID := 11.8
const BLOCK_STEP := GRID * 3.0
const ROAD := "res://assets/roads/road-segment-straight.glb"
const CROSS := "res://assets/roads/road-intersection-4way.glb"
const CITY_HALL := "res://assets/buildings/city-hall-light.glb"
const SHOP := "res://assets/buildings/corner-shop-light.glb"
const PLAZA := "res://assets/props/city-plaza-light.glb"
const PARK := "res://assets/props/city-park.glb"
const STREET_LIGHT := "res://assets/props/street-light.glb"
const TRAFFIC_LIGHT := "res://assets/props/traffic-light.glb"
const BUS := "res://assets/vehicles/city-bus.glb"
const HATCHBACK := "res://assets/vehicles/hatchback.glb"
const BUS_STOP := "res://assets/props/bus-stop-shelter.glb"
const BENCH := "res://assets/props/concrete-block-bench.glb"
const PLANTER := "res://assets/props/concrete-street-planter.glb"
const SIDEWALK := "res://assets/roads/sidewalk-with-curb.glb"
const T_JUNCTION := "res://assets/roads/road-t-junction.glb"
const PLANE_TREE := "res://assets/nature/plane-tree-lod2.glb"
const LINDEN_TREE := "res://assets/nature/linden-street-tree.glb"
const MAPLE_TREE := "res://assets/nature/maple-street-tree.glb"
const GRASS_VARIATION := "res://assets/nature/grass-clump-variation-set.glb"
const ORNAMENTAL_GRASS := "res://assets/nature/ornamental-grass-clump.glb"

func _ready() -> void:
	_setup_environment()
	_build_ground()
	_build_roads()
	_place_city_assets()
	_setup_camera()
	print("URBANYX: first city district loaded.")

func _setup_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#31536d")
	sky_material.sky_horizon_color = Color("#b9c9c4")
	sky_material.ground_bottom_color = Color("#52665a")
	sky_material.ground_horizon_color = Color("#b9c9c4")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	$WorldEnvironment.environment = environment

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(150.0, 150.0)
	ground.mesh = mesh
	ground.position.y = -0.12
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#66815f")
	material.roughness = 1.0
	ground.material_override = material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

func _build_roads() -> void:
	var nodes := [-BLOCK_STEP, 0.0, BLOCK_STEP]
	for x in nodes:
		for z in nodes:
			_add_asset(CROSS, Vector3(x, 0.02, z))
	for z in nodes:
		for x in [-2.0 * GRID, -GRID, GRID, 2.0 * GRID]:
			if x == GRID and z == 0.0:
				_add_asset(T_JUNCTION, Vector3(x, 0.02, z))
			else:
				_add_asset(ROAD, Vector3(x, 0.02, z), 0.0)
			# Road tile already includes matching sidewalks and curbs.
	for x in nodes:
		for z in [-2.0 * GRID, -GRID, GRID, 2.0 * GRID]:
			_add_asset(ROAD, Vector3(x, 0.02, z), PI * 0.5)

func _place_city_assets() -> void:
	_add_asset(CITY_HALL, Vector3(-BLOCK_STEP * 0.5, 0.0, -BLOCK_STEP * 0.5))
	_add_asset(PARK, Vector3(BLOCK_STEP * 0.5, 0.0, -BLOCK_STEP * 0.5))
	_add_asset(PLAZA, Vector3(-BLOCK_STEP * 0.5, 0.0, BLOCK_STEP * 0.5))
	_add_asset(SHOP, Vector3(BLOCK_STEP * 0.5, 0.0, BLOCK_STEP * 0.5))

	for x in [-BLOCK_STEP, 0.0, BLOCK_STEP]:
		_add_asset(STREET_LIGHT, Vector3(x + 5.0, 0.0, 5.0))
		_add_asset(STREET_LIGHT, Vector3(x - 5.0, 0.0, -5.0))
	_add_asset(TRAFFIC_LIGHT, Vector3(5.5, 0.0, 5.5))
	_add_asset(TRAFFIC_LIGHT, Vector3(-5.5, 0.0, -5.5))

	_add_asset(BUS, Vector3(-GRID, 0.05, 0.0), PI * 0.5)
	_add_asset(HATCHBACK, Vector3(GRID, 0.05, 0.0), -PI * 0.5)
	# New PBR street furniture from CC0 downloads.
	_add_asset(BUS_STOP, Vector3(-GRID, 0.0, 7.0), PI * 0.5)
	_add_asset(BENCH, Vector3(BLOCK_STEP * 0.5 + 5.0, 0.0, -BLOCK_STEP * 0.5 + 6.0), -PI * 0.25)
	_add_asset(PLANTER, Vector3(-BLOCK_STEP * 0.5 + 6.0, 0.0, BLOCK_STEP * 0.5 + 6.0))
	# Broadleaf trees from CC0 models.
	_add_asset(LINDEN_TREE, Vector3(20.0, 0.0, -24.0))
	_add_asset(LINDEN_TREE, Vector3(27.0, 0.0, -20.0))
	_add_asset(MAPLE_TREE, Vector3(13.0, 0.0, -18.0))
	_add_asset(MAPLE_TREE, Vector3(-25.0, 0.0, 24.0))
	_add_asset(PLANE_TREE, Vector3(-18.0, 0.0, 25.0))
	_add_asset(PLANE_TREE, Vector3(-28.0, 0.0, 18.0))
	_add_asset(PLANE_TREE, Vector3(23.0, 0.0, 24.0))
	_add_asset(PLANE_TREE, Vector3(29.0, 0.0, 17.0))
	# Small landscaping clusters keep green spaces varied without tree-like props.
	_add_asset(GRASS_VARIATION, Vector3(18.0, 0.0, -29.0), 0.3)
	_add_asset(GRASS_VARIATION, Vector3(25.0, 0.0, -27.0), 1.1)
	_add_asset(GRASS_VARIATION, Vector3(13.0, 0.0, -22.0), 2.0)
	_add_asset(GRASS_VARIATION, Vector3(-28.0, 0.0, 27.0), 0.7)
	_add_asset(GRASS_VARIATION, Vector3(-18.0, 0.0, 28.0), 1.8)
	_add_asset(ORNAMENTAL_GRASS, Vector3(29.0, 0.0, -27.0), 0.4)
	_add_asset(ORNAMENTAL_GRASS, Vector3(10.0, 0.0, -27.0), 1.4)
	_add_asset(ORNAMENTAL_GRASS, Vector3(-30.0, 0.0, 22.0), 0.9)
	_add_asset(ORNAMENTAL_GRASS, Vector3(-15.0, 0.0, 29.0), 2.2)
	_build_asphalt_parking_pad()

func _build_asphalt_parking_pad() -> void:
	var pad := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(15.0, 9.0)
	pad.mesh = mesh
	pad.position = Vector3(24.0, -0.035, 29.0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/materials/asphalt001/Asphalt001_1K-JPG_Color.jpg")
	material.roughness_texture = load("res://assets/materials/asphalt001/Asphalt001_1K-JPG_Roughness.jpg")
	material.normal_enabled = true
	material.normal_texture = load("res://assets/materials/asphalt001/Asphalt001_1K-JPG_NormalGL.jpg")
	material.uv1_scale = Vector3(4.0, 3.0, 1.0)
	material.roughness = 1.0
	pad.material_override = material
	add_child(pad)

func _add_asset(asset_path: String, world_position: Vector3, yaw: float = 0.0) -> void:
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var error := gltf.append_from_file(asset_path, state)
	if error != OK:
		push_error("URBANYX: failed to load GLB: %s (error %s)" % [asset_path, error])
		return
	var instance := gltf.generate_scene(state)
	if instance == null:
		push_error("URBANYX: failed to generate scene from GLB: %s" % asset_path)
		return
	instance.position = world_position
	instance.rotation.y = yaw
	add_child(instance)

func _setup_camera() -> void:
	$CameraRig.position = Vector3(0.0, 62.0, 76.0)
	$CameraRig.rotation_degrees = Vector3(-39.0, 0.0, 0.0)
	$CameraRig/Camera3D.fov = 48.0
