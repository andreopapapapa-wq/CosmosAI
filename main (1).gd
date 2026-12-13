extends Node3D
# Rocket Sim: ангар (конструктор) + 3D полёт с орбитальной физикой (float64), плавающее начало координат.
const MU := 3.5316e12
const R := 600000.0
const G0 := 9.81
const ATM := 70000.0
# Детали. Список строится СВЕРХУ ВНИЗ: капсула, затем добавляете детали вниз.
const PARTS := {
	"cap": {"n": "Capsule", "len": 4.0, "dry": 1500.0, "fuel": 0.0, "F": 0.0},
	"tS": {"n": "Tank S", "len": 3.0, "dry": 400.0, "fuel": 3600.0, "F": 0.0},
	"tM": {"n": "Tank M", "len": 5.0, "dry": 900.0, "fuel": 8000.0, "F": 0.0},
	"tL": {"n": "Tank L", "len": 8.0, "dry": 1800.0, "fuel": 16000.0, "F": 0.0},
	"dec": {"n": "Decoupler", "len": 0.6, "dry": 150.0, "fuel": 0.0, "F": 0.0},
	"eS": {"n": "Engine S", "len": 1.5, "dry": 900.0, "fuel": 0.0, "F": 160000.0, "iv": 350.0, "ia": 300.0},
	"eL": {"n": "Engine L", "len": 2.5, "dry": 3000.0, "fuel": 0.0, "F": 600000.0, "iv": 320.0, "ia": 280.0},
	"eC": {"n": "Engine x3", "len": 1.8, "dry": 2700.0, "fuel": 0.0, "F": 480000.0, "iv": 350.0, "ia": 300.0}}
static var saved_parts: Array = ["cap"]

var parts: Array = []
var mode := "build"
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
var total_len := 4.0
var cam_yaw := 0.0
var cam_pitch := 0.25
var cam_dist := 30.0
var stages: Array = []
var ship: Node3D
var flame: MeshInstance3D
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

func mi(mesh: Mesh, col: Color, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.material_override = mat
	m.position = pos
	return m

func cyl(rt: float, rb: float, h: float, col: Color, pos: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 24
	return mi(c, col, pos)

func _ready():
	parts = saved_parts.duplicate()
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

# ---------- конструктор ----------
func new_seg() -> Dictionary:
	return {"parts": [], "fuel": 0.0, "dry": 0.0, "F": 0.0, "iv": 0.0, "ia": 0.0, "len": 0.0}

func segs() -> Array:   # ступени снизу вверх; декаплер отделяется вместе с нижней ступенью
	var out := []
	var cur := new_seg()
	var rev := parts.duplicate()
	rev.reverse()
	for id in rev:
		var p = PARTS[id]
		cur.parts.append(id)
		cur.fuel += p.fuel
		cur.dry += p.dry
		cur.len += p.len
		if p.F > 0.0:
			cur.iv += p.F * p.iv
			cur.ia += p.F * p.ia
			cur.F += p.F
		if id == "dec":
			out.append(cur)
			cur = new_seg()
	if cur.parts.size() > 0:
		out.append(cur)
	for s in out:
		if s.F > 0.0:
			s.iv /= s.F
			s.ia /= s.F
	return out

func add_part_mesh(n: Node3D, id: String, y: float, idx: int):
	var L: float = PARTS[id].len
	var c := Vector3(0, y + L / 2.0, 0)
	match id:
		"cap": n.add_child(cyl(0, 1.5, L, Color(.85, .15, .15), c))
		"dec": n.add_child(cyl(1.55, 1.55, L, Color(.15, .15, .15), c))
		"eS": n.add_child(cyl(.4, .9, L, Color(.25, .25, .28), c))
		"eL": n.add_child(cyl(.6, 1.4, L, Color(.25, .25, .28), c))
		"eC":
			for i in 3:
				var a := TAU * i / 3.0
				n.add_child(cyl(.3, .65, L, Color(.25, .25, .28), c + Vector3(cos(a), 0, sin(a)) * .85))
		_: n.add_child(cyl(1.5, 1.5, L, Color(.92, .92, .92) if idx % 2 == 0 else Color(.9, .55, .2), c))

func build_ship():
	for c in ship.get_children():
		c.queue_free()
	stages = segs()
	var y := 0.0
	var idx := 0
	for s in stages:
		var n := Node3D.new()
		ship.add_child(n)
		s["node"] = n
		s["cap"] = s.fuel
		var yy := y
		for id in s.parts:
			add_part_mesh(n, id, yy, idx)
			yy += PARTS[id].len
		y += s.len
		idx += 1
	total_len = y
	flame = MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = .9
	fm.bottom_radius = 0
	fm.height = 1
	flame.mesh = fm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, .65, .15)
	flame.material_override = mat
	flame.visible = false
	ship.add_child(flame)
	if mode == "build":
		cam_dist = maxf(25.0, total_len * 1.7)
		info.text = stats() + "\n[v2] 3D objects: %d" % ship.get_child_count()

func stats() -> String:
	var ss := segs()
	var tot := 0.0
	for s in ss:
		tot += s.fuel + s.dry
	var out := "Parts %d  Mass %.1f t\n" % [parts.size(), tot / 1000.0]
	var dvt := 0.0
	var rem := tot
	for i in ss.size():
		var s = ss[i]
		var dv := 0.0
		if s.F > 0.0 and s.fuel > 0.0:
			dv = s.iv * G0 * log(rem / (rem - s.fuel))
		out += "Stage %d: dv %d m/s  TWR %.2f\n" % [i + 1, int(dv), s.F / (rem * G0)]
		dvt += dv
		rem -= s.fuel + s.dry
	return out + "TOTAL dv %d m/s (orbit needs ~4500)" % int(dvt)

func launch():
	var ss := segs()
	var tot := 0.0
	for s in ss:
		tot += s.fuel + s.dry
	if ss[0].F <= 0.0:
		msg.text = "Add an engine at the bottom!"
		return
	if ss[0].F / (tot * G0) < 1.05:
		msg.text = "TWR < 1.05: rocket can't lift off"
		return
	saved_parts = parts.duplicate()
	mode = "fly"
	cb.visible = false
	cf.visible = true
	msg.text = ""
	build_ship()
	px = 0.0
	py = R
	pz = 0.0
	vel = Vector3.ZERO
	bs = Basis.IDENTITY
	w = Vector3.ZERO
	t = 0.0
	thr = 0.0
	state = ""
	cam_dist = 45.0

# ---------- мир и UI ----------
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
	info.position = Vector2(470, TM)
	info.add_theme_font_size_override("font_size", 22)
	cb.add_child(info)
	msg = Label.new()
	msg.position = Vector2(0, H / 2 - 30)
	msg.size = Vector2(W, 60)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 36)
	cc.add_child(msg)
	var bl := [["tS", "Tank S"], ["tM", "Tank M"], ["tL", "Tank L"], ["dec", "Decoupler"], ["undo", "UNDO"],
		["eS", "Engine S"], ["eL", "Engine L"], ["eC", "Engine x3"]]
	for i in bl.size():
		mk(cb, bl[i][0], bl[i][1], 20 + (i / 5) * 215, TM + (i % 5) * 76, 200, 66)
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
	if PARTS.has(b):
		if parts.size() < 14:
			parts.append(b)
			msg.text = ""
			build_ship()
		return
	match b:
		"undo":
			if parts.size() > 1:
				parts.pop_back()
				msg.text = ""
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

