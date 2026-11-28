class_name Meshes
extends RefCounted
## Procedural meshes: lathe-turned rings (dial rings, bezels, knobs) and cut gems.


## Lathe: revolve a profile of (radius, z) points around the Z axis. Faces are flat along the
## profile (crisp machined bevels) and smooth around it. UV.x = angle 0..1, UV.y = radius
## (normalised by `uv_r`) so the brushed shader draws concentric lines.
static func lathe(profile: PackedVector2Array, segments := 96, uv_r := 1.0, arc := TAU, start := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var full := is_equal_approx(arc, TAU)
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var d := b - a
		# 2D normal of the segment in (r, z), pointing outward for a CCW profile
		var n2 := Vector2(d.y, -d.x).normalized()
		for s in segments:
			var t0 := start + arc * float(s) / segments
			var t1 := start + arc * float(s + 1) / segments
			var c0 := Vector2(cos(t0), sin(t0))
			var c1 := Vector2(cos(t1), sin(t1))
			var pa0 := Vector3(c0.x * a.x, c0.y * a.x, a.y)
			var pb0 := Vector3(c0.x * b.x, c0.y * b.x, b.y)
			var pa1 := Vector3(c1.x * a.x, c1.y * a.x, a.y)
			var pb1 := Vector3(c1.x * b.x, c1.y * b.x, b.y)
			var n0 := Vector3(c0.x * n2.x, c0.y * n2.x, n2.y)
			var n1 := Vector3(c1.x * n2.x, c1.y * n2.x, n2.y)
			var u0 := float(s) / segments
			var u1 := float(s + 1) / segments
			var tri := [[pa0, n0, Vector2(u0, a.x / uv_r)], [pb0, n0, Vector2(u0, b.x / uv_r)], [pb1, n1, Vector2(u1, b.x / uv_r)],
				[pa0, n0, Vector2(u0, a.x / uv_r)], [pb1, n1, Vector2(u1, b.x / uv_r)], [pa1, n1, Vector2(u1, a.x / uv_r)]]
			for v in tri:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
	st.generate_tangents()
	return st.commit()


## A flat-topped ring with bevelled edges: inner radius ri, outer ro, thickness h, bevel b.
static func ring(ri: float, ro: float, h: float, b: float, segments := 128) -> ArrayMesh:
	var p := PackedVector2Array([
		Vector2(ri, -h * 0.4), Vector2(ri, h - b), Vector2(ri + b, h),
		Vector2(ro - b, h), Vector2(ro, h - b), Vector2(ro, -h * 0.4)])
	# profile must run so the segment normals point out of the solid: walk outer→top→inner
	p.reverse()
	return lathe(p, segments, ro)


## Cut gem outline with `sides` (24 = round brilliant). Table on top (+Z), pavilion below.
## `stretch` elongates along Y (marquise / rhombus cuts). Flat-shaded facets catch the light.
static func gem(sides: int, radius: float, crown := 0.45, pavilion := 0.75, table := 0.55, stretch := 1.0, rot := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var girdle: Array[Vector3] = []
	var top: Array[Vector3] = []
	for i in sides:
		var a := rot + TAU * i / sides + PI / 2.0
		var v := Vector2(cos(a), sin(a) * stretch)
		girdle.append(Vector3(v.x * radius, v.y * radius, 0.0))
		top.append(Vector3(v.x * radius * table, v.y * radius * table, radius * crown))
	var tc := Vector3(0, 0, radius * crown)
	var culet := Vector3(0, 0, -radius * pavilion)
	for i in sides:
		var j := (i + 1) % sides
		# table
		st.add_vertex(tc); st.add_vertex(top[j]); st.add_vertex(top[i])
		# crown facets (two triangles: star facet look)
		var mid := (girdle[i] + girdle[j]) * 0.5 * 1.0 + Vector3(0, 0, radius * crown * 0.25)
		st.add_vertex(top[i]); st.add_vertex(top[j]); st.add_vertex(mid)
		st.add_vertex(top[i]); st.add_vertex(mid); st.add_vertex(girdle[i])
		st.add_vertex(top[j]); st.add_vertex(girdle[j]); st.add_vertex(mid)
		st.add_vertex(mid); st.add_vertex(girdle[j]); st.add_vertex(girdle[i])
		# pavilion
		st.add_vertex(girdle[i]); st.add_vertex(girdle[j]); st.add_vertex(culet)
	st.generate_normals()
	return st.commit()


## Hex bolt head with a washer, for blocked slots.
static func bolt(radius: float) -> ArrayMesh:
	var p := PackedVector2Array([
		Vector2(0.001, radius * 0.62), Vector2(radius * 0.55, radius * 0.62), Vector2(radius * 0.7, radius * 0.5),
		Vector2(radius * 0.7, radius * 0.18), Vector2(radius * 1.05, radius * 0.18), Vector2(radius * 1.1, 0.0)])
	p.reverse()
	return lathe(p, 6, radius)


## A W x H plane (XY, facing +Z) with a round hole of radius r at the centre. UVs are planar
## (metres / uv_size) so wood or stone textures keep their scale.
static func plane_with_hole(w: float, h: float, r: float, segments := 96, uv_size := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, 1))
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for i in segments:
		var a := TAU * i / segments
		var d := Vector2(cos(a), sin(a))
		inner.append(Vector3(d.x * r, d.y * r, 0))
		# where the ray from the centre leaves the rectangle
		var tx := (w * 0.5) / absf(d.x) if absf(d.x) > 1e-5 else 1e9
		var ty := (h * 0.5) / absf(d.y) if absf(d.y) > 1e-5 else 1e9
		var t := minf(tx, ty)
		outer.append(Vector3(d.x * t, d.y * t, 0))
	# rectangle corners need their own fans so the outline stays square
	for i in segments:
		var j := (i + 1) % segments
		for v in [inner[i], outer[j], outer[i], inner[i], inner[j], outer[j]]:
			st.set_uv(Vector2(v.x, -v.y) / uv_size)
			st.add_vertex(v)
	var corners := [Vector3(w / 2, h / 2, 0), Vector3(-w / 2, h / 2, 0), Vector3(-w / 2, -h / 2, 0), Vector3(w / 2, -h / 2, 0)]
	for c in corners:
		# find the two outer points around this corner and fill the gap with the corner
		var best := 0
		var ang := atan2(c.y, c.x)
		for i in segments:
			if TAU * i / segments <= posmod(ang, TAU):
				best = i
		var i0: Vector3 = outer[best]
		var i1: Vector3 = outer[(best + 1) % segments]
		for v in [i0, i1, c]:
			st.set_uv(Vector2(v.x, -v.y) / uv_size)
			st.add_vertex(v)
	st.generate_tangents()
	return st.commit()
