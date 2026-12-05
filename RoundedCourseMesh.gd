extends RefCounted
## Broad footprint curves for scenery. A named catch keeps its own collider.

static func rounded_rect(size: Vector2, radius: float) -> PackedVector2Array:
	var half := size * 0.5
	var r := minf(radius, minf(half.x, half.y) - 0.01)
	var outline := PackedVector2Array()
	for corner in 4:
		var angle := float(corner) * PI * 0.5
		var mid := Vector2.from_angle(angle + PI * 0.25)
		var center := Vector2(signf(mid.x) * (half.x-r), signf(mid.y) * (half.y-r))
		for j in 9:
			outline.append(center + Vector2.from_angle(angle + float(j) * PI / 16.0) * r)
	return outline

static func sample_line(knots: PackedVector3Array, subdivisions: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in range(knots.size() - 1):
		var a := knots[i]
		var b := knots[i + 1]
		var previous := knots[maxi(0, i - 1)]
		var following := knots[mini(knots.size() - 1, i + 2)]
		for j in subdivisions:
			var t := float(j) / subdivisions
			var p := a.cubic_interpolate(b, previous, following, t)
			# Station depth stays monotonic even when authored stations are uneven.
			p.z = lerpf(a.z, b.z, t)
			points.append(p)
	points.append(knots[-1])
	return points

static func prism(size: Vector3, radius: float) -> ArrayMesh:
	return extrude(rounded_rect(Vector2(size.x, size.z), radius), size.y)

static func extrude(outline: PackedVector2Array, height: float) -> ArrayMesh:
	# Godot front faces are clockwise. Keep the cap flat and the rim smooth.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP * height * 0.5
	for i in outline.size():
		var j := (i + 1) % outline.size()
		var a := Vector3(outline[i].x, 0, outline[i].y)
		var b := Vector3(outline[j].x, 0, outline[j].y)
		var prev := Vector3(outline[i-1].x, 0, outline[i-1].y)
		var next := Vector3(outline[(j+1)%outline.size()].x, 0, outline[(j+1)%outline.size()].y)
		var edge := (a-b).cross(Vector3.UP).normalized()
		var na := (edge + (prev-a).cross(Vector3.UP).normalized()).normalized()
		var nb := (edge + (b-next).cross(Vector3.UP).normalized()).normalized()
		face(st, a-up,b-up,b+up, na,nb,nb)
		face(st, a-up,b+up,a+up, na,nb,na)
		face(st, up,a+up,b+up, Vector3.UP,Vector3.UP,Vector3.UP)
		face(st, -up,b-up,a-up, Vector3.DOWN,Vector3.DOWN,Vector3.DOWN)
	return st.commit()

static func face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3):
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)

static func place(parent: Node3D, pos: Vector3, mesh: Mesh, paint: Material, label: String) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = paint
	instance.set_meta("solid_fixture", true)
	parent.add_child(instance, true)
	instance.position = pos
	return instance