func stage():
	if stages.size() < 2:
		return
	var s = stages.pop_front()
	s.node.queue_free()
	for o in stages:
		o.node.position.y -= s.len
	total_len -= s.len
	px += bs.y.x * s.len
	py += bs.y.y * s.len
	pz += bs.y.z * s.len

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
func mass() -> float:
	var m := 0.0
	for s in stages:
		m += s.fuel + s.dry
	return m

func step(dt: float, inp: Vector3):
	var r := sqrt(px * px + py * py + pz * pz)
	var h := r - R
	var rho := 1.225 * exp(-h / 5600.0) if h < ATM else 0.0
	var m := mass()
	var up := bs.y
	T_now = 0.0
	var s = stages[0]
	if thr > 0.0 and s.F > 0.0 and s.fuel > 0.0:
		var isp: float = s.ia + (s.iv - s.ia) * (1.0 - minf(1.0, rho / 1.225))
		T_now = thr * s.F * isp / s.iv
		s.fuel = maxf(0.0, s.fuel - thr * s.F / (s.iv * G0) * dt)
	var g := -MU / (r * r * r)
	var a := Vector3(g * px, g * py, g * pz) + up * (T_now / m)
	var sp := vel.length()
	if sp > 0.1 and rho > 0.0:
		var vd := vel / sp
		a -= vd * (0.5 * rho * sp * sp * 0.35 * 6.0 / m)
		w += up.cross(vd) * (rho * sp * sp * 1e-5 * dt)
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
	var r2 := sqrt(px * px + py * py + pz * pz)
	if r2 < R:
		var n := Vector3(px, py, pz) / r2
		if vel.dot(n) < 0.0:
			var s2 := vel.length()
			px = n.x * R
			py = n.y * R
			pz = n.z * R
			if s2 > 15.0 or (s2 > 4.0 and bs.y.dot(n) < 0.7):
				state = "crash"
				thr = 0.0
				msg.text = "CRASH %d m/s" % int(s2)
			else:
				vel = Vector3.ZERO
				w = Vector3.ZERO
				if t > 10.0:
					state = "land"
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
		var wp := mini(warp, 5) if h < ATM else warp
		var tot := minf(d, 0.05) * wp
		var n := ceili(tot / 0.02)
		for i in n:
			if state != "":
				break
			step(tot / n, inp)
	h = sqrt(px * px + py * py + pz * pz) - R
	ship.basis = bs
	planet.position = Vector3(-px, -py, -pz)
	flame.visible = T_now > 0.0
	flame.scale = Vector3(1, 3.0 + 7.0 * thr, 1)
	flame.position = Vector3(0, -flame.scale.y / 2.0, 0)
	var k := clampf(h / ATM, 0.0, 1.0)
	env.background_color = Color(.45, .65, .95).lerp(Color.BLACK, k)
	var center := bs.y * minf(total_len * .45, 14.0)
	cam.position = center + Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var hz := sqrt(2.0 * R * maxf(h, 0.0) + h * h)
	var far := maxf(20000.0, (hz + cam_dist + (2.0 * R if cam_dist > 2.0e5 else 0.0)) * 1.6)
	cam.far = minf(far, 2.0e7)
	cam.near = maxf(0.3, cam.far * 2.0e-6)
	cam.look_at(center, Vector3.UP)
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
		if pe > ATM:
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
	var s = stages[0]
	hud.text = "[v2] Alt %s\nSpeed %d m/s\n%s\nThr %d%%  Fuel %d%%\nStages %d  Mass %.1f t  T+%ds" % [
		fm(h), int(vel.length()), orb, int(thr * 100.0),
		int(s.fuel / s.cap * 100.0) if s.cap > 0.0 else 0, stages.size(), mass() / 1000.0, int(t)]
