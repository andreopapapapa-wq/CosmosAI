extends Node3D
# Rocket Sim v4
const MU := 3.5316e12
const R := 600000.0
const G0 := 9.81
const ATM := 70000.0
# id: [имя, длина, сухая масса, топливо, тяга, Isp вак, Isp атм, радиальная, твердотопливная]
const PARTS := {
	"pod": ["Капсула", 2.6, 1500.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"cab": ["Жилой отсек", 3.0, 1200.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"tS": ["Бак S", 3.0, 400.0, 3600.0, 0.0, 0.0, 0.0, 0, 0],
	"tM": ["Бак M", 5.0, 900.0, 8000.0, 0.0, 0.0, 0.0, 0, 0],
	"tL": ["Бак L", 8.0, 1800.0, 16000.0, 0.0, 0.0, 0.0, 0, 0],
	"dec": ["Разделитель", 0.6, 150.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"eS": ["Двигатель S", 1.5, 900.0, 0.0, 160000.0, 350.0, 300.0, 0, 0],
	"eL": ["Двигатель L", 2.5, 3000.0, 0.0, 600000.0, 320.0, 280.0, 0, 0],
	"eC": ["Двигатель x3", 1.8, 2700.0, 0.0, 480000.0, 350.0, 300.0, 0, 0],
	"bst": ["Ускоритель", 8.0, 800.0, 5500.0, 350000.0, 250.0, 230.0, 1, 1],
	"fin": ["Стабилизатор", 3.0, 80.0, 0.0, 0.0, 0.0, 0.0, 1, 0],
	"chute": ["Парашют", 1.0, 120.0, 0.0, 0.0, 0.0, 0.0, 1, 0],
	"legs": ["Посадочная опора", 2.5, 150.0, 0.0, 0.0, 0.0, 0.0, 1, 0],
	"gyro": ["Реактивное колесо", 1.2, 250.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"rcs": ["Блок РСУ", 0.8, 80.0, 0.0, 0.0, 0.0, 0.0, 1, 0],
	"sol": ["Солнечная панель", 3.0, 60.0, 0.0, 0.0, 0.0, 0.0, 1, 0],
	"ant": ["Антенна", 2.5, 40.0, 0.0, 0.0, 0.0, 0.0, 1, 0],
	"hsh": ["Теплозащитный экран", 0.4, 350.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"dock": ["Стыковочный узел", 0.6, 100.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"eI": ["Ионный двигатель", 1.0, 250.0, 0.0, 8000.0, 4200.0, 100.0, 0, 0],
	"eV": ["Вакуумный двигатель", 2.2, 2000.0, 0.0, 250000.0, 380.0, 150.0, 0, 0],
	"cube": ["Блок", 2.0, 300.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"cone": ["Адаптер-конус", 2.0, 200.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"nose": ["Носовой обтекатель", 3.0, 150.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"tbox": ["Бак-блок", 4.0, 600.0, 5000.0, 0.0, 0.0, 0.0, 0, 0],
	"truss": ["Ферма", 6.0, 120.0, 0.0, 0.0, 0.0, 0.0, 1, 0]}
const CATS := [["Корпус", ["pod", "cab", "tS", "tM", "tL", "dec"]], ["Двигатели", ["eS", "eL", "eC", "eV", "eI", "bst"]],
	["Механизмы", ["chute", "legs", "gyro", "rcs", "sol", "ant", "hsh", "dock"]], ["Блоки", ["cube", "cone", "nose", "tbox", "truss", "fin"]]]
const LIM := {"pod": 2600.0, "cab": 1200.0, "tS": 1000.0, "tM": 1000.0, "tL": 1000.0, "dec": 1100.0,
	"eS": 1900.0, "eL": 1900.0, "eC": 1900.0, "bst": 1100.0, "fin": 900.0, "chute": 800.0, "legs": 1300.0,
	"gyro": 1200.0, "rcs": 1200.0, "sol": 700.0, "ant": 700.0, "hsh": 3500.0, "dock": 1200.0, "eI": 1500.0,
	"eV": 1900.0, "cube": 1100.0, "cone": 1100.0, "nose": 1300.0, "tbox": 1000.0, "truss": 1100.0}
const SAS_N := ["СТАБ", "ПРОГР", "РЕТРО", "ВЫКЛ"]
static var saved_parts: Array = []

var parts: Array = []
var fp: Array = []
var gs := {}
var debris: Array = []
var mode := "build"
var pal := 0
var sel := 0
var act := 0
var wreck := false
var px := 0.0
var py := R
var pz := 0.0
var vel := Vector3.ZERO
var bs := Basis.IDENTITY
var w := Vector3.ZERO
var thr := 0.0
var warp := 1
var sas_mode := 0
var cat := 0
var auto := false
var auto_ph := 0
var auto_dir := Vector3.UP
var chute_open := false
var fn := {}
var ctrl := 0.8
var legs_tol := 10.0
var seam_n: ImageTexture
var ground_n: ImageTexture
var state := ""
var t := 0.0
var T_now := 0.0
var gl := 0.0
var heat_ratio := 0.0
var com := Vector3.ZERO
var tmass := 1000.0
var I_perp := 1000.0
var low_dy := 0.0
var cp_y := 0.0
var side_area := 30.0
var front_area := 7.0
var ship_h := 10.0
var lowy := 0.0
var topy := 0.0
var pv := 0.0
var gy := 0.0
var drag_i := -1
var drag_x0 := 0.0
var drag_y0 := 0.0
var drag_acc := Vector2.ZERO
var cam_yaw := .36
var cam_pitch := 0.25
var cam_dist := 24.0
var ship: Node3D
var body: Node3D
var planet: MeshInstance3D
var sky_mat := ShaderMaterial.new()
var sunlight := Vector3.UP
var cylinders := {}
const Hull = preload("res://hull.gd")
var hulls := {}

func skin(key: String, profile: Array, paint: String) -> MeshInstance3D:
	if not hulls.has(key):
		hulls[key] = Hull.fin() if key == "fin" else Hull.lathe(profile, 24)
	var panel := MeshInstance3D.new()
	panel.mesh = hulls[key]
	panel.material_override = mat(paint, 1.0)
	return panel

func engine(parent: Node3D, radius: float, length_m: float, offset: Vector3):
	var bell := skin("bell", [
		Vector2(.001,.65), Vector2(.28,.65),
		Vector2(.45,.36), Vector2(.79,.09), Vector2(.96,0),
		Vector2(1,0), Vector2(1,.045), Vector2(.82,.13),
		Vector2(.51,.39), Vector2(.35,.64), Vector2(.49,.74),
		Vector2(.49,.91), Vector2(.72,.93), Vector2(.72,1)], "k")
	bell.scale = Vector3(radius,length_m,radius)
	bell.position = offset
	parent.add_child(bell)
	parent.add_child(cyl(radius*.53,radius*.53,length_m*.09,"g",offset+Vector3.UP*length_m*.83))

func starter() -> Array:
	return [
		{"id":"pod","x":0.0,"y":16.1,"sym":1,"grp":3},
		{"id":"tM","x":0.0,"y":11.1,"sym":1,"grp":2},
		{"id":"eS","x":0.0,"y":9.6,"sym":1,"grp":2},
		{"id":"dec","x":0.0,"y":9.0,"sym":1,"grp":1},
		{"id":"tL","x":0.0,"y":1.0,"sym":1,"grp":1},
		{"id":"eL","x":0.0,"y":-1.5,"sym":1,"grp":1},
		{"id":"bst","x":2.18,"y":-1.4,"sym":2,"grp":1},
		{"id":"fin","x":1.5,"y":1.0,"sym":4,"grp":1,"angle":PI/4.0},
		{"id":"chute","x":1.36,"y":16.28,"sym":2,"grp":3}
	]

var cam: Camera3D
var env: Environment
var om := ImmediateMesh.new()
var hud: Label
var info: Label
var msg: Label
var cb: Control
var cf: Control
var touches := {}
var btns := {}
var seam: ImageTexture
var flame_mesh: CylinderMesh
var flame_mat: ShaderMaterial

# ---------- текстуры ----------
func make_tex() -> ImageTexture:
	var img := Image.create(128, 128, true, Image.FORMAT_RGB8)
	var nimg := Image.create(128, 128, true, Image.FORMAT_RGB8)
	var hh := []
	hh.resize(128 * 128)
	for y in 128:
		for x in 128:
			var ym := y % 64
			var hv := 1.0
			var c := 0.9 + 0.1 * float(absi(hash(Vector2i(x / 16, y / 64))) % 100) / 100.0 - 0.05 * randf()
			if ym < 2 or x % 16 < 1:
				c = 0.58
				hv = 0.45
			elif (ym == 5 or ym == 58) and x % 8 == 4:
				c = 0.55
				hv = 1.6
			hh[y * 128 + x] = hv
			img.set_pixel(x, y, Color(c, c, c))
	for y in 128:
		for x in 128:
			var dx: float = hh[y * 128 + (x + 1) % 128] - hh[y * 128 + (x + 127) % 128]
			var dy: float = hh[((y + 1) % 128) * 128 + x] - hh[((y + 127) % 128) * 128 + x]
			var nv := Vector3(-dx, dy, 1.5).normalized()
			nimg.set_pixel(x, y, Color(nv.x * .5 + .5, nv.y * .5 + .5, nv.z * .5 + .5))
	img.generate_mipmaps()
	nimg.generate_mipmaps()
	seam_n = ImageTexture.create_from_image(nimg)
	return ImageTexture.create_from_image(img)

func ground_tex() -> ImageTexture:
	var ns := []
	for c2 in [[0.01, 1], [0.05, 2], [0.2, 3], [0.5, 4], [0.025, 5]]:
		var n := FastNoiseLite.new()
		n.frequency = c2[0]
		n.seed = c2[1]
		ns.append(n.get_seamless_image(256, 256))
	var img := Image.create(256, 256, true, Image.FORMAT_RGB8)
	var nimg := Image.create(256, 256, true, Image.FORMAT_RGB8)
	var hm := PackedFloat32Array()
	hm.resize(256 * 256)
	for y in 256:
		for x in 256:
			var a: float = ns[0].get_pixel(x, y).r
			var b: float = ns[1].get_pixel(x, y).r
			var g: float = ns[2].get_pixel(x, y).r
			var f: float = ns[3].get_pixel(x, y).r
			var p: float = ns[4].get_pixel(x, y).r
			var c := Color(.12, .3, .07).lerp(Color(.4, .58, .18), clampf(a * .6 + b * .7, 0.0, 1.0))
			if f > .72:
				c = c.lerp(Color(.62, .68, .25), .5)
			elif f < .28:
				c = c * .6
			if p > .62:
				c = c.lerp(Color(.45, .36, .2), clampf((p - .62) * 5.0, 0.0, 1.0))
			c = c * (0.75 + 0.5 * g)
			hm[y * 256 + x] = g * 1.2 + f * 0.8 + b * 0.5
			img.set_pixel(x, y, Color(c.r, c.g, c.b))
	for y in 256:
		for x in 256:
			var dx := hm[y * 256 + (x + 1) % 256] - hm[y * 256 + (x + 255) % 256]
			var dy := hm[((y + 1) % 256) * 256 + x] - hm[((y + 255) % 256) * 256 + x]
			var nv := Vector3(-dx, dy, 0.6).normalized()
			nimg.set_pixel(x, y, Color(nv.x * .5 + .5, nv.y * .5 + .5, nv.z * .5 + .5))
	img.generate_mipmaps()
	nimg.generate_mipmaps()
	ground_n = ImageTexture.create_from_image(nimg)
	return ImageTexture.create_from_image(img)

func bld_tex() -> ImageTexture:
	var img := Image.create(64, 64, true, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var c := Color(.62, .62, .6) * (0.92 + 0.08 * randf())
			if x % 16 > 3 and x % 16 < 12 and y % 16 > 4 and y % 16 < 12:
				c = Color(.16, .24, .36) * (0.8 + 0.4 * randf())
			img.set_pixel(x, y, Color(c.r, c.g, c.b))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func mat(key: String, h: float) -> StandardMaterial3D:
	var cols := {"w": Color(.92, .92, .94), "o": Color(.95, .5, .15), "k": Color(.2, .2, .22), "r": Color(.8, .13, .1), "g": Color(.6, .66, .72)}
	var m := StandardMaterial3D.new()
	m.albedo_texture = seam
	m.albedo_color = cols[key]
	m.metallic = .78 if key in ["g","k"] else .17
	m.roughness = .32 if key == "g" else .56
	m.normal_scale = .48
	if h < .3:
		m.albedo_texture = null
	m.normal_enabled = true
	m.normal_texture = seam_n
	m.uv1_scale = Vector3(1, maxf(1.0, h / 3.0), 1)
	return m

func mi(mesh: Mesh, col: Color, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	m.material_override = mt
	m.position = pos
	return m

func cyl(rt: float, rb: float, h: float, key: String, pos: Vector3) -> MeshInstance3D:
	var shape := Vector3(rt, rb, h)
	if not cylinders.has(shape):
		var c := CylinderMesh.new()
		c.top_radius = rt
		c.bottom_radius = rb
		c.height = h
		c.radial_segments = 32
		cylinders[shape] = c
	var m := MeshInstance3D.new()
	m.mesh = cylinders[shape]
	m.material_override = mat(key, h)
	m.position = pos
	return m

func box(sx: float, sy: float, sz: float, key: String, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.scale = Vector3(sx, sy, sz)
	m.position = pos
	m.material_override = mat(key, sy)
	return m

func mesh_part(id: String, hl: bool) -> Node3D:
	var n := Node3D.new()
	var L: float = PARTS[id][1]
	match id:
		"pod":
			n.add_child(skin("pod", [Vector2(1.48,.14),Vector2(1.5,.32),
				Vector2(1.4,.62),Vector2(.78,1.96),Vector2(.51,2.32),
				Vector2(.3,2.5),Vector2(.12,2.58),Vector2(.001,2.6)],"w"))
			n.add_child(cyl(.64,.74,.13,"k",Vector3.UP*2.08))
			n.add_child(cyl(1.5, 1.5, .2, "k", Vector3(0, .1, 0)))
		"cab":
			n.add_child(cyl(1.5, 1.5, L, "w", Vector3(0, L / 2, 0)))
			var win := MeshInstance3D.new()
			win.mesh = BoxMesh.new()
			win.scale = Vector3(1.2, .8, .2)
			win.position = Vector3(0, L / 2, 1.5)
			win.material_override = mat("k", 1.0)
			n.add_child(win)
		"tS", "tM", "tL": n.add_child(cyl(1.5, 1.5, L, "o" if id == "tM" else "w", Vector3(0, L / 2, 0)))
		"dec": n.add_child(cyl(1.55, 1.55, L, "k", Vector3(0, L / 2, 0)))
		"eS","eL","eV","eI","eC":
			var radius: float = {"eL":1.4,"eV":1.7,"eS":.9,"eC":.65,"eI":.5}[id]
			n.add_child(cyl(1.48,1.32,L*.18,"g",Vector3.UP*L*.91))
			for i in (3 if id == "eC" else 1):
				var angle := TAU*i/3.0
				var offset := Vector3(cos(angle),0,sin(angle))*.85 if id == "eC" else Vector3.ZERO
				engine(n,radius,L*.85,offset)
		"bst":
			n.add_child(skin("booster", [Vector2(.5,.49),Vector2(.69,.86),
				Vector2(.7,1),Vector2(.7,6.35),Vector2(.59,6.94),
				Vector2(.35,7.53),Vector2(.001,8)],"w"))
			for y in [1.1,6.2]:
				n.add_child(cyl(.72,.72,.24,"r",Vector3.UP*y))
			engine(n,.55,.6,Vector3.ZERO)
		"fin":
			n.add_child(skin("fin", [], "r"))
		"chute":
			n.add_child(cyl(.35, .35, L, "r", Vector3(0, L / 2, 0)))
			var cp := MeshInstance3D.new()
			var cs := SphereMesh.new()
			cs.radius = .5
			cs.height = 1.0
			cp.mesh = cs
			cp.scale = Vector3(14, 7, 14)
			cp.position = Vector3(0, L + 8, 0)
			cp.name = "canopy"
			var cmt := StandardMaterial3D.new()
			cmt.albedo_color = Color(.95, .4, .1)
			cmt.cull_mode = BaseMaterial3D.CULL_DISABLED
			cp.material_override = cmt
			cp.visible = false
			n.add_child(cp)
		"legs":
			var lg := cyl(.1, .1, sqrt(L * L + .81), "g", Vector3(.45, L / 2, 0))
			lg.rotation.z = atan(.9 / L)
			n.add_child(lg)
			n.add_child(cyl(.45, .45, .1, "k", Vector3(.9, .05, 0)))
		"gyro": n.add_child(cyl(1.2, 1.2, L, "g", Vector3(0, L / 2, 0)))
		"rcs": n.add_child(box(.5, L, .5, "k", Vector3(0, L / 2, 0)))
		"sol":
			var pn := Node3D.new()
			pn.name = "panel"
			pn.position = Vector3(.3, L / 2, 0)
			var pb := MeshInstance3D.new()
			pb.mesh = BoxMesh.new()
			pb.scale = Vector3(3.0, .05, L * .6)
			pb.position = Vector3(1.5, 0, 0)
			var pm2 := StandardMaterial3D.new()
			pm2.albedo_color = Color(.1, .18, .45)
			pm2.metallic = .6
			pm2.roughness = .25
			pb.material_override = pm2
			pn.add_child(pb)
			n.add_child(pn)
		"ant":
			n.add_child(cyl(.05, .05, L, "g", Vector3(0, L / 2, 0)))
			n.add_child(cyl(.6, .05, .2, "g", Vector3(0, L, 0)))
		"hsh": n.add_child(cyl(1.55, 1.5, L, "k", Vector3(0, L / 2, 0)))
		"dock": n.add_child(cyl(1.0, 1.3, L, "g", Vector3(0, L / 2, 0)))
		"cube": n.add_child(box(3.0, L, 3.0, "w", Vector3(0, L / 2, 0)))
		"cone": n.add_child(cyl(.75, 1.5, L, "w", Vector3(0, L / 2, 0)))
		"nose": n.add_child(cyl(0, 1.5, L, "w", Vector3(0, L / 2, 0)))
		"tbox": n.add_child(box(3.0, L, 3.0, "o", Vector3(0, L / 2, 0)))
		"truss": n.add_child(box(.25, L, 1.2, "g", Vector3(0, L / 2, 0)))
	if id in ["tS","tM","tL"]:
		for y in [.12, L - .12]:
			n.add_child(cyl(1.53,1.53,.22,"k",Vector3.UP*y))
		n.add_child(box(.16,L-.4,.1,"g",Vector3(0,L*.5,1.51)))
	if id == "pod":
		for side in [-1.0,1.0]:
			var frame := box(.64,.55,.12,"g",Vector3(side*.48,1.52,.89))
			frame.rotation = Vector3(-.44,side*.5,0)
			n.add_child(frame)
			var glass := box(.54,.44,.08,"k",frame.position + frame.basis.z*.07)
			glass.rotation = frame.rotation
			glass.material_override.albedo_color = Color(.05,.24,.39)
			glass.material_override.roughness = .1
			n.add_child(glass)
	if hl:
		for c in n.get_children():
			if c is MeshInstance3D:
				c.material_override.emission_enabled = true
				c.material_override.emission = Color(.45, .4, 0)
	return n

func _ready():
	randomize()
	seam = make_tex()
	flame_mesh = CylinderMesh.new()
	flame_mesh.top_radius = .5
	flame_mesh.bottom_radius = 0
	flame_mesh.height = 1
	flame_mesh.cap_top = false
	flame_mesh.radial_segments = 16
	flame_mat = ShaderMaterial.new()
	flame_mat.shader = preload("res://exhaust.gdshader")
	parts = saved_parts.duplicate(true)
	if parts.is_empty():
		parts = starter()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.55, .58, .65)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	add_child(sun)
	sunlight = sun.basis.z
	cam = Camera3D.new()
	cam.far = 100000.0
	add_child(cam)
	cam.make_current()
	build_sky()
	ship = Node3D.new()
	add_child(ship)
	build_planet()
	var omi := MeshInstance3D.new()
	omi.mesh = om
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(1, .9, .2)
	omi.material_override = lm
	omi.extra_cull_margin = 16384.0
	add_child(omi)
	build_ui()
	build_ship()

func build_sky():
	var img := Image.create(2048, 1024, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 312
	for i in 6500:
		var b := rng.randf_range(.45, 1.0)
		var tint := Color(.62,.81,1.0).lerp(Color(1.0,.86,.68), rng.randf())
		var y := int(acos(rng.randf_range(-1.0,1.0)) * 1023.0 / PI)
		img.set_pixel(rng.randi_range(0,2047), y, tint * b)
	sky_mat.shader = preload("res://orbit.gdshader")
	sky_mat.set_shader_parameter("atlas", ImageTexture.create_from_image(img))
	sky_mat.set_shader_parameter("sunlight", sunlight)
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.sky_material = sky_mat
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.background_mode = Environment.BG_SKY

# ---------- сборка корабля ----------
func part_mass(e) -> float:
	var g = gs[e.grp]
	return e.dry + (g.fuel * e.fc / g.cap if g.cap > 0.0 and e.fc > 0.0 else 0.0)

func build_ship():
	for c in ship.get_children():
		c.queue_free()
	body = Node3D.new()
	ship.add_child(body)
	fp.clear()
	gs.clear()
	var yoff := 0.0
	if mode != "build":
		yoff = 1e9
		for p in parts:
			yoff = minf(yoff, p.y)
	for i in parts.size():
		var p = parts[i]
		var d = PARTS[p.id]
		var cnt: int = p.sym if absf(p.x) > 0.01 else 1
		for k in cnt:
			var ang := TAU * k / cnt + float(p.get("angle", 0.0))
			var node := mesh_part(p.id, i == sel and mode == "build")
			node.position = Vector3(cos(ang) * p.x, p.y - yoff, sin(ang) * p.x)
			node.rotation.y = -ang
			body.add_child(node)
			if mode == "fly" and p.id == "sol":
				node.get_node("panel").scale.x = 0.12
			var e := {"id": p.id, "pi": i, "pos": node.position + Vector3(0, d[1] / 2.0, 0), "grp": p.grp, "dry": d[2], "fc": d[3],
				"F": d[4], "iv": d[5], "ia": d[6], "sol": d[8] == 1, "rad": d[7] == 1, "len": d[1], "node": node, "alive": true,
				"T": 300.0, "A": 3.0 if d[7] == 1 else 7.0, "lim": LIM[p.id]}
			if d[4] > 0.0:
				var jets := Node3D.new()
				jets.visible = false
				node.add_child(jets)
				e["flame"] = jets
				var width: float = {"eL":2.7,"eV":3.3,"eS":1.7,"eC":1.22}.get(p.id,1.0)
				for j in (3 if p.id == "eC" else 1):
					var fl := MeshInstance3D.new()
					fl.mesh = flame_mesh
					fl.material_override = flame_mat
					fl.scale = Vector3(width,1,width)
					fl.position.y = -.5
					if p.id == "eC":
						var angle := TAU*j/3.0
						fl.position += Vector3(cos(angle),0,sin(angle))*.85
					jets.add_child(fl)
			if not gs.has(p.grp):
				gs[p.grp] = {"fuel": 0.0, "cap": 0.0}
			gs[p.grp].fuel += d[3]
			gs[p.grp].cap += d[3]
			fp.append(e)
	recalc()
	if mode == "build":
		if drag_i < 0:
			pv = (lowy + topy) / 2.0
			gy = lowy - pv
		px = 0.0
		py = R - gy
		pz = 0.0
		cam_dist = maxf(cam_dist, ship_h * 1.14)
		update_info()
	else:
		px = 0.0
		py = R - low_dy
		pz = 0.0

func recalc():
	var m := 0.0
	var c := Vector3.ZERO
	for e in fp:
		if e.alive:
			var mm := part_mass(e)
			m += mm
			c += e.pos * mm
	if m <= 0.0:
		return
	c /= m
	com = c
	tmass = m
	var I := 0.0
	var low := 1e9
	var top := -1e9
	var ca := 0.0
	var cy := 0.0
	var nb := 0
	fn.clear()
	for e in fp:
		if not e.alive:
			continue
		var mm := part_mass(e)
		fn[e.id] = fn.get(e.id, 0) + 1
		var r: Vector3 = e.pos - c
		I += mm * (r.y * r.y + 0.5 * (r.x * r.x + r.z * r.z) + 0.8)
		low = minf(low, e.pos.y - e.len / 2.0)
		top = maxf(top, e.pos.y + e.len / 2.0)
		var wd := 1.2 if e.id in ["chute", "legs", "rcs", "sol", "ant", "truss"] else 3.0
		if e.id == "fin":
			wd = 4.0
		elif e.id == "bst":
			wd = 1.4
			nb += 1
		var a: float = e.len * wd
		ca += a
		cy += a * e.pos.y
	I_perp = I
	low_dy = low - c.y
	lowy = low
	topy = top
	cp_y = cy / ca
	side_area = ca
	front_area = (7.1 + 1.5 * nb) * (0.7 if fn.get("nose", 0) > 0 else 1.0)
	ctrl = minf(3.0, 0.8 + 0.5 * fn.get("gyro", 0) + 0.3 * fn.get("rcs", 0))
	legs_tol = 10.0 + minf(8.0, 3.0 * fn.get("legs", 0))
	ship_h = top - low

func update_info():
	var d = PARTS[CATS[cat][1][pal]]
	var s := "Категория: %s\nДобавить: %s (%.1f т)\n" % [CATS[cat][0], d[0], (d[2] + d[3]) / 1000.0]
	var p = parts[sel]
	s += "Выбрано #%d %s  x=%.2f y=%.2f симм.=%d ступень=%d\n" % [sel + 1, PARTS[p.id][0], p.x, p.y, p.sym, p.grp]
	var ks := gs.keys()
	ks.sort()
	var tot := 0.0
	for e in fp:
		tot += part_mass(e)
	s += "Масса %.1f т  Деталей %d  ЦМ %.1f  ЦД %.1f\n" % [tot / 1000.0, fp.size(), com.y, cp_y]
	var rem := tot
	var dvt := 0.0
	for k in ks:
		var F := 0.0
		var ivw := 0.0
		var dry := 0.0
		for e in fp:
			if e.grp == k:
				F += e.F
				ivw += e.F * e.iv
				dry += e.dry
		var fuel: float = gs[k].cap
		var dv := 0.0
		if F > 0.0 and fuel > 0.0 and rem > fuel:
			dv = (ivw / F) * G0 * log(rem / (rem - fuel))
		s += "Ступень %d: dv %d  ТВР %.2f\n" % [k, int(dv), F / (rem * G0)]
		dvt += dv
		rem -= fuel + dry
	info.text = s + "ИТОГО dv %d м/с (для орбиты ~4500)\nТащите деталь пальцем. Пустое место: камера.\nЦМ должен быть ВЫШЕ ЦД (стабилизаторы внизу)" % int(dvt)

func add_part():
	if parts.size() >= 40:
		return
	var id: String = CATS[cat][1][pal]
	var d = PARTS[id]
	var p := {"id": id, "x": 0.0, "y": 0.0, "sym": 1, "grp": parts[sel].grp}
	if d[7] == 1:
		p.x = 2.2 if id == "bst" else (1.8 if id == "truss" else 1.7)
		p.y = parts[sel].y
		p.sym = 2
	else:
		var low := 1e9
		for q in parts:
			if absf(q.x) < 0.01:
				low = minf(low, q.y)
		if low > 1e8:
			low = 0.0
		p.y = low - d[1]
	parts.append(p)
	sel = parts.size() - 1
	build_ship()

# ---------- перетаскивание деталей ----------
func pick(pos: Vector2) -> int:
	var best := -1
	var bd := 140.0
	for e in fp:
		var wp: Vector3 = e.pos - Vector3(0, pv, 0)
		if cam.is_position_behind(wp):
			continue
		var dd := cam.unproject_position(wp).distance_to(pos)
		if dd < bd:
			bd = dd
			best = e.pi
	if best >= 0:
		sel = best
		drag_i = best
		drag_x0 = parts[best].x
		drag_y0 = parts[best].y
		drag_acc = Vector2.ZERO
		build_ship()
	return best

func drag_part(rel: Vector2):
	var mpp := 2.0 * tan(deg_to_rad(cam.fov) / 2.0) * cam_dist / get_viewport().get_visible_rect().size.y
	var dw: Vector3 = (cam.global_transform.basis.x * rel.x - cam.global_transform.basis.y * rel.y) * mpp
	drag_acc += Vector2(dw.x, dw.y)
	var P = parts[drag_i]
	var nx := snappedf(drag_x0 + drag_acc.x, 0.25)
	var ny := snappedf(drag_y0 + drag_acc.y, 0.25)
	if nx != P.x or ny != P.y:
		P.x = nx
		P.y = ny
		build_ship()

func drop_part():
	if drag_i < 0:
		return
	var P = parts[drag_i]
	var L: float = PARTS[P.id][1]
	if absf(P.x) < 0.6:
		P.x = 0.0
	var best := 0.7
	var by: float = P.y
	for i in parts.size():
		var q = parts[i]
		if i == drag_i or absf(q.x) > 0.01:
			continue
		var ql: float = PARTS[q.id][1]
		var cands := [q.y + ql, q.y - L]
		if P.x != 0.0:
			cands = [q.y, q.y + ql - L]
		for cv in cands:
			if absf(P.y - cv) < best:
				best = absf(P.y - cv)
				by = cv
	P.y = by
	drag_i = -1
	build_ship()

# ---------- запуск, ступени, взрывы ----------
func launch():
	var g1 := next_grp(0)
	var F := 0.0
	var has_pod := false
	for e in fp:
		if e.id == "pod":
			has_pod = true
		if e.grp == g1 and e.F > 0.0:
			F += e.F * e.ia / e.iv
	if not has_pod:
		msg.text = "Нужна капсула!"
		return
	if F / (tmass * G0) < 1.05:
		msg.text = "ТВР первой ступени меньше 1.05"
		return
	saved_parts = parts.duplicate(true)
	mode = "fly"
	cb.visible = false
	cf.visible = true
	build_ship()
	vel = Vector3.ZERO
	bs = Basis.IDENTITY
	w = Vector3.ZERO
	t = 0.0
	thr = 0.0
	act = 0
	state = ""
	wreck = false
	chute_open = false
	auto = false
	cam_dist = 45.0
	msg.text = "Нажмите СТУПЕНЬ для запуска двигателей"

func next_grp(after: int) -> int:
	var best := 99
	for e in fp:
		if e.alive and e.grp > after and e.grp < best:
			best = e.grp
	return best if best < 99 else after

func rnd3() -> Vector3:
	return Vector3(randf() - .5, randf() - .5, randf() - .5)

func stage():
	if wreck or mode != "fly":
		return
	msg.text = ""
	if act == 0:
		act = next_grp(0)
		return
	for e in fp:
		if e.alive and e.grp == act and e.id == "pod":
			return
	var ng := next_grp(act)
	if ng == act:
		return
	for e in fp:
		if e.alive and e.grp == act:
			e.alive = false
			var n: Node3D = e.node
			n.reparent(self)
			var rel: Vector3 = bs * (e.pos - com)
			debris.append({"n": n, "rel": n.position, "v": rel.normalized() * 2.5 - bs.y * 3.0 + rnd3() * 2.0, "av": rnd3() * 1.2})
			if e.has("flame"):
				e.flame.visible = false
	act = ng

func fire(pos: Vector3, amt: int, spd: float):
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amt
	p.lifetime = 2.2
	p.local_coords = true
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 8
	sm.rings = 4
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.vertex_color_use_as_albedo = true
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = mt
	p.mesh = sm
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = spd * 0.2
	p.initial_velocity_max = spd
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 1.0
	p.scale_amount_max = 4.5
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1, .95, .5), Color(1, .4, .05), Color(.2, .2, .2, 0)])
	gr.offsets = PackedFloat32Array([0, .35, 1])
	p.color_ramp = gr
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true

# Отрываем реальные детали модели, сохраняя их положение в мире.
func fracture(part: Node3D, impulse: Vector3):
	for piece in part.get_children():
		if debris.size() >= 48:
			part.queue_free()
			return
		if not piece.visible:
			piece.queue_free()
			continue
		if not (piece is MeshInstance3D):
			continue
		piece.reparent(self)
		var kick := impulse + rnd3()*12.0
		debris.append({"n":piece,"rel":piece.position,"v":kick,
			"av":rnd3()*10.0,"life":randf_range(5.0,10.0)})
	if part.get_children().all(func(child): return child.is_queued_for_deletion()):
		part.queue_free()
	else:
		debris.append({"n":part,"rel":part.position,"v":impulse,"av":rnd3()*4.0,"life":9.0})

func explode(reason: String):
	if wreck:
		return
	wreck = true
	thr = 0.0
	msg.text = reason
	for e in fp:
		if not e.alive:
			continue
		e.alive = false
		if e.has("flame"):
			e.flame.visible = false
		var n: Node3D = e.node
		n.reparent(self)
		var dirv: Vector3 = (bs * (e.pos - com)).normalized() + Vector3(randf() - .5, randf() - .2, randf() - .5)
		fracture(n, dirv.normalized() * clampf(vel.length()*.18, 8.0, 38.0))
	fire(Vector3.ZERO, 85, 36.0)
	fire(Vector3.ZERO, 36, 12.0)

func burn_part(e):
	e.alive = false
	var n: Node3D = e.node
	n.reparent(self)
	var rel: Vector3 = bs * (e.pos - com)
	debris.append({"n": n, "rel": n.position, "v": rel.normalized() * 3.0 + rnd3() * 3.0, "av": rnd3() * 2.0, "life": 7.0})
	fire(n.position, 60, 14.0)
	if e.has("flame"):
		e.flame.visible = false
	if e.id == "pod":
		explode("КАПСУЛА СГОРЕЛА")

func thermal(dt: float, rho: float, sp: float, sgn: float):
	var hot := sp > 400.0 and rho > 1e-7
	var lead := -1e9
	if hot:
		for e in fp:
			if e.alive:
				lead = maxf(lead, e.pos.y * sgn)
	var qs := 2.0e-3 * sqrt(rho / 0.5) * sp * sp * sp if hot else 0.0
	var worst := 0.0
	var dead := []
		var air := exp(-maxf(h,0.0)/5600.0) if h < ATM else 0.0
	for e in fp:
		if not e.alive:
			continue
		var ex := 0.0
		if hot:
			ex = 1.0 if e.pos.y * sgn > lead - e.len * 0.6 else 0.12
			if e.id == "pod" and sgn < 0.0:
				ex *= 0.25
			if e.id == "hsh":
				ex *= 0.2
		var A: float = e.A
		var T: float = e.T
		var net := qs * ex * A * 0.5 - 4.5e-8 * A * 2.5 * (pow(T, 4.0) - 3.9e9)
		T = maxf(250.0, T + net / (part_mass(e) * 900.0) * dt)
		e.T = T
		var lim: float = e.lim
		if e.id == "pod" and sgn > 0.0:
			lim = 1500.0
		worst = maxf(worst, T / lim)
		if T > lim:
			dead.append(e)
	heat_ratio = worst
	for e in dead:
		burn_part(e)

func glow(e):
	var tt := clampf((e.T - 500.0) / 1500.0, 0.0, 1.0)
	if tt <= 0.0 and not e.get("hot", false):
		return
	e["hot"] = tt > 0.0
	for c in e.node.get_children():
		if c is MeshInstance3D and c.mesh != flame_mesh:
			var m: StandardMaterial3D = c.material_override
			m.emission_enabled = tt > 0.0
			m.emission = Color(1.0, 0.3 + 0.5 * tt, 0.1 + 0.6 * tt) * (tt * 2.5)

func deploy_chute():
	if mode != "fly" or wreck:
		return
	if fn.get("chute", 0) == 0:
		msg.text = "Нет парашюта"
		return
	if chute_open:
		return
	var h := sqrt(px * px + py * py + pz * pz) - R
	var rho := 1.225 * exp(-h / 5600.0) if h < ATM else 0.0
	if 0.5 * rho * vel.length_squared() > 7000.0:
		for e in fp:
			if e.alive and e.id == "chute":
				burn_part(e)
		msg.text = "ПАРАШЮТЫ СОРВАНО (слишком быстро)"
		return
	chute_open = true
	for e in fp:
		if e.alive and e.id == "chute":
			var cp = e.node.get_node_or_null("canopy")
			if cp:
				cp.visible = true
	msg.text = "Парашют раскрыт"

func orbit_ap() -> Vector2:
	var rv := Vector3(px, py, pz)
	var r := rv.length()
	var v2 := vel.length_squared()
	var E := v2 / 2.0 - MU / r
	if E >= 0.0:
		return Vector2(1e9, 1e9)
	var ev := (rv * (v2 - MU / r) - vel * rv.dot(vel)) / MU
	var a := -MU / (2.0 * E)
	return Vector2(a * (1.0 + ev.length()) - R, a * (1.0 - ev.length()) - R)

func autopilot():
	if not auto or wreck or mode != "fly" or state != "":
		return
	var rv := Vector3(px, py, pz)
	var r := rv.length()
	var h := r - R
	var upn := rv / r
	var hor := vel - upn * vel.dot(upn)
	var east := Vector3.RIGHT - upn * Vector3.RIGHT.dot(upn)
	east = east.normalized() if east.length() > 0.01 else Vector3.BACK
	var hd := hor.normalized() if hor.length() > 30.0 else east
	var ap := orbit_ap()
	if act == 0:
		stage()
	elif gs.has(act) and gs[act].fuel < 1.0 and thr > 0.0:
		if next_grp(act) == act:
			auto = false
			btns["auto"].text = "АВТО"
			msg.text = "АВТО: топливо закончилось"
			return
		stage()
	match auto_ph:
		0:
			thr = 1.0
			var f := clampf(h / 45000.0, 0.0, 1.0)
			var pitch := (PI / 2.0) * (1.0 - sqrt(f))
			auto_dir = hd * cos(pitch) + upn * sin(pitch)
			if ap.x > 90000.0:
				thr = 0.0
				auto_ph = 1
				msg.text = "АВТО: подъём по инерции"
		1:
			thr = 0.0
			auto_dir = vel.normalized() if vel.length() > 5.0 else upn
			if h < ATM and ap.x < 88000.0:
				thr = 0.5
			if h > ATM and (vel.dot(upn) < 10.0 or ap.x - h < 1500.0):
				auto_ph = 2
				msg.text = "АВТО: выход на орбиту"
		2:
			auto_dir = hd
			thr = 1.0 if bs.y.angle_to(hd) < 0.2 else 0.0
			if ap.y > 80000.0:
				thr = 0.0
				auto = false
				btns["auto"].text = "АВТО"
				msg.text = "ОРБИТА ДОСТИГНУТА!"
	if thr > 0.0:
		warp = 1
		btns["wp"].text = "x1"

# ---------- планета ----------
func land_col(dir: Vector3, th: float, cn: FastNoiseLite, dn: FastNoiseLite) -> Color:
	if th < 0.35:
		return Color(.24,.43,.19)
	if th > 2.6:
		return Color(.95, .97, 1.0)
	var v := cn.get_noise_3d(dir.x, dir.y, dir.z)
	var bl := clampf((th - 0.35) / 0.4, 0.0, 1.0)
	v = lerpf(0.5, v, bl)
	if v < -0.05:
		return Color(.045, .23, .65)
	if dn.get_noise_3d(dir.x, dir.y, dir.z) > 0.25:
		return Color(1, .85, .55)
	return Color(.18,.38,.16)

func planet_mesh() -> ArrayMesh:
	var ths: Array = [0.0]
	var th := 0.00025
	while th < 1.2:
		ths.append(th)
		th *= 1.35
	for i in range(1, 71):
		ths.append(1.2 + (PI - 1.2) * i / 70.0)
	var seg := 192
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var tans := PackedFloat32Array()
	var cn := FastNoiseLite.new()
	cn.frequency = 1.3
	var dn := FastNoiseLite.new()
	dn.frequency = 3.0
	dn.seed = 5
	for i in ths.size():
		var s := sin(ths[i])
		var c := cos(ths[i])
		for j in seg + 1:
			var ph := TAU * j / seg
			var dir := Vector3(s * cos(ph), c, s * sin(ph))
			verts.append(dir * R)
			nrm.append(dir)
			uvs.append(Vector2(dir.x * R / 40.0, dir.z * R / 40.0))
			var tg := Vector3.RIGHT - dir * dir.x
			if tg.length() < 0.05:
				tg = Vector3.BACK - dir * dir.z
			tg = tg.normalized()
			var bt := Vector3.BACK - dir * dir.z
			tans.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, 1.0 if dir.cross(tg).dot(bt) > 0.0 else -1.0]))
			cols.append(land_col(dir, ths[i], cn, dn))
	for i in ths.size() - 1:
		for j in seg:
			var a := i * (seg + 1) + j
			var b := a + seg + 1
			idx.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TANGENT] = tans
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

func tree_batch(mesh: CylinderMesh, material: Material) -> MultiMesh:
	mesh.radial_segments = 8
	mesh.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = 90
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = batch
	trees.visibility_range_end = 4500.0
	planet.add_child(trees)
	return batch

func build_planet():
	planet = MeshInstance3D.new()
	planet.mesh = planet_mesh()
	var m := ShaderMaterial.new()
	m.shader = preload("res://terrain.gdshader")
	m.set_shader_parameter("soil", ground_tex())
	m.set_shader_parameter("relief", ground_n)
	planet.material_override = m
	add_child(planet)
	var sh := SphereMesh.new()
	sh.radius = R + 18000.0
	sh.height = 2.0 * sh.radius
	sh.radial_segments = 96
	sh.rings = 48
	var am := ShaderMaterial.new()
	am.shader = preload("res://limb.gdshader")
	am.set_shader_parameter("sunlight", sunlight)
	var shell := MeshInstance3D.new()
	shell.mesh = sh
	shell.material_override = am
	planet.add_child(shell)
	var pad := mi(BoxMesh.new(), Color(.62, .62, .6), Vector3(0, R - 0.45, 0))
	pad.scale = Vector3(60, 1, 60)
	planet.add_child(pad)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tr := CylinderMesh.new()
	tr.top_radius = .3
	tr.bottom_radius = .4
	tr.height = 3.0
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(.3, .2, .1)
	var co := CylinderMesh.new()
	co.top_radius = 0.0
	co.bottom_radius = 2.2
	co.height = 6.0
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(.08, .3, .1)
	var trunks := tree_batch(tr, tm)
	var crowns := tree_batch(co, cm)
	for i in trunks.instance_count:
		var ang := rng.randf() * TAU
		var dd := rng.randf_range(90.0, 800.0)
		var bx := cos(ang) * dd
		var bz := sin(ang) * dd
		var by := sqrt(R * R - bx * bx - bz * bz)
		var sc := rng.randf_range(.8, 1.6)
		var basis_tree := Basis.IDENTITY.scaled(Vector3.ONE * sc)
		trunks.set_instance_transform(i, Transform3D(basis_tree, Vector3(bx, by + 1.5 * sc - .2, bz)))
		crowns.set_instance_transform(i, Transform3D(basis_tree, Vector3(bx, by + 6.0 * sc - .2, bz)))
	var btx := bld_tex()
	for i in 12:
		var ang := rng.randf() * TAU
		var dd := rng.randf_range(70.0, 400.0)
		var hh := rng.randf_range(5.0, 25.0)
		var bx := cos(ang) * dd
		var bz := sin(ang) * dd
		var by := sqrt(R * R - bx * bx - bz * bz)
		var wd := rng.randf_range(6.0, 16.0)
		var bo := MeshInstance3D.new()
		bo.mesh = BoxMesh.new()
		var bmt := StandardMaterial3D.new()
		bmt.albedo_texture = btx
		bmt.uv1_scale = Vector3(maxf(1.0, wd / 8.0), maxf(1.0, hh / 8.0), 1)
		bo.material_override = bmt
		bo.position = Vector3(bx, by - .5 + hh / 2.0, bz)
		bo.scale = Vector3(wd, hh, wd)
		planet.add_child(bo)
	var tw := box(3.0, 70.0, 3.0, "r", Vector3(40, sqrt(R * R - 1600.0) + 35.0, 0))
	planet.add_child(tw)

# ---------- интерфейс ----------
func mk(parent: Control, key: String, text: String, x: int, y: int, bw: int, bh: int):
	var b := Button.new()
	b.text = text
	b.position = Vector2(x, y)
	b.size = Vector2(bw, bh)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", 22)
	parent.add_child(b)
	btns[key] = b

func build_ui():
	var vs := get_viewport().get_visible_rect().size
	var W := int(vs.x)
	var H := int(vs.y)
	var TM := 64
	var cl := CanvasLayer.new()
	add_child(cl)
	cb = Control.new()
	cf = Control.new()
	var cc := Control.new()
	cl.add_child(cb)
	cl.add_child(cf)
	cl.add_child(cc)
	cf.visible = false
	hud = Label.new()
	hud.position = Vector2(14, TM)
	hud.add_theme_font_size_override("font_size", 22)
	cf.add_child(hud)
	info = Label.new()
	info.position = Vector2(780, TM)
	info.add_theme_font_size_override("font_size", 21)
	cb.add_child(info)
	msg = Label.new()
	msg.position = Vector2(0, H / 2 - 30)
	msg.size = Vector2(W, 60)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 34)
	cc.add_child(msg)
	var bl := [["pm", "< Деталь"], ["pp", "Деталь >"], ["add", "ДОБАВИТЬ"], ["del", "УДАЛИТЬ"],
		["sm", "Выбор <"], ["sp", "Выбор >"], ["sym", "СИММЕТРИЯ"], ["grp", "СТУПЕНЬ №"],
		["ml", "Влево"], ["mr", "Вправо"], ["mu", "Вверх"], ["md", "Вниз"], ["cat", "КАТЕГОРИЯ"]]
	for i in bl.size():
		mk(cb, bl[i][0], bl[i][1], 20 + (i / 4) * 185, TM + (i % 4) * 78, 175, 68)
	mk(cb, "go", "ЗАПУСК", W - 300, H - 110, 280, 90)
	mk(cf, "pu", "^", 75, H - 275, 90, 80)
	mk(cf, "pl", "<", 20, H - 185, 90, 80)
	mk(cf, "pd", "v", 75, H - 95, 90, 80)
	mk(cf, "pr", ">", 130, H - 185, 90, 80)
	mk(cf, "rl", "КР<", 20, H - 275, 50, 80)
	mk(cf, "rr", "КР>", 170, H - 275, 50, 80)
	mk(cf, "tm", "МАКС", W - 110, H - 380, 100, 80)
	mk(cf, "tu", "+", W - 110, H - 290, 100, 80)
	mk(cf, "td", "-", W - 110, H - 200, 100, 80)
	mk(cf, "tc", "СТОП", W - 110, H - 110, 100, 80)
	mk(cf, "sas", SAS_N[0], W / 2 - 235, H - 90, 110, 80)
	mk(cf, "stg", "СТУПЕНЬ", W / 2 - 115, H - 90, 160, 80)
	mk(cf, "wp", "x1", W / 2 + 55, H - 90, 110, 80)
	mk(cf, "auto", "АВТО", W / 2 - 235, H - 180, 160, 80)
	mk(cf, "chute", "ПАРАШЮТ", W / 2 - 55, H - 180, 170, 80)
	mk(cf, "rs", "АНГАР", W - 320, TM, 130, 70)
	mk(cc, "zi", "+", W - 90, TM, 80, 70)
	mk(cc, "zo", "-", W - 180, TM, 80, 70)

func hit(p: Vector2) -> String:
	for k in btns:
		if btns[k].is_visible_in_tree() and btns[k].get_global_rect().has_point(p):
			return k
	return ""

func press(b: String):
	msg.text = ""
	var P = parts[sel] if mode == "build" else null
	match b:
		"pm": pal = (pal + CATS[cat][1].size() - 1) % CATS[cat][1].size()
		"pp": pal = (pal + 1) % CATS[cat][1].size()
		"cat":
			cat = (cat + 1) % CATS.size()
			pal = 0
		"add": add_part()
		"del":
			if parts.size() > 1:
				parts.remove_at(sel)
				sel = clampi(sel - 1, 0, parts.size() - 1)
				build_ship()
		"sm":
			sel = (sel + parts.size() - 1) % parts.size()
			build_ship()
		"sp":
			sel = (sel + 1) % parts.size()
			build_ship()
		"sym":
			P.sym = P.sym % 6 + 1
			build_ship()
		"grp":
			P.grp = P.grp % 4 + 1
			build_ship()
		"ml":
			P.x -= 0.25
			build_ship()
		"mr":
			P.x += 0.25
			build_ship()
		"mu":
			P.y += 0.25
			build_ship()
		"md":
			P.y -= 0.25
			build_ship()
		"go": launch()
		"tu": thr = minf(1.0, thr + .1)
		"td": thr = maxf(0.0, thr - .1)
		"tm": thr = 1.0
		"tc": thr = 0.0
		"sas":
			sas_mode = (sas_mode + 1) % 4
			btns["sas"].text = SAS_N[sas_mode]
		"wp":
			var L := [1, 2, 5, 10, 50]
			warp = L[(L.find(warp) + 1) % 5]
			btns["wp"].text = "x%d" % warp
		"zi": cam_dist = maxf(8.0, cam_dist / 1.4)
		"zo": cam_dist = minf(5.0e6, cam_dist * 1.4)
		"rs": get_tree().reload_current_scene()
		"stg": stage()
		"auto":
			auto = not auto
			auto_ph = 0
			btns["auto"].text = "АВТО: ВКЛ" if auto else "АВТО"
			if auto and act == 0:
				stage()
		"chute": deploy_chute()
	if mode == "build":
		update_info()

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			var b := hit(e.position)
			if b != "":
				touches[e.index] = b
				press(b)
			elif mode == "build" and pick(e.position) >= 0:
				touches[e.index] = "part"
			else:
				touches[e.index] = ""
		else:
			if touches.get(e.index, "") == "part":
				drop_part()
			touches.erase(e.index)
	elif e is InputEventScreenDrag:
		var tt = touches.get(e.index, "")
		if tt == "part":
			drag_part(e.relative)
		elif tt == "":
			cam_yaw -= e.relative.x * 0.006
			cam_pitch = clampf(cam_pitch + e.relative.y * 0.006, -1.4, 1.4)

# ---------- физика ----------
func step(dt: float, inp: Vector3):
	var r := sqrt(px * px + py * py + pz * pz)
	var h := r - R
	var rho := 1.225 * exp(-h / 5600.0) if h < ATM else 0.0
	var m := tmass
	var up := bs.y
	T_now = 0.0
	var tq := Vector3.ZERO
	if not wreck and act > 0 and gs.has(act) and gs[act].fuel > 0.0:
		var burn := 0.0
		for e in fp:
			if not e.alive or e.grp != act or e.F <= 0.0:
				continue
			var thv := 1.0 if e.sol else thr
			if thv <= 0.0:
				continue
			var isp: float = e.ia + (e.iv - e.ia) * (1.0 - minf(1.0, rho / 1.225))
			var F: float = thv * e.F * isp / e.iv
			T_now += F
			burn += thv * e.F / (e.iv * G0)
			var rr: Vector3 = e.pos - com
			tq += Vector3(-rr.z * F, 0.0, rr.x * F)
		var consumed: float = minf(gs[act].fuel, burn * dt)
		if burn > 0.0 and dt > 0.0:
			var fraction := consumed / (burn * dt)
			T_now *= fraction
			tq *= fraction
			m -= consumed * .5
			gs[act].fuel -= consumed
	var g := -MU / (r * r * r)
	var an := up * (T_now / m)
	var sp := vel.length()
	if sp > 0.1 and rho > 0.0:
		var vd := vel / sp
		var ax := up.cross(vd)
		var sina := ax.length()
		var q := 0.5 * rho * sp * sp
		var area := front_area * (1.0 - sina) + side_area * sina
		an -= vd * (q * area * (0.3 + 0.5 * sina) / m)
		if chute_open:
			an -= vd * (q * 60.0 * fn.get("chute", 0) * 1.6 / m)
		if not wreck:
			w += ax * (q * side_area * 0.15 * (com.y - cp_y) / I_perp * dt)
			if q * sina > 30000.0:
				explode("КОНСТРУКЦИЯ РАЗРУШЕНА (аэродинамика)")
	gl = an.length() / G0
	var a := Vector3(g * px, g * py, g * pz) + an
	if not wreck:
		w += bs * (tq / I_perp) * dt
		w += bs * inp * (ctrl * dt)
		if inp == Vector3.ZERO and (sas_mode < 3 or auto):
			if auto:
				var wp2 := w - up * w.dot(up)
				w += (up.cross(auto_dir) * 1.6 - wp2 * 2.0).limit_length(minf(ctrl, 2.0)) * dt
			elif sas_mode == 0 or sp < 3.0:
				w *= exp(-1.2 * dt)
			else:
				var dd := vel / sp * (1.0 if sas_mode == 1 else -1.0)
				var wp := w - up * w.dot(up)
				w += (up.cross(dd) * 1.6 - wp * 2.0).limit_length(minf(ctrl, 2.0)) * dt
		thermal(dt, rho, sp, 1.0 if up.dot(vel) >= 0.0 else -1.0)
	if w.length() > 1e-7:
		bs = (Basis(w.normalized(), w.length() * dt) * bs).orthonormalized()
	vel += a * (.5 * dt)
	px += vel.x * dt
	py += vel.y * dt
	pz += vel.z * dt
	# Второй полушаг с гравитацией в новой точке орбиты.
	var r2 := px * px + py * py + pz * pz
	var gravity := Vector3(px,py,pz) * (-MU / (r2 * sqrt(r2)))
	vel += (gravity + an) * (.5 * dt)
	t += dt
	var fx := px + bs.y.x * low_dy
	var fy := py + bs.y.y * low_dy
	var fz := pz + bs.y.z * low_dy
	var rf := sqrt(fx * fx + fy * fy + fz * fz)
	if rf < R:
		var n := Vector3(fx, fy, fz) / rf
		if vel.dot(n) < 0.0:
			var s2 := vel.length()
			var sh := R - rf
			px += n.x * sh
			py += n.y * sh
			pz += n.z * sh
			if wreck:
				vel = Vector3.ZERO
				w = Vector3.ZERO
				state = "crash"
			elif s2 > legs_tol or (s2 > 4.0 and bs.y.dot(n) < 0.7):
				explode("КРУШЕНИЕ %d м/с" % int(s2))
				vel = Vector3.ZERO
				w = Vector3.ZERO
				state = "crash"
			else:
				vel = Vector3.ZERO
				w = Vector3.ZERO
				if t > 10.0 and act > 0:
					msg.text = "ПОСАДКА"

func fm(n: float) -> String:
	return "%.1f км" % (n / 1000.0) if absf(n) >= 10000.0 else "%d м" % int(n)

func _process(d: float):
	var inp := Vector3.ZERO
	for b in touches.values():
		match b:
			"pl": inp.z += 1.0
			"pr": inp.z -= 1.0
			"pu": inp.x -= 1.0
			"pd": inp.x += 1.0
			"rl": inp.y += 1.0
			"rr": inp.y -= 1.0
	var h := sqrt(px * px + py * py + pz * pz) - R
	autopilot()
	if mode == "fly" and state == "":
		if not wreck:
			recalc()
		var wp := mini(warp, 5) if h < ATM else warp
		var tot := minf(d, 0.05) * wp
		var n := ceili(tot / 0.02)
		for i in n:
			if state != "":
				break
			if i > 0 and not wreck and T_now > 0.0:
				recalc()
			step(tot / n, inp)
	h = sqrt(px * px + py * py + pz * pz) - R
	ship.basis = bs
	body.position = Vector3(0, -pv, 0) if mode == "build" else -com
	planet.position = Vector3(-px, -py, -pz)
	if mode == "fly":
		for e in fp:
			if not e.alive:
				continue
			glow(e)
			if e.id == "sol":
				var pn = e.node.get_node_or_null("panel")
				if pn:
					pn.scale.x = move_toward(pn.scale.x, 1.0 if h > ATM else 0.12, d * 0.4)
			if e.has("flame") and not wreck:
				var on: bool = act > 0 and e.grp == act and gs[act].fuel > 0.0 and (e.sol or thr > 0.0)
				var jets: Node3D = e.flame
				jets.visible = on
				if on:
					var power := 1.0 if e.sol else thr
					jets.scale.y = (1.0 + 6.0*power) * (1.0 + .45*smoothstep(0.0, ATM, h))
	if debris.size() > 0:
		var nn := Vector3(px, py, pz).normalized()
		var r0 := sqrt(px * px + py * py + pz * pz)
		var acc := bs.y * (T_now / tmass) if not wreck else Vector3.ZERO
		var dead := []
		var air := exp(-maxf(h,0.0)/5600.0) if h < ATM else 0.0
		for dbr in debris:
			if state == "crash":
				dbr.v -= nn * 9.8 * d
			else:
				dbr.v -= acc * d
			dbr.v *= exp(-air*.38*d)
			dbr.rel += dbr.v * d
			var alt: float = (r0 - R) + dbr.rel.dot(nn)
			if alt < 0.0:
				dbr.rel -= nn * alt
				var vn: float = dbr.v.dot(nn)
				dbr.v = (dbr.v - nn * vn) * 0.6 - nn * vn * 0.25
				dbr.av *= 0.7
			var node: Node3D = dbr.n
			node.position = dbr.rel
			if dbr.av.length() > 0.01:
				node.basis = (Basis(dbr.av.normalized(), dbr.av.length() * d) * node.basis).orthonormalized()
			if dbr.has("life"):
				dbr.life -= d
				if dbr.life <= 0.0:
					dead.append(dbr)
			elif dbr.rel.length_squared() > 64000000.0:
				dead.append(dbr)
		for dbr in dead:
			dbr.n.queue_free()
			debris.erase(dbr)
	var k := clampf((h - 4000.0) / 66000.0, 0.0, 1.0)
	env.ambient_light_color = Color(.55, .58, .65).lerp(Color(.3, .3, .34), k)
	if mode == "build":
		cam_pitch = maxf(cam_pitch, asin(clampf((gy + 1.5) / cam_dist, -1.0, 1.0)))
	elif h < 3000.0 and absf(Vector3(px, py, pz).normalized().y) > 0.98:
		cam_pitch = maxf(cam_pitch, asin(clampf((low_dy + 1.5) / cam_dist, -1.0, 1.0)))
	cam.position = Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var hz := sqrt(2.0 * R * maxf(h, 0.0) + h * h)
	var far := maxf(20000.0, (hz + cam_dist + (2.0 * R if cam_dist > 2.0e5 else 0.0)) * 1.6)
	cam.far = minf(far, 2.0e7)
	cam.near = maxf(0.3, cam.far * 2.0e-6)
	var cwp := Vector3(px, py, pz) + cam.position
	var calt := cwp.length() - R
	if calt < 1.5:
		cam.position += cwp.normalized() * (1.5 - calt)
	cam.look_at(Vector3.ZERO, Vector3.UP)
	sky_mat.set_shader_parameter("vacuum", smoothstep(4000.0, ATM, calt))
	sky_mat.set_shader_parameter("zenith", cwp.normalized())
	if mode != "fly":
		return
	var rv := Vector3(px, py, pz)
	var r := rv.length()
	var v2 := vel.length_squared()
	var ev := (rv * (v2 - MU / r) - vel * rv.dot(vel)) / MU
	var e := ev.length()
	var E := v2 / 2.0 - MU / r
	var hv := rv.cross(vel)
	om.clear_surfaces()
	var orb := ""
	if E < 0.0:
		var a := -MU / (2.0 * E)
		var pe := a * (1.0 - e) - R
		orb = "Апогей %s\nПеригей %s" % [fm(a * (1.0 + e) - R), fm(pe)]
		if pe > ATM and not wreck:
			orb += "\n* СТАБИЛЬНАЯ ОРБИТА *"
		if h > 3000.0 and e < 0.999:
			var ex := ev.normalized() if e > 1e-4 else rv.normalized()
			var q := hv.normalized().cross(ex)
			var pp := hv.length_squared() / MU
			om.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
			for i in 181:
				var nu := TAU * i / 180.0
				om.surface_add_vertex((ex * cos(nu) + q * sin(nu)) * (pp / (1.0 + e * cos(nu))) - rv)
			om.surface_end()
	else:
		orb = "Траектория ухода"
	var fuelp := 0
	if act > 0 and gs.has(act) and gs[act].cap > 0.0:
		fuelp = int(gs[act].fuel / gs[act].cap * 100.0)
	hud.add_theme_color_override("font_color", Color(1, .45, .35) if heat_ratio > 0.7 else Color.WHITE)
	hud.text = "[v5] Высота %s%s\nСкорость %d м/с\n%s\nТяга %d%%  Ступень %d топл. %d%%\nМасса %.1f т  Перегр. %.1f g\nНагрев %d%%  T+%d с" % [
		fm(h), "  — КОСМОС —" if h > ATM else "", int(vel.length()), orb, int(thr * 100.0), act, fuelp,
		tmass / 1000.0, gl, int(heat_ratio * 100.0), int(t)]
	if fn.get("sol", 0) > 0:
		hud.text += "\nЭнергия %d Вт" % int(fn.get("sol", 0) * 1500.0 * (1.0 if h > ATM else 0.3))
	if fn.get("ant", 0) > 0:
		hud.text += "\nСвязь: есть"
	if chute_open:
		hud.text += "\nПарашют раскрыт"
	if auto:
		hud.text += "\nАВТОПИЛОТ, фаза %d" % auto_ph
