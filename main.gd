extends Node3D
# Rocket Sim v3: свободный конструктор, ступени-группы, центр масс/момент инерции, аэродинамика, взрывы.
const MU := 3.5316e12
const R := 600000.0
const G0 := 9.81
const ATM := 70000.0
# id: [имя, длина, масса сухая, топливо, тяга, Isp вак, Isp атм, радиальная(1), твердотопливная(1)]
const PARTS := {
	"pod": ["Command Pod", 2.6, 1500.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"cab": ["Crew Cabin", 3.0, 1200.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"tS": ["Tank S", 3.0, 400.0, 3600.0, 0.0, 0.0, 0.0, 0, 0],
	"tM": ["Tank M", 5.0, 900.0, 8000.0, 0.0, 0.0, 0.0, 0, 0],
	"tL": ["Tank L", 8.0, 1800.0, 16000.0, 0.0, 0.0, 0.0, 0, 0],
	"dec": ["Separator", 0.6, 150.0, 0.0, 0.0, 0.0, 0.0, 0, 0],
	"eS": ["Engine S", 1.5, 900.0, 0.0, 160000.0, 350.0, 300.0, 0, 0],
	"eL": ["Engine L", 2.5, 3000.0, 0.0, 600000.0, 320.0, 280.0, 0, 0],
	"eC": ["Engine x3", 1.8, 2700.0, 0.0, 480000.0, 350.0, 300.0, 0, 0],
	"bst": ["Booster (solid)", 8.0, 800.0, 5500.0, 350000.0, 250.0, 230.0, 1, 1],
	"fin": ["Fin", 3.0, 80.0, 0.0, 0.0, 0.0, 0.0, 1, 0]}
const PIDS := ["pod", "cab", "tS", "tM", "tL", "dec", "eS", "eL", "eC", "bst", "fin"]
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
var sas := true
var state := ""
var t := 0.0
var T_now := 0.0
var com := Vector3.ZERO
var tmass := 1000.0
var I_perp := 1000.0
var low_dy := 0.0
var cp_y := 0.0
var side_area := 30.0
var front_area := 7.0
var ship_h := 10.0
var cam_yaw := 0.0
var cam_pitch := 0.25
var cam_dist := 30.0
var ship: Node3D
var body: Node3D
var planet: MeshInstance3D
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
var flame_mat: StandardMaterial3D

# ---------- материалы и меши ----------
func make_tex() -> ImageTexture:
	var img := Image.create(128, 128, true, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var c := 1.0 - 0.07 * randf()
			var ym := y % 64
			if ym < 2 or x % 16 < 1:
				c = 0.22
			elif (ym == 5 or ym == 58) and x % 8 == 4:
				c = 0.45
			img.set_pixel(x, y, Color(c, c, c))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func mat(key: String, h: float) -> StandardMaterial3D:
	var cols := {"w": Color(.92, .92, .94), "o": Color(.95, .5, .15), "k": Color(.2, .2, .22), "r": Color(.8, .13, .1), "g": Color(.6, .66, .72)}
	var m := StandardMaterial3D.new()
	m.albedo_texture = seam
	m.albedo_color = cols[key]
	m.metallic = .35
	m.roughness = .45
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
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 32
	var m := MeshInstance3D.new()
	m.mesh = c
	m.material_override = mat(key, h)
	m.position = pos
	return m

func mesh_part(id: String, hl: bool) -> Node3D:
	var n := Node3D.new()
	var L: float = PARTS[id][1]
	match id:
		"pod":
			n.add_child(cyl(.5, 1.5, L, "w", Vector3(0, L / 2, 0)))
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
		"eS": n.add_child(cyl(.4, .9, L, "k", Vector3(0, L / 2, 0)))
		"eL": n.add_child(cyl(.6, 1.4, L, "k", Vector3(0, L / 2, 0)))
		"eC":
			for i in 3:
				var a := TAU * i / 3.0
				n.add_child(cyl(.3, .65, L, "k", Vector3(cos(a) * .85, L / 2, sin(a) * .85)))
		"bst":
			n.add_child(cyl(.7, .7, L - 1.2, "r", Vector3(0, .6 + (L - 1.2) / 2, 0)))
			n.add_child(cyl(0, .7, 1.2, "r", Vector3(0, L - .6, 0)))
			n.add_child(cyl(.3, .55, .6, "k", Vector3(0, .3, 0)))
		"fin":
			var f := MeshInstance3D.new()
			f.mesh = BoxMesh.new()
			f.scale = Vector3(1.4, L, .12)
			f.position = Vector3(.7, L / 2, 0)
			f.material_override = mat("g", L)
			n.add_child(f)
	if hl:
		for c in n.get_children():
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
	flame_mat = StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1, .65, .15)
	parts = saved_parts.duplicate(true)
	if parts.is_empty():
		parts = [{"id": "pod", "x": 0.0, "y": 0.0, "sym": 1, "grp": 4}]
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
	cam = Camera3D.new()
	cam.far = 100000.0
	add_child(cam)
	cam.make_current()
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

# ---------- сборка корабля из деталей ----------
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
	var ymin := 1e9
	for p in parts:
		ymin = minf(ymin, p.y)
	for i in parts.size():
		var p = parts[i]
		var d = PARTS[p.id]
		var cnt: int = p.sym if absf(p.x) > 0.01 else 1
		for k in cnt:
			var ang := TAU * k / cnt
			var node := mesh_part(p.id, i == sel and mode == "build")
			node.position = Vector3(cos(ang) * p.x, p.y - ymin, sin(ang) * p.x)
			node.rotation.y = -ang
			body.add_child(node)
			var e := {"id": p.id, "pos": node.position + Vector3(0, d[1] / 2.0, 0), "grp": p.grp, "dry": d[2], "fc": d[3],
				"F": d[4], "iv": d[5], "ia": d[6], "sol": d[8] == 1, "rad": d[7] == 1, "len": d[1], "node": node, "alive": true}
			if d[4] > 0.0:
				var fl := MeshInstance3D.new()
				fl.mesh = flame_mesh
				fl.material_override = flame_mat
				fl.visible = false
				node.add_child(fl)
				e["flame"] = fl
			if not gs.has(p.grp):
				gs[p.grp] = {"fuel": 0.0, "cap": 0.0}
			gs[p.grp].fuel += d[3]
			gs[p.grp].cap += d[3]
			fp.append(e)
	recalc()
	px = 0.0
	py = R - low_dy
	pz = 0.0
	if mode == "build":
		cam_dist = maxf(25.0, ship_h * 1.6)
		update_info()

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
	for e in fp:
		if not e.alive:
			continue
		var mm := part_mass(e)
		var r: Vector3 = e.pos - c
		I += mm * (r.y * r.y + 0.5 * (r.x * r.x + r.z * r.z) + 0.8)
		low = minf(low, e.pos.y - e.len / 2.0)
		top = maxf(top, e.pos.y + e.len / 2.0)
		var wd := 3.0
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
	cp_y = cy / ca
	side_area = ca
	front_area = 7.1 + 1.5 * nb
	ship_h = top - low

func update_info():
	var d = PARTS[PIDS[pal]]
	var s := "Add: %s (%.1f t)\n" % [d[0], (d[2] + d[3]) / 1000.0]
	if parts.size() > 0:
		var p = parts[sel]
		s += "Sel #%d %s  x=%.1f y=%.1f SYM=%d STAGE=%d\n" % [sel + 1, PARTS[p.id][0], p.x, p.y, p.sym, p.grp]
	var ks := gs.keys()
	ks.sort()
	var tot := 0.0
	for e in fp:
		tot += part_mass(e)
	s += "Mass %.1f t  Parts %d  CoM y=%.1f CoP y=%.1f\n" % [tot / 1000.0, fp.size(), com.y, cp_y]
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
		s += "Stage %d: dv %d  TWR %.2f\n" % [k, int(dv), F / (rem * G0)]
		dvt += dv
		rem -= fuel + dry
	info.text = s + "TOTAL dv %d m/s (orbit ~4500)\nCoM must be ABOVE CoP (add fins low) [v3]" % int(dvt)

func add_part():
	if parts.size() >= 30:
		return
	var id: String = PIDS[pal]
	var d = PARTS[id]
	var gp: int = parts[sel].grp
	var p := {"id": id, "x": 0.0, "y": 0.0, "sym": 1, "grp": gp}
	if d[7] == 1:
		p.x = 2.2 if id == "bst" else 1.6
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

func launch():
	var g1 := next_grp(0)
	var F := 0.0
	var has_pod := false
	for e in fp:
		if e.id == "pod":
			has_pod = true
		if e.grp == g1:
			F += e.F * e.ia / e.iv if e.F > 0.0 else 0.0
	if not has_pod:
		msg.text = "Need a Command Pod!"
		return
	if F / (tmass * G0) < 1.05:
		msg.text = "TWR < 1.05 in first stage"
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
	cam_dist = 45.0
	msg.text = "Press STAGE to ignite"

func next_grp(after: int) -> int:
	var best := 99
	for e in fp:
		if e.alive and e.grp > after and e.grp < best:
			best = e.grp
	return best if best < 99 else after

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
			debris.append({"n": n, "rel": n.position, "v": rel.normalized() * 2.5 - bs.y * 3.0 + Vector3(randf() - .5, randf() - .5, randf() - .5) * 2.0,
				"av": Vector3(randf() - .5, randf() - .5, randf() - .5) * 1.2})
			if e.has("flame"):
				e.flame.visible = false
	act = ng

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
		debris.append({"n": n, "rel": n.position, "v": dirv.normalized() * randf_range(8.0, 35.0),
			"av": Vector3(randf() - .5, randf() - .5, randf() - .5) * 6.0})
	var p := CPUParticles3D.new()
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 140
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
	sm.material = mt
	p.mesh = sm
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 40.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 1.0
	p.scale_amount_max = 4.5
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1, .95, .5), Color(1, .4, .05), Color(.2, .2, .2, 0)])
	gr.offsets = PackedFloat32Array([0, .35, 1])
	p.color_ramp = gr
	add_child(p)

