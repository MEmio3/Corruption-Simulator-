extends SceneTree

func _init():
	var parts := [
		"C4_CivicPediment", "C4_HearingDais", "C4_Gavel", "C4_PublicBench",
		"C4_ComplaintBox", "C4Sign_Bangla", "C4_CauseListBoard",
		"M4_PrisonGrille", "M4_CellDoor", "M4_VIPBench", "M4_GarageShutter",
		"M4_Scooter", "M4_AuditBoard", "M4_VIPPlaque", "M4_BeaconLamp", "M4Sign_Bangla"
	]
	var normal_hits := 0
	for pname in parts:
		var ppath := "res://Parts/%s.gltf" % pname
		var scene: PackedScene = load(ppath)
		if scene == null:
			push_error("FAILED_LOAD_PART: " + ppath); quit(1); return
		var inst := scene.instantiate()
		var meshes := 0; var tris := 0; var has_norm := false
		for n in _walk(inst):
			if n is MeshInstance3D and n.mesh != null:
				meshes += 1
				for si in range(n.mesh.get_surface_count()):
					var arrs: Array = n.mesh.surface_get_arrays(si)
					var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
					var norms: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
					var uvs: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV]
					var idxs: PackedInt32Array = arrs[Mesh.ARRAY_INDEX]
					if verts.is_empty() or norms.is_empty() or uvs.is_empty():
						push_error("MISSING_BUFFERS in " + pname); quit(1); return
					tris += idxs.size() / 3
					var m: Material = n.mesh.surface_get_material(si)
					if m is StandardMaterial3D and m.normal_enabled and m.normal_texture != null:
						has_norm = true
		if has_norm: normal_hits += 1
		print("PART_OK: %s | meshes=%d | tris=%d | normal_map=%s" % [pname, meshes, tris, str(has_norm)])
		inst.free()

	# Verify C4_HearingHall.gltf
	var c4_s: PackedScene = load("res://Buildings/C4_HearingHall.gltf")
	if c4_s == null: push_error("FAILED_LOAD_C4"); quit(1); return
	var c4_i := c4_s.instantiate()
	var c4_cols := 0; var c4_nodes := {}; var c4_anims: PackedStringArray = []
	for n in _walk(c4_i):
		c4_nodes[n.name] = true
		if n is StaticBody3D or n is CollisionShape3D: c4_cols += 1
		if n is AnimationPlayer: c4_anims = n.get_animation_list()
	print("C4_NODES_OK:", c4_nodes.has("C4_Gavel"), c4_nodes.has("Door_HingeLeft_West"), c4_nodes.has("Door_HingeLeft_East"))
	print("C4_COLLISION_NODES:", c4_cols, "ANIMS:", c4_anims)
	if c4_cols == 0 or not c4_anims.has("Gavel_Strike") or not c4_anims.has("Open_West") or not c4_anims.has("Open_East"):
		push_error("C4_CHECK_FAILED"); quit(1); return
	c4_i.free()

	# Verify M4_AuditVIP.gltf
	var m4_s: PackedScene = load("res://Buildings/M4_AuditVIP.gltf")
	if m4_s == null: push_error("FAILED_LOAD_M4"); quit(1); return
	var m4_i := m4_s.instantiate()
	var m4_cols := 0; var m4_nodes := {}; var m4_anims: PackedStringArray = []
	for n in _walk(m4_i):
		m4_nodes[n.name] = true
		if n is StaticBody3D or n is CollisionShape3D: m4_cols += 1
		if n is AnimationPlayer: m4_anims = n.get_animation_list()
	print("M4_NODES_OK:", m4_nodes.has("M4_GarageShutter"), m4_nodes.has("M4_CellDoor"), m4_nodes.has("M4_Scooter"), m4_nodes.has("M4_VIPPhoneHandset"))
	print("M4_COLLISION_NODES:", m4_cols, "ANIMS:", m4_anims)
	if m4_cols == 0 or not m4_anims.has("Shutter_Open") or not m4_anims.has("Cell_Open") or not m4_anims.has("Open_Front") or not m4_anims.has("Handset_Ring"):
		push_error("M4_CHECK_FAILED"); quit(1); return
	m4_i.free()

	print("NORMAL_MAPPED_PARTS:", normal_hits, "/", parts.size())
	print("GODOT_C4M4_IMPORT_PASS")
	quit(0)

func _walk(root: Node) -> Array:
	var out := [root]
	for c in root.get_children():
		out.append_array(_walk(c))
	return out
