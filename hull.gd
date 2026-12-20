extends RefCounted

# Профиль задаётся парами (радиус, высота). Обратный ход формирует стенку сопла.
static func lathe(profile: Array, segments: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(profile.size() - 1):
		var a: Vector2 = profile[row]
		var b: Vector2 = profile[row + 1]
		var slope := (b - a).normalized()
		for i in range(segments + 1):
			var u := float(i) / segments
			var axis := Vector3(cos(TAU*u), 0, sin(TAU*u))
			for point in [a,b]:
				st.set_normal(axis*slope.y - Vector3.UP*slope.x)
				st.set_uv(Vector2(u, point.y))
				st.add_vertex(axis*point.x + Vector3.UP*point.y)
			if i > 0:
				var k := 2*(row*(segments+1) + i - 1)
				for index in [k,k+2,k+1,k+1,k+2,k+3]:
					st.add_index(index)
	st.generate_tangents()
	return st.commit()

static func fin() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector2(0,0.22), Vector2(1.65,0), Vector2(1.55,0.85), Vector2(0,3)]
	for side in [-1,1]:
		var center := Vector3(.56,1,side*.11)
		for i in 4:
			var a: Vector2 = outline[i]
			var b: Vector2 = outline[(i+side+4)%4]
			st.set_uv(Vector2(.5,.5))
			st.add_vertex(center)
			for point in [b,a]:
				st.set_uv(point/3.0)
				st.add_vertex(Vector3(point.x,point.y,0))
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