# ---------- планета ----------
func build_planet():
	var sm := SphereMesh.new()
	sm.radius = R
	sm.height = 2.0 * R
	sm.radial_segments = 256
	sm.rings = 128
	planet = MeshInstance3D.new()
	planet.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.25, .5, .2)
	planet.material_override = m
	add_child(planet)
	var pad := mi(BoxMesh.new(), Color(.5, .5, .5), Vector3(0, R - 0.5, 0))
	pad.scale = Vector3(60, 1, 60)
	planet.add_child(pad)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		var ang := rng.randf() * TAU
		var dd := rng.randf_range(50.0, 320.0)
		var hh := rng.randf_range(4.0, 24.0)
		var bx := cos(ang) * dd
		var bz := sin(ang) * dd
		var by := sqrt(R * R - bx * bx - bz * bz)
		var bo := mi(BoxMesh.new(), Color(.45 + rng.randf() * .2, .4, .3), Vector3(bx, by - 4.0 + hh / 2.0, bz))
		bo.scale = Vector3(rng.randf_range(4.0, 14.0), hh, rng.randf_range(4.0, 14.0))
		planet.add_child(bo)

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
	info.position = Vector2(590, TM)
	info.add_theme_font_size_override("font_size", 21)
	cb.add_child(info)
	msg = Label.new()
	msg.position = Vector2(0, H / 2 - 30)
	msg.size = Vector2(W, 60)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 36)
	cc.add_child(msg)
	var bl := [["pm", "< Part"], ["pp", "Part >"], ["add", "ADD"], ["del", "DELETE"],
		["sm", "Sel <"], ["sp", "Sel >"], ["sym", "SYM"], ["grp", "STAGE #"],
		["ml", "Left"], ["mr", "Right"], ["mu", "Up"], ["md", "Down"]]
	for i in bl.size():
		mk(cb, bl[i][0], bl[i][1], 20 + (i / 4) * 185, TM + (i % 4) * 78, 175, 68)
	mk(cb, "go", "LAUNCH", W - 300, H - 110, 280, 90)
	mk(cf, "pu", "^", 75, H - 275, 90, 80)
	mk(cf, "pl", "<", 20, H - 185, 90, 80)
	mk(cf, "pd", "v", 75, H - 95, 90, 80)
	mk(cf, "pr", ">", 130, H - 185, 90, 80)
	mk(cf, "rl", "RL", 20, H - 275, 50, 80)
	mk(cf, "rr", "RR", 170, H - 275, 50, 80)
	mk(cf, "tm", "MAX", W - 110, H - 380, 100, 80)
	mk(cf, "tu", "+", W - 110, H - 290, 100, 80)
	mk(cf, "td", "-", W - 110, H - 200, 100, 80)
	mk(cf, "tc", "CUT", W - 110, H - 110, 100, 80)
	mk(cf, "sas", "SAS", W / 2 - 215, H - 90, 110, 80)
	mk(cf, "stg", "STAGE", W / 2 - 95, H - 90, 140, 80)
	mk(cf, "wp", "x1", W / 2 + 65, H - 90, 110, 80)
	mk(cf, "rs", "HANGAR", W - 320, TM, 130, 70)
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
		"pm": pal = (pal + PIDS.size() - 1) % PIDS.size()
		"pp": pal = (pal + 1) % PIDS.size()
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
			P.x -= 0.5
			build_ship()
		"mr":
			P.x += 0.5
			build_ship()
		"mu":
			P.y += 0.5
			build_ship()
		"md":
			P.y -= 0.5
			build_ship()
		"go": launch()
		"tu": thr = minf(1.0, thr + .1)
		"td": thr = maxf(0.0, thr - .1)
		"tm": thr = 1.0
		"tc": thr = 0.0
		"sas":
			sas = not sas
			btns["sas"].text = "SAS" if sas else "sas-off"
		"wp":
			var L := [1, 2, 5, 10, 50]
			warp = L[(L.find(warp) + 1) % 5]
			btns["wp"].text = "x%d" % warp
		"zi": cam_dist = maxf(8.0, cam_dist / 1.4)
		"zo": cam_dist = minf(5.0e6, cam_dist * 1.4)
		"rs": get_tree().reload_current_scene()
		"stg": stage()
	if mode == "build":
		update_info()

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			var b := hit(e.position)
			touches[e.index] = b
			if b != "":
				press(b)
		else:
			touches.erase(e.index)
	elif e is InputEventScreenDrag:
		if touches.get(e.index, "") == "":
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
		gs[act].fuel = maxf(0.0, gs[act].fuel - burn * dt)
	var g := -MU / (r * r * r)
	var a := Vector3(g * px, g * py, g * pz) + up * (T_now / m)
	var sp := vel.length()
	if sp > 0.1 and rho > 0.0:
		var vd := vel / sp
		var ax := up.cross(vd)
		var sina := ax.length()
		var q := 0.5 * rho * sp * sp
		var area := front_area * (1.0 - sina) + side_area * sina
		a -= vd * (q * area * (0.3 + 0.5 * sina) / m)
		if not wreck:
			w += ax * (q * side_area * 0.15 * (com.y - cp_y) / I_perp * dt)
			if q * sina > 30000.0:
				explode("STRUCTURAL FAILURE (aero)")
	if not wreck:
		w += bs * (tq / I_perp) * dt
		w += bs * inp * (0.8 * dt)
		if inp == Vector3.ZERO and sas:
			w *= exp(-1.2 * dt)
	if w.length() > 1e-7:
		bs = (Basis(w.normalized(), w.length() * dt) * bs).orthonormalized()
	vel += a * dt
	px += vel.x * dt
	py += vel.y * dt
	pz += vel.z * dt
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
			elif s2 > 10.0 or (s2 > 4.0 and bs.y.dot(n) < 0.7):
				explode("CRASH %d m/s" % int(s2))
				vel = Vector3.ZERO
				w = Vector3.ZERO
				state = "crash"
			else:
				vel = Vector3.ZERO
				w = Vector3.ZERO
				if t > 10.0 and act > 0:
					msg.text = "LANDED"

