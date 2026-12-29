extends Node3D

# ===== Fairy RPG — прототип HD-2D =====
# Мир: лужайка, дом, декорации, герой, NPC Мира с диалогом.

const WORLD_RADIUS := 38.0
const HERO_SPEED := 4.5
const CAM_OFFSET := Vector3(8.3, 10.9, 8.3)

var hero: CharacterBody3D
var hero_sprite: Sprite3D
var camera: Camera3D
var npc_root: Node3D
var npc_mark: Sprite3D

var met_npc := false
var walk_phase := 0.0
var idle_phase := 0.0
var time_sec := 0.0

var dialog_open := false
var dialog_typing := false
var dialog_index := 0
var visible_chars := 0.0
var interact_ready := false

var dialog_layer: CanvasLayer
var dialog_panel: PanelContainer
var name_label: Label
var text_label: Label
var hint_label: Label

var mira_lines: PackedStringArray = [
	"Ой, привет! Ты новенькая в Овражине, да? Я вас раньше здесь не видела.",
	"Я Мира. Помогаю хранительнице Эльве — она живёт на другом краю деревни и знает про фей всё.",
	"Ходят слухи, что на поляне за ручьём снова видели диких фей... Но туда ночью без сопровождения страшно!",
	"Расскажешь потом, если кого встретишь? Удачи тебе, новенькая!"
]

var firefly_bases: Array[Vector3] = []
var firefly_nodes: Array[MeshInstance3D] = []


func _ready() -> void:
	_setup_input()
	_setup_environment()
	_make_ground()
	_make_house()
	_make_decorations()
	_make_hero()
	_make_npc()
	_make_fireflies()
	_make_dialog_ui()


func _setup_input() -> void:
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("move_up", [KEY_W, KEY_UP])
	_add_key("move_down", [KEY_S, KEY_DOWN])
	_add_key("interact", [KEY_E])


func _add_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _setup_environment() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, -30, 0)
	light.light_energy = 1.3
	light.light_color = Color(1.0, 0.95, 0.85)
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 70.0
	add_child(light)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.85, 1.0)
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.8, 0.9, 1.0)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _make_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(90, 90)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/grass.png")
	mat.uv1_scale = Vector3(10, 10, 1)
	mat.roughness = 1.0
	mesh.material = mat
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(90, 1, 90)
	col.shape = shape
	col.position.y = -0.5
	body.add_child(col)
	add_child(body)


