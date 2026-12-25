extends SceneTree
# Convierte las mallas crudas de tools/*.py en recursos ArrayMesh.
func _init() -> void:
	var src := "/tmp/gomazo_bin/"; var n := 0
	for f in DirAccess.get_files_at(src):
		var fh := FileAccess.open(src + f, FileAccess.READ)
		var h: Dictionary = JSON.parse_string(fh.get_buffer(fh.get_32()).get_string_from_utf8())
		var nv: int = h.verts; var ni: int = h.idx
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		var v3 := func(c: int) -> PackedVector3Array:
			var fl := fh.get_buffer(c * 12).to_float32_array(); var o := PackedVector3Array(); o.resize(c)
			for i in c: o[i] = Vector3(fl[i * 3], fl[i * 3 + 1], fl[i * 3 + 2])
			return o
		arr[Mesh.ARRAY_VERTEX] = v3.call(nv); arr[Mesh.ARRAY_NORMAL] = v3.call(nv)
		var cf := fh.get_buffer(nv * 16).to_float32_array(); var col := PackedColorArray(); col.resize(nv)
		for i in nv: col[i] = Color(cf[i * 4], cf[i * 4 + 1], cf[i * 4 + 2], cf[i * 4 + 3])
		arr[Mesh.ARRAY_COLOR] = col
		var uf := fh.get_buffer(nv * 8).to_float32_array(); var uv := PackedVector2Array(); uv.resize(nv)
		for i in nv: uv[i] = Vector2(uf[i * 2], uf[i * 2 + 1])
		arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = fh.get_buffer(ni * 4).to_int32_array()
		if h.skin: arr[Mesh.ARRAY_BONES] = fh.get_buffer(nv * 16).to_int32_array(); arr[Mesh.ARRAY_WEIGHTS] = fh.get_buffer(nv * 16).to_float32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); m.resource_name = f.get_basename()
		ResourceSaver.save(m, "res://models/%s.res" % f.get_basename(), ResourceSaver.FLAG_COMPRESS); n += 1
	print("mallas: ", n); quit()