func fm(n: float) -> String:
	return "%.1f km" % (n / 1000.0) if absf(n) >= 10000.0 else "%d m" % int(n)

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
	if mode == "fly" and state == "":
		if not wreck:
			recalc()
		var wp := mini(warp, 5) if h < ATM else warp
		var tot := minf(d, 0.05) * wp
		var n := ceili(tot / 0.02)
		for i in n:
			if state != "":
				break
			step(tot / n, inp)
	h = sqrt(px * px + py * py + pz * pz) - R
	ship.basis = bs
	body.position = -com
	planet.position = Vector3(-px, -py, -pz)
	if mode == "fly" and not wreck:
		for e in fp:
			if e.alive and e.has("flame"):
				var on: bool = act > 0 and e.grp == act and gs[act].fuel > 0.0 and (e.sol or thr > 0.0)
				var fl: MeshInstance3D = e.flame
				fl.visible = on
				fl.scale = Vector3(1, 2.0 + 8.0 * (1.0 if e.sol else thr), 1)
				fl.position.y = -fl.scale.y / 2.0
	# обломки
	if debris.size() > 0:
		var nn := Vector3(px, py, pz).normalized()
		var r0 := sqrt(px * px + py * py + pz * pz)
		var acc := bs.y * (T_now / tmass) if not wreck else Vector3.ZERO
		for dbr in debris:
			if state == "crash":
				dbr.v -= nn * 9.8 * d
			else:
				dbr.v -= acc * d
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
	var k := clampf(h / ATM, 0.0, 1.0)
	env.background_color = Color(.45, .65, .95).lerp(Color.BLACK, k)
	cam.position = Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var hz := sqrt(2.0 * R * maxf(h, 0.0) + h * h)
	var far := maxf(20000.0, (hz + cam_dist + (2.0 * R if cam_dist > 2.0e5 else 0.0)) * 1.6)
	cam.far = minf(far, 2.0e7)
	cam.near = maxf(0.3, cam.far * 2.0e-6)
	cam.look_at(Vector3.ZERO, Vector3.UP)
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
		orb = "Apo %s\nPeri %s" % [fm(a * (1.0 + e) - R), fm(pe)]
		if pe > ATM and not wreck:
			orb += "\n* STABLE ORBIT *"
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
		orb = "Escape trajectory"
	var fuelp := 0
	if act > 0 and gs.has(act) and gs[act].cap > 0.0:
		fuelp = int(gs[act].fuel / gs[act].cap * 100.0)
	hud.text = "[v3] Alt %s\nSpeed %d m/s\n%s\nThr %d%%  Stage %d fuel %d%%\nMass %.1f t  T+%ds" % [
		fm(h), int(vel.length()), orb, int(thr * 100.0), act, fuelp, tmass / 1000.0, int(t)]