func _make_billboard(tex_path: String, pos: Vector3, world_h: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	var tex: Texture2D = load(tex_path)
	sprite.texture = tex
	sprite.pixel_size = world_h / float(tex.get_height())
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.position = pos + Vector3(0, world_h * 0.5, 0)
	add_child(sprite)
	return sprite


func _make_tree(pos: Vector3, height: float) -> void:
	_make_billboard("res://assets/tree.png", pos, height)
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 2.0
	col.shape = shape
	col.position.y = 1.0
	body.add_child(col)
	add_child(body)


func _make_stone(pos: Vector3, height: float) -> void:
	_make_billboard("res://assets/stone.png", pos, height)
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = height * 0.32
	col.shape = shape
	col.position.y = height * 0.3
	body.add_child(col)
	add_child(body)


func _make_bush(pos: Vector3, height: float) -> void:
	_make_billboard("res://assets/bush.png", pos, height)


func _make_decorations() -> void:
	_make_tree(Vector3(-8, 0, -6), 4.2)
	_make_tree(Vector3(-14, 0, 2), 3.6)
	_make_tree(Vector3(14, 0, -12), 4.5)
	_make_tree(Vector3(2, 0, 13), 3.8)
	_make_tree(Vector3(-5, 0, 17), 3.4)
	_make_stone(Vector3(-7, 0, 3), 1.6)
	_make_stone(Vector3(10, 0, 6), 1.2)
	_make_bush(Vector3(9, 0, -1), 1.1)
	_make_bush(Vector3(-2, 0, -10), 0.9)
	_make_bush(Vector3(4, 0, 4), 0.8)
	_make_bush(Vector3(-11, 0, -2), 1.0)
	_make_bush(Vector3(13, 0, 10), 0.9)


func _make_house() -> void:
	var house := Node3D.new()
	house.position = Vector3(6, 0, -4)
	add_child(house)

	var w := 5.0
	var d := 4.0
	var h := 2.6
	var rise := 1.6

	# корпус
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_texture = load("res://assets/wall.png")
	wall_mat.roughness = 1.0
	var walls := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w, h, d)
	box.material = wall_mat
	walls.mesh = box
	walls.position.y = h * 0.5
	house.add_child(walls)

	# скаты крыши
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_texture = load("res://assets/roof.png")
	roof_mat.roughness = 1.0
	roof_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var half_span := w * 0.5 + 0.4
	var slope_len := sqrt(half_span * half_span + rise * rise)
	var angle := atan(rise / half_span)
	var slab := BoxMesh.new()
	slab.size = Vector3(slope_len, 0.12, d + 0.6)
	slab.material = roof_mat
	for side in [-1.0, 1.0]:
		var s := MeshInstance3D.new()
		s.mesh = slab
		s.rotation_degrees.z = angle * 57.2958 * side * -1.0
		s.position = Vector3(side * half_span * 0.5, h + rise * 0.5, 0)
		house.add_child(s)

	# фронтоны
	for side in [1.0, -1.0]:
		var g := _triangle_mesh(w, rise, Color(0.9, 0.85, 0.74))
		g.position = Vector3(0, h, side * d * 0.5)
		house.add_child(g)

	# конёк
	var ridge := MeshInstance3D.new()
	var ridge_box := BoxMesh.new()
	ridge_box.size = Vector3(0.22, 0.14, d + 0.7)
	ridge_box.material = wall_mat
	ridge.mesh = ridge_box
	ridge.position.y = h + rise + 0.05
	house.add_child(ridge)

	# труба
	var chimney := MeshInstance3D.new()
	var chim_box := BoxMesh.new()
	chim_box.size = Vector3(0.5, 1.2, 0.5)
	var chim_mat := StandardMaterial3D.new()
	chim_mat.albedo_color = Color(0.66, 0.32, 0.24)
	chim_box.material = chim_mat
	chimney.mesh = chim_box
	chimney.position = Vector3(-1.3, h + 1.1, -0.8)
	house.add_child(chimney)

	# дверь и окна — накладки на стенах
	_make_decal("res://assets/door.png", Vector2(0.9, 1.3), Vector3(0, 0.66, d * 0.5 + 0.02), 0.0)
	_make_decal("res://assets/window.png", Vector2(0.7, 0.7), Vector3(1.6, 1.75, d * 0.5 + 0.02), 0.0)
	_make_decal("res://assets/window.png", Vector2(0.7, 0.7), Vector3(-1.6, 1.75, d * 0.5 + 0.02), 0.0)
	_make_decal("res://assets/window.png", Vector2(0.7, 0.7), Vector3(w * 0.5 + 0.02, 1.75, -0.5), 90.0)
	_make_decal("res://assets/window.png", Vector2(0.7, 0.7), Vector3(-w * 0.5 - 0.02, 1.75, 0.5), -90.0)

	# коллизия дома
	var col_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, d)
	col.shape = shape
	col.position.y = h * 0.5
	col_body.add_child(col)
	col_body.position = house.position
	add_child(col_body)


func _triangle_mesh(width: float, height: float, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var verts := [Vector3(-hw, 0, 0), Vector3(hw, 0, 0), Vector3(0, height, 0)]
	for v in verts:
		st.set_color(color)
		st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


func _make_decal(tex_path: String, size: Vector2, pos: Vector3, rot_y: float) -> void:
	var mesh := QuadMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = Vector3(0, rot_y, 0)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = load(tex_path)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = mat
	add_child(mi)
	mi.position = mi.position + Vector3(6, 0, -4)  # дом стоит в (6, 0, -4)


func _make_hero() -> void:
	hero = CharacterBody3D.new()
	hero.position = Vector3(0, 0, 4)
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.1
	col.shape = shape
	col.position.y = 0.55
	hero.add_child(col)

	hero_sprite = Sprite3D.new()
	var tex: Texture2D = load("res://assets/hero.png")
	hero_sprite.texture = tex
	hero_sprite.pixel_size = 1.5 / float(tex.get_height())
	hero_sprite.shaded = true
	hero_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	hero_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hero_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	hero_sprite.position.y = 0.75
	hero.add_child(hero_sprite)
	add_child(hero)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9.5
	camera.rotation_degrees = Vector3(-43, 45, 0)
	camera.position = hero.position + CAM_OFFSET
	camera.near = 0.5
	camera.far = 150.0
	add_child(camera)
	camera.current = true


func _make_npc() -> void:
	npc_root = Node3D.new()
	npc_root.position = Vector3(-1, 0, 0.5)
	add_child(npc_root)

	var tex: Texture2D = load("res://assets/mira.png")
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.pixel_size = 1.5 / float(tex.get_height())
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.position.y = 0.75
	npc_root.add_child(sprite)

	npc_mark = Sprite3D.new()
	var mtex: Texture2D = load("res://assets/mark.png")
	npc_mark.texture = mtex
	npc_mark.pixel_size = 0.9 / 64.0
	npc_mark.shaded = false
	npc_mark.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	npc_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	npc_mark.position.y = 1.9
	npc_root.add_child(npc_mark)


func _make_fireflies() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.95, 0.5)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.9, 0.4)
	mat.emission_energy_multiplier = 2.0
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	mesh.material = mat
	for i in 14:
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		firefly_nodes.append(m)
		firefly_bases.append(Vector3(randf_range(-20, 20), randf_range(0.6, 2.5), randf_range(-20, 20)))


