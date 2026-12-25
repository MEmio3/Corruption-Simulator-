extends SceneTree

func _init():
	var parts := [
		"HalfWall_Purple_2m", "Panel_Purple_2m", "Hotline_RoofLamp",
		"Hotline_PhoneBox", "Hotline_Handset", "Hotline_HookSwitch",
		"HotlineSign_Bangla", "Hotline_EmblemPlaque",
		"ScrapScale_Frame", "ScrapScale_Beam", "ScrapScale_Pan",
		"ScrapPipe_Pile", "ScrapChute", "ScrapSign_Bangla"
	]
	var normal_hits := 0
	for pname in parts:
		var ppath := "res://Parts/%s.gltf" % pname
		var scene: PackedScene = load(ppath)
		if scene == null:
			push_error("FAILED_LOAD_PART: " + ppath)
			quit(1); return
		var inst := scene.instantiate()
		var meshes := 0
		var tris := 0
		var has_norm_tex := false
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
						push_error("MISSING_BUFFERS in " + pname)
						quit(1); return
					tris += idxs.size() / 3
					var m: Material = n.mesh.surface_get_material(si)
					if m is StandardMaterial3D and m.normal_enabled and m.normal_texture != null:
						has_norm_tex = true
		if has_norm_tex:
			normal_hits += 1
		print("PART_OK: %s | meshes=%d | tris=%d | normal_map=%s" % [pname, meshes, tris, str(has_norm_tex)])
		inst.free()

	# Verify P_Hotline.gltf (collision + Handset + RingerHammer + RoofLamp + BOTH clips!)
	var p_scene: PackedScene = load("res://Buildings/P_Hotline.gltf")
	if p_scene == null:
		push_error("FAILED_LOAD_P_HOTLINE"); quit(1); return
	var p_inst := p_scene.instantiate()
	var p_cols := 0
	var p_nodes := {}
	var p_anims: PackedStringArray = []
	for n in _walk(p_inst):
		p_nodes[n.name] = true
		if n is StaticBody3D or n is CollisionShape3D:
			p_cols += 1
		if n is AnimationPlayer:
			p_anims = n.get_animation_list()
	print("P_HOTLINE_NODES_OK:", p_nodes.has("Hotline_Handset"), p_nodes.has("Hotline_HookSwitch"), p_nodes.has("Hotline_RoofLamp"))
	print("P_HOTLINE_COLLISION_NODES:", p_cols)
	print("P_HOTLINE_ANIMS:", p_anims)
	if p_cols == 0 or not p_anims.has("Handset_Ring") or not p_anims.has("Handset_Pickup"):
		push_error("P_HOTLINE_CHECK_FAILED"); quit(1); return
	p_inst.free()

	# Verify S_ScrapYard.gltf (collision + Scale Beam/Pans + Rear Door + BOTH clips!)
	var s_scene: PackedScene = load("res://Buildings/S_ScrapYard.gltf")
	if s_scene == null:
		push_error("FAILED_LOAD_S_SCRAPYARD"); quit(1); return
	var s_inst := s_scene.instantiate()
	var s_cols := 0
	var s_nodes := {}
	var s_anims: PackedStringArray = []
	for n in _walk(s_inst):
		s_nodes[n.name] = true
		if n is StaticBody3D or n is CollisionShape3D:
			s_cols += 1
		if n is AnimationPlayer:
			s_anims = n.get_animation_list()
	print("S_SCRAPYARD_NODES_OK:", s_nodes.has("ScrapScale_Beam"), s_nodes.has("ScrapScale_Pan_L"), s_nodes.has("ScrapScale_Pan_R"), s_nodes.has("Door_HingeLeft_Rear"))
	print("S_SCRAPYARD_COLLISION_NODES:", s_cols)
	print("S_SCRAPYARD_ANIMS:", s_anims)
	if s_cols == 0 or not s_anims.has("Scale_Weigh") or not s_anims.has("Open_Rear"):
		push_error("S_SCRAPYARD_CHECK_FAILED"); quit(1); return
	s_inst.free()

	print("NORMAL_MAPPED_PARTS:", normal_hits, "/", parts.size())
	print("GODOT_PS_IMPORT_PASS")
	quit(0)

func _walk(root: Node) -> Array:
	var out := [root]
	for c in root.get_children():
		out.append_array(_walk(c))
	return out
