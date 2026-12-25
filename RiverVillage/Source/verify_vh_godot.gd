extends SceneTree

func _init():
	var parts := [
		"M4_Scooter",
		"Vault_SafeBody", "Vault_SafeWheel", "Vault_CashFlap", "Vault_ExitPortal",
		"VaultSign_Bangla", "Vault_Plate_V1", "Vault_Plate_V2", "Vault_Plate_V3", "Vault_Plate_V4"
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

	# 1) Verify updated M4_AuditVIP.gltf with real Vespa
	var m4_s: PackedScene = load("res://Buildings/M4_AuditVIP.gltf")
	if m4_s == null: push_error("FAILED_LOAD_M4"); quit(1); return
	var m4_i := m4_s.instantiate()
	var m4_cols := 0; var m4_nodes := {}; var m4_anims: PackedStringArray = []
	for n in _walk(m4_i):
		m4_nodes[n.name] = true
		if n is StaticBody3D or n is CollisionShape3D: m4_cols += 1
		if n is AnimationPlayer: m4_anims = n.get_animation_list()
	print("M4_OK:", m4_nodes.has("M4_Scooter"), "cols=", m4_cols, "anims=", m4_anims)
	if m4_cols == 0 or not m4_nodes.has("M4_Scooter") or not m4_anims.has("Shutter_Open") or not m4_anims.has("Cell_Open") or not m4_anims.has("Open_Front") or not m4_anims.has("Handset_Ring"):
		push_error("M4_CHECK_FAILED"); quit(1); return
	m4_i.free()

	# 2) Verify V1_TeamVault.gltf
	var v1_s: PackedScene = load("res://Buildings/V1_TeamVault.gltf")
	if v1_s == null: push_error("FAILED_LOAD_V1"); quit(1); return
	var v1_i := v1_s.instantiate()
	var v1_cols := 0; var v1_nodes := {}; var v1_anims: PackedStringArray = []
	for n in _walk(v1_i):
		v1_nodes[n.name] = true
		if n is StaticBody3D or n is CollisionShape3D: v1_cols += 1
		if n is AnimationPlayer: v1_anims = n.get_animation_list()
	print("V1_OK:", v1_nodes.has("Vault_SafeWheel"), v1_nodes.has("Vault_CashFlap"), v1_nodes.has("Door_HingeLeft_Exit"), "cols=", v1_cols, "anims=", v1_anims)
	if v1_cols == 0 or not v1_anims.has("Vault_Unlock") or not v1_anims.has("Cash_Deposit") or not v1_anims.has("Open_Exit"):
		push_error("V1_CHECK_FAILED"); quit(1); return
	v1_i.free()

	# 3) Verify H6_Chalk, H7_Ochre, H8_Mist safe houses
	for hname in ["H6_Chalk", "H7_Ochre", "H8_Mist"]:
		var hs: PackedScene = load("res://Buildings/%s.gltf" % hname)
		if hs == null: push_error("FAILED_LOAD_" + hname); quit(1); return
		var hi := hs.instantiate()
		var hcols := 0; var hanims: PackedStringArray = []
		for n in _walk(hi):
			if n is StaticBody3D or n is CollisionShape3D: hcols += 1
			if n is AnimationPlayer: hanims = n.get_animation_list()
		print("HOUSE_OK: %s | cols=%d | anims=%s" % [hname, hcols, str(hanims)])
		if hcols == 0 or not hanims.has("Open_Front"):
			push_error("HOUSE_CHECK_FAILED: " + hname); quit(1); return
		hi.free()

	print("NORMAL_MAPPED_PARTS:", normal_hits, "/", parts.size())
	print("GODOT_VH_IMPORT_PASS")
	quit(0)

func _walk(root: Node) -> Array:
	var out := [root]
	for c in root.get_children():
		out.append_array(_walk(c))
	return out