func _make_dialog_ui() -> void:
	dialog_layer = CanvasLayer.new()
	dialog_layer.layer = 10
	dialog_layer.visible = false
	add_child(dialog_layer)

	dialog_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.07, 0.2, 0.92)
	sb.border_color = Color(0.85, 0.68, 0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(18)
	dialog_panel.add_theme_stylebox_override("panel", sb)
	dialog_panel.position = Vector2(26, 440)
	dialog_panel.custom_minimum_size = Vector2(1100, 180)
	dialog_layer.add_child(dialog_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	dialog_panel.add_child(vbox)

	name_label = Label.new()
	name_label.text = "Мира"
	name_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	name_label.add_theme_font_size_override("font_size", 26)
	vbox.add_child(name_label)

	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 24)
	vbox.add_child(text_label)

	hint_label = Label.new()
	hint_label.text = "E — поговорить"
	hint_label.add_theme_font_size_override("font_size", 22)
	hint_label.add_theme_color_override("font_color", Color(1, 1, 1))
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	hint_label.add_theme_constant_override("outline_size", 6)
	hint_label.position = Vector2(500, 400)
	hint_label.visible = false
	dialog_layer.add_child(hint_label)


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if not dialog_open:
		var iv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if iv.length() > 0.01 and camera != null:
			var fwd := -camera.global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized()
			var right := camera.global_transform.basis.x
			right.y = 0.0
			right = right.normalized()
			dir = right * iv.x + fwd * -iv.y
	hero.velocity = dir * HERO_SPEED
	hero.move_and_slide()
	var p := hero.position
	p.x = clampf(p.x, -WORLD_RADIUS, WORLD_RADIUS)
	p.z = clampf(p.z, -WORLD_RADIUS, WORLD_RADIUS)
	hero.position = p

	if npc_root != null:
		interact_ready = hero.position.distance_to(npc_root.position) < 2.3
	else:
		interact_ready = false
	hint_label.visible = interact_ready and not dialog_open


func _process(delta: float) -> void:
	time_sec += delta

	if camera != null and hero != null:
		var target := hero.position + CAM_OFFSET
		camera.position = camera.position.lerp(target, 1.0 - exp(-6.0 * delta))

	# анимация героя
	if not dialog_open:
		var moving := hero.velocity.length() > 0.1
		if moving:
			walk_phase += delta * 10.0
			hero_sprite.position.y = 0.75 + absf(sin(walk_phase)) * 0.06
		else:
			idle_phase += delta
			hero_sprite.position.y = 0.75 + sin(idle_phase * 2.0) * 0.015

	# светлячки
	for i in firefly_nodes.size():
		var t := time_sec + float(i) * 1.7
		var base := firefly_bases[i]
		firefly_nodes[i].position = base + Vector3(
			sin(t * 0.9) * 0.8, sin(t * 1.3) * 0.35, cos(t * 0.7) * 0.8)
		firefly_nodes[i].visible = fmod(t, 3.0) < 2.2

	# печать текста диалога
	if dialog_open and dialog_typing:
		var line := mira_lines[dialog_index]
		visible_chars += delta * 40.0
		if int(visible_chars) >= line.length():
			text_label.text = line
			dialog_typing = false
		else:
			text_label.text = line.substr(0, int(visible_chars))

	# взаимодействие
	if Input.is_action_just_pressed("interact"):
		if dialog_open:
			_advance_dialog()
		elif interact_ready:
			_open_dialog()


func _open_dialog() -> void:
	dialog_open = true
	dialog_layer.visible = true
	dialog_index = 0
	visible_chars = 0.0
	dialog_typing = true
	text_label.text = ""
	name_label.text = "Мира"


func _advance_dialog() -> void:
	if dialog_typing:
		dialog_typing = false
		text_label.text = mira_lines[dialog_index]
		return
	dialog_index += 1
	if dialog_index >= mira_lines.size():
		dialog_open = false
		dialog_layer.visible = false
		met_npc = true
		npc_mark.visible = false
		return
	visible_chars = 0.0
	dialog_typing = true
	text_label.text = ""
