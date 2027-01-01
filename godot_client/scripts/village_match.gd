# File: godot_client/scripts/village_match.gd
# Five-player village session. Flask commits outcomes. ENet distributes
# committed snapshots between the two-second reconciliation requests.
extends Node3D

const Actors = preload("res://scripts/village_match_actors.gd")
const Construction = preload("res://scripts/village_match_construction.gd")
const Hud = preload("res://scripts/village_match_hud.gd")
const CAMERA_RANGE : float = 20.0
const SNITCH_RANGE : float = 15.0
const TASER_RANGE : float = 11.0
const PISTOL_RANGE : float = 35.0
const RISK : Array[String] = ["magnet", "cash", "voucher", "bamboo"]

var actors : Actors = Actors.new()
var works : Construction = Construction.new()
var hud : Hud = Hud.new()
var sync : Node
var api : BackendApiClient
var player : CharacterBody3D
var ferry : VillageFerrySystem
var poll_timer : Timer = Timer.new()
var locations : Dictionary
var seats : Dictionary = {}
var roles : Dictionary = {}
var me : Dictionary = {}
var live : Dictionary = {}
var cycle : Dictionary = {}
var local_id : int
var clock_offset : float = 0.0
var current_time : float = 0.0
var last_event : int = 0
var last_state : float = 0.0
var pending_input : bool = false
var polling : bool = false
var ready_sent : bool = false
var grant_shown : bool = false
var road_grant_shown : bool = false
var audit_shown : bool = false
var road_audit_shown : bool = false
var camera_up : bool = false
var magnet_pressed : bool = false
var want_release : bool = false
var chanda_holding : bool = false
var chanda_started_at : float = 0.0
var chanda_finish_sent : bool = false
const CHANDA_HOLD_DURATION : float = 3.5
var relief_holding : bool = false
var relief_started_at : float = 0.0
var relief_finish_sent : bool = false
const RELIEF_HOLD_DURATION : float = 4.0
var escape_id : int = -1
var interaction : String = ""
var proof_photo : Image
var refresh_in : float = 0
var exit_requested : bool = false
var next_fire : float = 0.0
var last_warrant : int = -1
var announced_warrants : Dictionary = {}
var demo_mode_active : bool = false
var demo_script_elapsed : float = 0.0
var demo_skim_sent : bool = false
var demo_road_skim_sent : bool = false
var demo_chanda_refresh_timer : float = 0.0
var demo_relief_refresh_timer : float = 0.0
var demo_script_busy : bool = false


func setup(controller : Node):
	sync = controller
	api = controller.api_client_reference
	local_id = api.current_user_id
	player = controller.local_player_controller
	var gs_chk : Node = get_node_or_null("/root/GameSession")
	demo_mode_active = (gs_chk != null and bool(gs_chk.get("is_demo_showcase_session")))
	ferry = controller.get_parent().get_node("VillageFerrySystem")
	player.match_controls = true
	player.movement_locked = true
	locations = JSON.parse_string(FileAccess.get_file_as_string("res://data/village_match_locations.json"))
	add_child(works)
	works.prepare(controller.get_parent())
	add_child(actors)
	actors.prepare(controller, local_id, controller.map_role_name_to_model_key(api.current_role_name), locations)
	var layer : CanvasLayer = CanvasLayer.new()
	layer.layer = 18
	add_child(layer)
	layer.add_child(hud)
	hud.eye = player.fp_camera
	hud.action_selected.connect(phone_action)
	add_child(poll_timer)
	poll_timer.wait_time = 2
	poll_timer.timeout.connect(reconcile)
	apply_snapshot(api.latest_match_state, true)
	# The first GPU frame may compile the entire village. Start the HTTP
	# readiness handshake only after this client can actually display input.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	poll_timer.start()
	send_ready()


func send_ready():
	if not ready_sent and not pending_input and not hud.finished:
		await perform("VILLAGE_READY")


func reconcile():
	if polling or hud.finished:
		return
	polling = true
	var state : Dictionary = await api.fetch_live_match_state()
	polling = false
	if not is_inside_tree():
		return
	if state.get("ok", false) and state.has("village"):
		apply_snapshot(state)
		if float(live.start) > 0:
			ready_sent = true
		elif not ready_sent:
			send_ready()
	else:
		hud.toast("Reconnecting to village…")


# Reliable delivery carries the server result, never a second money mutation.
@rpc("any_peer", "call_remote", "reliable", 1)
func receive_result(state : Dictionary):
	if not state.has("cycle") or int(state.cycle.get("match_id", -1)) != api.current_match_id:
		return
	apply_snapshot(state)


func publish(state : Dictionary):
	apply_snapshot(state)
	if sync.network_connected() and multiplayer.get_peers().size() > 0:
		receive_result.rpc(state)


func apply_snapshot(state : Dictionary, initial : bool = false):
	if not state.has("village") or float(state.village.now) < last_state or hud.finished:
		return
	last_state = float(state.village.now)
	clock_offset = last_state - Time.get_ticks_msec() * 0.001
	current_time = last_state
	live = state.village
	cycle = state.cycle
	for entry in state.players:
		var uid : int = int(entry.user_id)
		seats[uid] = entry
		roles[str(entry.role)] = uid
	if not seats.has(local_id) or roles.size() != 5:
		return
	me = seats[local_id]
	api.latest_match_state = state
	api.current_round_number = int(cycle.round_no)
	hud.me = me
	hud.seats = seats
	hud.live = live
	hud.cycle = cycle
	works.sync_progress(int(live.completed), current_time - float(live.built_at), str(live.get("road_grant", "")) != "")
	works.set_builder_beacon_state(
		me.role == "Builder",
		str(me.get("item", "")) in ["bamboo", "steel", "credit"],
		str(live.get("grant", "")) != "",
		str(live.get("road_grant", "")) != ""
	)
	actors.show_supplies(live.pickups, seats[roles.Builder])
	for event in live.events:
		if int(event.id) <= last_event:
			continue
		last_event = int(event.id)
		if not initial:
			present(event)
	for uid in seats:
		var seat : Dictionary = seats[uid]
		if float(seat.jail) > current_time and float(seat.escape) == 0 and not actors.in_cell.has(uid):
			actors.arrest(uid, seat, current_time - 1.3, current_time)
	if cycle.status == "FINISHED":
		hud.finished = true
		hud.grant_modal_open = false
		hud.audit_modal_open = false
		poll_timer.stop()
		set_phone(false)
		player.movement_locked = true
		player.crosshair_dot.hide()
		player.is_mouse_captured = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.phone_menu("", "", [["LEAVE", "Return to menu", "leave"]])
		hud.queue_redraw()
		return
	if me.role == "Chairman" and float(live.start) > 0:
		if live.grant == "" and not grant_shown:
			grant_shown = true
			set_grant_modal(true, 1)
		elif live.grant != "" and hud.grant_modal_open and hud.grant_stage == 1:
			set_grant_modal(false)
		elif int(live.completed) >= 5 and float(live.get("road_grant_start", 0.0)) > 0:
			var rg : String = str(live.get("road_grant", ""))
			if rg == "" and not road_grant_shown:
				road_grant_shown = true
				set_grant_modal(true, 2)
			elif rg != "" and hud.grant_modal_open and hud.grant_stage == 2:
				set_grant_modal(false)
	elif me.role == "Builder":
		if str(live.get("grant", "")) != "":
			var a_status : String = str(live.get("audit_status", ""))
			var a_dead : float = float(live.get("audit_deadline", 0.0))
			if a_status == "" and current_time < a_dead and not audit_shown:
				audit_shown = true
				set_audit_modal(true, 1)
			elif (a_status != "" or current_time >= a_dead) and hud.audit_modal_open and hud.grant_stage == 1:
				set_audit_modal(false)
		if str(live.get("road_grant", "")) != "":
			var ra_status : String = str(live.get("road_audit_status", ""))
			var ra_dead : float = float(live.get("road_audit_deadline", 0.0))
			if ra_status == "" and current_time < ra_dead and not road_audit_shown:
				road_audit_shown = true
				set_audit_modal(true, 2)
			elif (ra_status != "" or current_time >= ra_dead) and hud.audit_modal_open and hud.grant_stage == 2:
				set_audit_modal(false)
	if me.item == "magnet" and not magnet_pressed:
		want_release = true
	if me.role == "Police" and chanda_holding and me.item != "cash":
		chanda_holding = false
		chanda_finish_sent = false
		hud.chanda_hold_ratio = 0.0
	if me.role == "Chairman" and relief_holding and me.item != "voucher":
		relief_holding = false
		relief_finish_sent = false
		hud.chanda_hold_ratio = 0.0
	refresh_in = 0


func present(event : Dictionary):
	var actor_id : int = int(event.actor)
	var target_id : int = int(event.target)
	var age : float = current_time - float(event.at)
	var amount : int = int(event.amount)
	var kind : String = event.kind
	match kind:
		"REPORTER_PHOTO_BUST":
			actors.show_evidence(target_id, event.item, float(event.at) + 3, current_time)
			var photo_target_role : String = str(seats[target_id].role)
			var photo_warrant_sec : int = 55 if photo_target_role == "Chairman" else 45
			var photo_queued : bool = (photo_target_role != "Police" and float(seats[target_id].get("warrant_notify_at", 0.0)) > current_time + 0.5)
			if photo_target_role == "Police":
				actors.arrest(target_id, seats[target_id], float(event.at), current_time)
				set_phone_if_local(target_id)
				if target_id == local_id:
					hud.toast("CAUGHT TAKING চাঁদা!  ·  Sent straight to Jail (20s)!  ·  -1,500 BDT", 3.8)
				elif actor_id == local_id:
					hud.toast("Corrupt Police Busted!  ·  Sent straight to B22B Jail (20s)!  ·  +2,000 BDT", 3.8)
				else:
					hud.toast("Corrupt Police Busted!  ·  Sent straight to B22B Jail!", 3.5)
			elif target_id == local_id:
				if photo_queued:
					hud.toast("Caught on camera!  ·  %ds Warrant queued until Police exits Jail!" % photo_warrant_sec, 3.8)
				else:
					hud.toast("Caught on camera  ·  Item seized  ·  %ds Police Bounty!" % photo_warrant_sec, 3.4)
			elif me.role == "Police":
				if photo_queued:
					hud.toast("WARRANT QUEUED  ·  %s waits until you exit Lockup!" % str(seats[target_id].display_name), 3.6)
				else:
					last_warrant = target_id
					hud.toast("ACTIVE CALL  ·  " + str(seats[target_id].display_name) + " (ঘুষ & চাঁদা paused)", 3.5)
			elif actor_id == local_id:
				if photo_queued:
					hud.toast("+30 exposure  ·  +2,000 BDT  ·  %ds Warrant QUEUED for Police release!" % photo_warrant_sec, 3.8)
				else:
					hud.toast("+30 exposure  ·  +2,000 BDT  ·  %ds Police Bounty!" % photo_warrant_sec, 3.4)
		"PLAYER_SNITCH_BUST":
			actors.show_evidence(target_id, event.item, float(event.at) + 3, current_time)
			var snitch_target_role : String = str(seats[target_id].role)
			var snitch_warrant_sec : int = 55 if snitch_target_role == "Chairman" else 45
			var snitch_queued : bool = (snitch_target_role != "Police" and float(seats[target_id].get("warrant_notify_at", 0.0)) > current_time + 0.5)
			if snitch_target_role == "Police":
				actors.arrest(target_id, seats[target_id], float(event.at), current_time)
				set_phone_if_local(target_id)
				if target_id == local_id:
					hud.toast("CAUGHT TAKING চাঁদা!  ·  Sent straight to Jail (20s)!  ·  -1,500 BDT", 3.8)
				elif actor_id == local_id:
					hud.toast("Corrupt Police Busted!  ·  Sent straight to B22B Jail (20s)!  ·  +%d BDT" % amount, 3.8)
				else:
					hud.toast("Corrupt Police Busted!  ·  Sent straight to B22B Jail!", 3.5)
			elif target_id == local_id:
				if snitch_queued:
					hud.toast("SOMEONE SNITCHED ON YOU!  ·  %ds Warrant queued until Police exits Jail!" % snitch_warrant_sec, 3.8)
				else:
					hud.toast("SOMEONE SNITCHED ON YOU!  ·  Police alerted (%ds)!" % snitch_warrant_sec, 3.6)
			elif me.role == "Police":
				if snitch_queued:
					hud.toast("WARRANT QUEUED  ·  %s (%s) activates on your release!" % [str(seats[target_id].display_name), snitch_target_role], 3.8)
				else:
					last_warrant = target_id
					hud.toast("SNITCH TIP!  ·  %s (%s)  ·  %ds" % [str(seats[target_id].display_name), snitch_target_role, snitch_warrant_sec], 3.6)
			elif actor_id == local_id:
				if snitch_queued:
					hud.toast("Snitched!  ·  +%d BDT  ·  %ds Warrant QUEUED until Police exits Jail!" % [amount, snitch_warrant_sec], 3.8)
				else:
					hud.toast("Snitched!  ·  +%d BDT  ·  %ds Police Bounty on %s!" % [amount, snitch_warrant_sec, snitch_target_role], 3.8)
		"SNITCH_MISS":
			if local_id == actor_id:
				hud.toast("No contraband spotted  ·  15s phone camera cooldown", 2.8)
		"POLICE_TASER_ARREST", "POLICE_SHOOT_ARREST", "MISCONDUCT", "HEAT_ACC_JAIL":
			actors.arrest(target_id, seats[target_id], float(event.at), current_time)
			set_phone_if_local(target_id)
			if kind == "HEAT_ACC_JAIL":
				if actor_id == local_id:
					hud.toast("100 HEAT!  ·  ACC (দুদক) Raid! B22B Jail (20s)  ·  -%d BDT" % amount, 4.0)
				else:
					hud.toast("Police hit 100 Heat!  ·  ACC sent OC straight to B22B Jail!", 3.6)
			elif kind == "MISCONDUCT" and actor_id == local_id:
				hud.toast("Misconduct   ·   Fined %d BDT" % amount, 3)
			elif actor_id == local_id:
				if kind == "POLICE_TASER_ARREST":
					hud.toast("Arrest  ·  +2,500 BDT")
				else:
					hud.toast("Takedown  ·  +3,000 BDT")
			elif target_id == local_id and kind == "POLICE_TASER_ARREST":
				hud.toast("Arrested   ·   %d BDT seized" % amount)
		"HEAT_MAX_BOUNTY":
			var mw_role : String = str(seats[actor_id].role)
			var mw_sec : int = 55 if mw_role == "Chairman" else 45
			var mw_queued : bool = float(seats[actor_id].get("warrant_notify_at", 0.0)) > current_time + 0.5
			if actor_id == local_id:
				if mw_queued:
					hud.toast("100 HEAT · MOST WANTED! %ds Bounty queued for Police release!" % mw_sec, 4.0)
				else:
					hud.toast("100 HEAT · MOST WANTED! Police hunting you (%ds)!" % mw_sec, 4.0)
			elif me.role == "Police":
				if mw_queued:
					hud.toast("MOST WANTED QUEUED  ·  %s hit 100 Heat!" % str(seats[actor_id].display_name), 3.8)
				else:
					last_warrant = actor_id
					hud.toast("MOST WANTED (100 HEAT)!  ·  Hunt %s (%s) · %ds" % [str(seats[actor_id].display_name), mw_role, mw_sec], 4.0)
			else:
				hud.toast("%s hit 100 Heat!  ·  MOST WANTED Police Bounty!" % str(seats[actor_id].display_name), 3.6)
		"HEAT_BOUNTY_ESCAPED":
			if actor_id == local_id:
				hud.toast("Survived Most Wanted chase!  ·  Heat cooled to 70", 3.2)
		"FALSE_TASE":
			if age < 3:
				actors.stumble(actors.avatar(target_id))
			set_phone_if_local(target_id)
		"TASE_VILLAGER":
			if age < 3 and actors.npcs.has(event.get("npc", "")):
				actors.stumble(actors.npcs[event.npc])
			if actor_id == local_id:
				hud.toast("Innocent villager %d/2   ·   Third hit means jail" % int(me.warnings))
		"CUSTOMER_CAUGHT":
			actors.customer.play_flinch()
			if me.role == "Wholesaler":
				hud.toast("Customer saw the magnet   ·   +25 heat")
		"OFFER_BRIBE":
			if me.role == "Police":
				hud.toast("Bribe offered   ·   P to review")
		"JAIL_BRIBE":
			if local_id == actor_id:
				hud.toast("Gate unlocked   ·   Run")
				set_phone(false)
			elif local_id == target_id:
				hud.toast("Gate unlocked   ·   +%d BDT" % amount)
		"CELL_EXIT":
			if me.role == "Police" or actor_id == local_id:
				set_phone(false)
				next_fire = 0
		"VILLAGE_TAX":
			if local_id == actor_id:
				hud.toast("Village tax   +%d BDT" % amount)
		"GRANT_AUDIT_BUST", "ROAD_AUDIT_BUST":
			if local_id == actor_id:
				hud.toast("Audit succeeded! +%s BDT recovered" % hud._format_bdt(amount), 3.4)
			elif local_id == target_id:
				hud.toast("AUDITED! Skim clawed back  ·  45s Warrant!", 3.6)
			elif me.role == "Police":
				last_warrant = target_id
				hud.toast("Audit warrant  ·  Chairman  ·  B01 Plaza", 3.4)
		"GRANT_AUDIT_MISS", "ROAD_AUDIT_MISS":
			if local_id == actor_id:
				hud.toast("Audit cleared Chairman  ·  -%s BDT fine" % hud._format_bdt(amount), 3.2)
			elif local_id == target_id:
				hud.toast("Builder audit failed! Your cut is safe", 3.0)
		"BRIDGE_SEGMENT":
			if int(live.completed) == 5:
				hud.toast("Bridge Complete! Road Project starting...", 3.4)
			elif local_id == actor_id:
				hud.toast("+%d BDT" % amount)
		"ROAD_REPAIR", "FAKE_RELIEF_VOUCHER", "HONEST_WEIGH", "MAGNET_SCAM", "CHANDA":
			if local_id == actor_id:
				hud.toast("+%d BDT" % amount)
		"VAULT_LAUNDER", "STASH_BANK":
			if local_id == actor_id:
				hud.toast("%d BDT hidden in Safe Stash" % amount)
		"PHOTO_MISS":
			if local_id == actor_id:
				hud.toast("No evidence   ·   2s cooldown")


func set_phone_if_local(uid : int):
	if uid == local_id:
		set_phone(false)
		camera_up = false
		magnet_pressed = false
		chanda_holding = false
		chanda_finish_sent = false
		hud.chanda_hold_ratio = 0.0


static func coords(position : Vector3) -> Array:
	return [position.x, position.y, position.z]


# Route once through the shared API. Defer a rapid magnet release until its
# press has committed. A refused action still returns the current server state.
func perform(kind : String, target : int = -1, context : Dictionary = {}, ticket : Dictionary = {}):
	if pending_input or hud.finished or kind.is_empty():
		return
	pending_input = true
	var result : Dictionary
	if not context.has("position"):
		context.position = coords(player.global_position)
	match kind:
		"REPORTER_PHOTO_BUST", "PHOTO_MISS", "POLICE_TASER_ARREST", "TASE_VILLAGER", "TASER_MISS", "POLICE_SHOOT_ARREST", "PISTOL_MISS":
			result = await api.execute_arrest_or_bust(target, kind, context)
		"PLAYER_SNITCH_BUST", "SNITCH_MISS":
			result = await api.submit_snitch_warrant(target, 25.0, kind, context)
		"VAULT_LAUNDER", "STASH_BANK":
			result = await api.transfer_cash_to_stash_or_vault(kind, int(me.pocket_cash), context)
		"JAIL_BRIBE":
			result = await api.execute_inter_player_transfer(target, kind, int(seats[target].offer), 0, 0, context)
		_:
			var amt_arg : int = int(context.get("skim_pct", 0))
			result = await api.commit_corruption_action(kind, amt_arg, 0, target, context)
	if not is_inside_tree():
		return
	if result.get("ok", false):
		if kind == "VILLAGE_READY":
			ready_sent = true
		if kind == "FERRY_TICKET" and not ticket.is_empty():
			# The ferry deducts a local preview. Give it the pre-charge balance
			# and then replace the preview with the committed server wallet.
			for row in api.latest_match_state.players:
				if int(row.user_id) == local_id:
					row.pocket_cash = int(find_cash(result.players)) + 500
			ferry.buy_ferry_ticket_from_npc(ticket.ghat_id, ticket.npc_entry)
		publish(result)
		if kind == "REPORTER_PHOTO_BUST" and result.village.events[-1].kind == "REPORTER_PHOTO_BUST":
			hud.shutter()
			var notice : Dictionary = await api.submit_snitch_warrant(target)
			if notice.get("ok", false):
				publish(notice)
	else:
		if result.has("village"):
			apply_snapshot(result)
			hud.toast(str(result.message))
		else:
			hud.toast("Move unconfirmed   ·   Reconnecting")
	pending_input = false
	if kind == "CELL_EXIT":
		exit_requested = false
	if want_release:
		want_release = false
		if me.item == "magnet":
			perform("MAGNET_OFF")


func find_cash(players : Array) -> int:
	for row in players:
		if int(row.user_id) == local_id:
			return int(row.pocket_cash)
	return 0


# The phone owns the pointer only while open. It never pauses the other players.
func set_phone(open : bool):
	if open and (hud.grant_modal_open or hud.audit_modal_open):
		return
	hud.phone_open = open
	var free_mouse : bool = open or hud.grant_modal_open or hud.audit_modal_open
	player.capture_match_pointer(not free_mouse)
	if open:
		camera_up = false
	player.crosshair_dot.visible = not free_mouse
	refresh_in = 0
	if not free_mouse:
		hud.phone_menu("", "", [])


func set_grant_modal(open : bool, stage : int = 1):
	hud.grant_modal_open = open
	if open:
		hud.grant_stage = stage
		hud.phone_open = false
		hud.audit_modal_open = false
		camera_up = false
		hud.skim_pct = 20
	var free_mouse : bool = open or hud.phone_open or hud.audit_modal_open
	player.capture_match_pointer(not free_mouse)
	player.crosshair_dot.visible = not free_mouse
	refresh_in = 0
	if open:
		hud.phone_menu("ROAD GRANT" if stage == 2 else "BRIDGE GRANT", "", [
			["SEND_GRANT", "SEND & SKIM  [ENTER]", "lock"],
		])
	elif not free_mouse:
		hud.phone_menu("", "", [])


func set_audit_modal(open : bool, stage : int = 1):
	hud.audit_modal_open = open
	if open:
		hud.grant_stage = stage
		hud.phone_open = false
		hud.grant_modal_open = false
		camera_up = false
	var free_mouse : bool = open or hud.phone_open or hud.grant_modal_open
	player.capture_match_pointer(not free_mouse)
	player.crosshair_dot.visible = not free_mouse
	refresh_in = 0
	if open:
		hud.phone_menu("ROAD FUND" if stage == 2 else "BRIDGE FUND", "", [
			["ACCEPT_GRANT", "ACCEPT FUNDS  [1]", "check"],
			["AUDIT_GRANT", "REPORT SKIM!  [2]", "shield"],
		])
	elif not free_mouse:
		hud.phone_menu("", "", [])


func phone_action(action : String):
	if action == "LEAVE":
		sync.stop_multiplayer_session()
		get_node("/root/GameSession").return_to_main_menu()
		return
	if action == "FINISH_DEMO":
		if pending_input:
			return
		pending_input = true
		set_phone(false)
		var fin_reply : Dictionary = await api.finish_demo_showcase_match()
		pending_input = false
		if fin_reply.get("ok", false) == true:
			apply_snapshot(fin_reply)
		return
	if pending_input:
		return
	if action == "SEND_GRANT":
		var fair_k : String = "ROAD_FAIR_BUDGET" if hud.grant_stage == 2 else "FAIR_BUDGET"
		var skim_k : String = "ROAD_SKIM_GRANT" if hud.grant_stage == 2 else "SKIM_GRANT"
		if hud.skim_pct <= 0:
			perform(fair_k)
		else:
			perform(skim_k, -1, {"skim_pct": hud.skim_pct})
		set_grant_modal(false)
		return
	if action == "FAIR_BUDGET" or action == "SKIM_GRANT" or action == "ROAD_FAIR_BUDGET" or action == "ROAD_SKIM_GRANT":
		perform(action, -1, {"skim_pct": 0 if action.ends_with("FAIR_BUDGET") else hud.skim_pct})
		set_grant_modal(false)
		return
	if action == "ACCEPT_GRANT" or action == "AUDIT_GRANT":
		var resolved_a : String = action
		if hud.grant_stage == 2:
			resolved_a = "ROAD_ACCEPT_GRANT" if action == "ACCEPT_GRANT" else "ROAD_AUDIT_GRANT"
		perform(resolved_a)
		set_audit_modal(false)
		return
	if action == "OPEN_SNITCH_CAM":
		set_phone(false)
		camera_up = true
		refresh_in = 0
		return
	if action == "JAIL_BRIBE":
		for uid in seats:
			if int(seats[uid].offer) > 0:
				perform(action, uid)
				break
	elif action == "CLOSE":
		set_phone(false)
		return
	else:
		perform(action)
	set_phone(false)


func _input(event : InputEvent):
	if me.is_empty() or hud.finished:
		return
	var key : int = 0
	var mouse : int = 0
	if event is InputEventKey:
		if event.echo:
			return
		key = event.keycode
	elif event is InputEventMouseButton:
		mouse = event.button_index
	else:
		return
	if key in [KEY_V, KEY_TAB, KEY_M, KEY_H]:
		get_viewport().set_input_as_handled()
		return
	if hud.grant_modal_open:
		if event.is_pressed() and not pending_input:
			if key == KEY_LEFT or key == KEY_A:
				hud.adjust_skim_pct(-5)
				get_viewport().set_input_as_handled()
			elif key == KEY_RIGHT or key == KEY_D:
				hud.adjust_skim_pct(5)
				get_viewport().set_input_as_handled()
			elif key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE:
				phone_action("SEND_GRANT")
				get_viewport().set_input_as_handled()
		return
	if hud.audit_modal_open:
		if event.is_pressed() and not pending_input:
			if key == KEY_1 or key == KEY_KP_1:
				phone_action("ACCEPT_GRANT")
				get_viewport().set_input_as_handled()
			elif key == KEY_2 or key == KEY_KP_2:
				phone_action("AUDIT_GRANT")
				get_viewport().set_input_as_handled()
		return
	if event.is_pressed() and (key == KEY_P or (key == KEY_ESCAPE and hud.phone_open)):
		get_viewport().set_input_as_handled()
		if not actors.local_body.visible:
			set_phone(not hud.phone_open)
		return
	if not event.is_pressed() and key == KEY_E:
		if me.role == "Police" and chanda_holding:
			_cancel_chanda_hold()
		elif me.role == "Chairman" and relief_holding:
			_cancel_relief_hold()
		return
	if not event.is_pressed() and (key == KEY_F or mouse == MOUSE_BUTTON_RIGHT):
		if me.role == "Wholesaler" and magnet_pressed:
			magnet_pressed = false
			if pending_input:
				want_release = true
			elif me.item == "magnet":
				perform("MAGNET_OFF")
		if me.role == "Reporter" and mouse == MOUSE_BUTTON_RIGHT:
			camera_up = false
		return
	if hud.phone_open or locked() or player.is_riding_ferry_boat:
		if key == KEY_E or key == KEY_ESCAPE and hud.phone_open:
			get_viewport().set_input_as_handled()
		return
	if not event.is_pressed() or not player.is_mouse_captured:
		return
	if key == KEY_E:
		handle_interaction()
	elif key == KEY_ESCAPE and camera_up:
		camera_up = false
		refresh_in = 0
	elif key == KEY_Q and me.item != "":
		magnet_pressed = false
		perform("DROP_ITEM")
	elif me.role == "Wholesaler" and (key == KEY_F or mouse == MOUSE_BUTTON_RIGHT):
		if near(locations.scale) and not pending_input:
			magnet_pressed = true
			perform("MAGNET_ON")
	elif me.role == "Reporter" and (key == KEY_C or mouse == MOUSE_BUTTON_RIGHT):
		camera_up = not camera_up
		refresh_in = 0
	elif me.role != "Police" and me.role != "Reporter" and key == KEY_T:
		camera_up = not camera_up
		refresh_in = 0
	elif mouse == MOUSE_BUTTON_LEFT and (camera_up or me.role == "Police"):
		fire()
	else:
		return
	get_viewport().set_input_as_handled()


func _near_active_chanda_stall(radius : float = 2.65) -> bool:
	var idx : int = int(live.get("chanda_stall", -1))
	if idx < 0 or idx >= locations.stalls.size() or bool(live.get("crisis_active", false)):
		return false
	return near(locations.stalls[idx], radius)


func _cancel_chanda_hold():
	chanda_holding = false
	chanda_finish_sent = false
	hud.chanda_hold_ratio = 0.0
	if me.get("item", "") == "cash" and not pending_input:
		perform("CHANDA_CANCEL")


func _cancel_relief_hold():
	relief_holding = false
	relief_finish_sent = false
	hud.chanda_hold_ratio = 0.0
	if float(me.get("relief_start", 0.0)) > 0.0 and not pending_input:
		perform("RELIEF_CASH_CANCEL")


func handle_interaction():
	if pending_input:
		return
	var ticket : Dictionary = ferry.active_prompt_action
	if not ticket.is_empty():
		if ticket.type == "BUY_TICKET":
			var owned : bool = (ticket.ghat_id == "NORTH" and ferry.has_north_ghat_ticket) or (ticket.ghat_id == "SOUTH" and ferry.has_south_ghat_ticket)
			if not owned and int(me.pocket_cash) >= 500:
				perform("FERRY_TICKET", -1, {}, ticket.duplicate())
				return
		ferry._handle_interact_key_pressed()
		return
	update_objectives()
	if interaction == "CHANDA_HOLD":
		if not chanda_holding and _near_active_chanda_stall(2.65):
			chanda_holding = true
			chanda_started_at = current_time
			chanda_finish_sent = false
			perform("CHANDA_START")
		return
	if interaction == "RELIEF_HOLD":
		if not relief_holding and me.get("item", "") == "voucher" and near(locations.vault, 2.75):
			relief_holding = true
			relief_started_at = current_time
			relief_finish_sent = false
			perform("RELIEF_CASH_START")
		return
	if interaction != "":
		perform(interaction)
	elif not actors.villagers._active_interact_target.is_empty():
		actors.villagers.interact_with_target(actors.villagers._active_interact_target)


func fire():
	if pending_input or current_time < maxf(float(me.fire), next_fire):
		return
	var hit : Dictionary = actors.aim()
	var eye : Camera3D = player.fp_camera
	var ctx : Dictionary = {"position": coords(eye.global_position), "hit": coords(hit.end)}
	var target : int = int(hit.uid)
	if me.role == "Reporter":
		if target < 0 or hit.distance > CAMERA_RANGE or not seats[target].item in RISK:
			next_fire = current_time + 2
			perform("PHOTO_MISS", local_id, ctx)
			return
		# A single proof still stays in memory until the next successful shot.
		var photo : Image
		if DisplayServer.get_name() != "headless":
			photo = get_viewport().get_texture().get_image()
		ctx.zone = closest_landmark(actors.avatar(target).global_position)
		next_fire = current_time + 0.45
		await perform("REPORTER_PHOTO_BUST", target, ctx)
		if actors.evidence_until.has(target):
			proof_photo = photo
		return
	if camera_up and me.role != "Police":
		# Phone Snitch Camera for Builder, Wholesaler & Chairman (15m range, 45s cooldown!)
		if current_time < float(me.get("snitch_cd", 0.0)):
			hud.toast("Phone camera recharging  ·  %ds" % ceili(float(me.get("snitch_cd", 0.0)) - current_time))
			return
		if target < 0 or target == local_id or hit.distance > SNITCH_RANGE or not seats[target].item in RISK:
			next_fire = current_time + 1.0
			camera_up = false
			perform("SNITCH_MISS", local_id, ctx)
			return
		ctx.zone = closest_landmark(actors.avatar(target).global_position)
		next_fire = current_time + 1.0
		camera_up = false
		hud.shutter()
		await perform("PLAYER_SNITCH_BUST", target, ctx)
		return
	if escape_id > 0 and float(seats[escape_id].escape) > current_time:
		next_fire = current_time + 0.36
		if target == escape_id and hit.distance <= PISTOL_RANGE:
			perform("POLICE_SHOOT_ARREST", target, ctx)
		else:
			perform("PISTOL_MISS", local_id, ctx)
		return
	next_fire = current_time + 2.5
	actors.spark(eye.global_position.direction_to(hit.end) * minf(hit.distance, TASER_RANGE) + eye.global_position)
	if hit.distance <= TASER_RANGE and target > 0:
		perform("POLICE_TASER_ARREST", target, ctx)
	elif hit.distance <= TASER_RANGE and hit.npc != "":
		ctx.npc = hit.npc
		perform("TASE_VILLAGER", local_id, ctx)
	else:
		perform("TASER_MISS", local_id, ctx)


func closest_landmark(point : Vector3) -> String:
	var nearest : String = "Village road"
	var distance : float = INF
	for landmark in actors.world.find_children("*_B*", "Node3D", true, false):
		var suffix : String = str(landmark.name).get_slice("_B", 1)
		if suffix.length() < 2 or suffix.length() > 3 or not suffix.left(2).is_valid_int():
			continue
		var d : float = point.distance_squared_to(landmark.global_position)
		if d < distance:
			distance = d
			nearest = "B" + suffix + "  " + str(landmark.name).get_slice("_B", 0).capitalize()
	return nearest


func near(destination : Array, radius : float = 2.45) -> bool:
	return player.global_position.distance_to(Actors.point(destination)) <= radius


func guide(destination : Array, title : String, color : Color = Hud.GOLD):
	hud.guides.append([Actors.point(destination), title, color])


func interact(kind : String, title : String):
	interaction = kind
	hud.prompt = "E    " + title


func locked() -> bool:
	return float(live.start) <= 0 or float(me.stun) > current_time or me.ko or actors.local_body.visible


func update_objectives():
	interaction = ""
	hud.hint = ""
	hud.prompt = ""
	hud.warning = ""
	hud.guides.clear()
	hud.hunted = false
	hud.looking = camera_up
	hud.snitch_mode = camera_up and me.role != "Reporter" and me.role != "Police"
	if float(live.start) <= 0:
		hud.hint = "Entering village   ·   %d / 5 ready" % int(live.ready)
		return
	if float(me.warrant) > current_time and me.role != "Police":
		hud.hunted = player.global_position.distance_to(actors.avatar(roles.Police).global_position) <= 18.0
	if float(me.jail) > current_time and float(me.escape) == 0:
		hud.warning = "Lockup   %ds" % ceili(float(me.jail) - current_time)
		if me.role == "Police":
			var queued_cnt : int = 0
			for uid in seats:
				var qs : Dictionary = seats[uid]
				if str(qs.get("role", "")) != "Police" and float(qs.get("warrant", 0.0)) > current_time:
					queued_cnt += 1
			if queued_cnt > 0:
				hud.hint = "%d warrant(s) queued — activates the second you exit Lockup!" % queued_cnt
			else:
				hud.hint = "Suspended in Lockup"
		elif me.ko:
			hud.hint = "Incapacitated"
		elif me.unlocked:
			hud.hint = "Gate open   ·   Leave the cell"
		elif int(me.offer) > 0:
			hud.hint = "Waiting for police"
		elif me.role != "Police" and int(me.pocket_cash) > 0:
			hud.hint = "P    Offer a bribe"
		return
	if locked() or player.is_riding_ferry_boat:
		return
	if not ferry.active_prompt_action.is_empty():
		return
	var wait : int = maxi(0, ceili(float(me.cooldown) - current_time))
	match me.role:
		"Builder":
			builder_objective()
		"Chairman":
			if live.grant == "":
				actors.set_chairman_relief_beacon(0)
				hud.hint = "P    Choose a budget"
			elif me.item == "voucher":
				actors.set_chairman_relief_beacon(2)
				guide(locations.vault, "B02   Relief Vault", Hud.GOLD)
				if relief_holding:
					hud.hint = "Hold E outside B02 Vault (4.0s)   ·   Watch out for cameras!"
				else:
					hud.hint = "Hold E at B02 Vault (4.0s) to cash relief fund   ·   Q to ditch"
					if near(locations.vault, 2.75):
						interact("RELIEF_HOLD", "Hold E  Cash Relief Fund (4.0s)")
			elif wait > 0:
				actors.set_chairman_relief_beacon(0)
				hud.hint = "Relief voucher ready in %ds" % wait
			else:
				actors.set_chairman_relief_beacon(1)
				guide(locations.desk, "B01   Relief Desk", Hud.GOLD)
				hud.hint = "Stamp fake relief voucher at B01 Desk"
				if near(locations.desk, 1.95):
					interact("STAMP_VOUCHER", "Stamp Fake Relief Voucher")
		"Wholesaler":
			guide(locations.scale, "B14B   Scale")
			if near(locations.scale):
				var elapsed : float = current_time - float(live.start)
				var phase : float = fposmod(elapsed, 10)
				if int(live.customer_done) == floori(elapsed / 10) or phase < 1 or phase >= 9:
					hud.hint = "Next customer   ·   %ds" % ceili(fposmod(11.0 - phase, 10))
				elif me.item == "magnet":
					hud.hint = "Release F to hide the magnet"
					if not live.rigged:
						interact("LOCK_WEIGHT", "Lock rigged weight")
				else:
					interact("HONEST_WEIGH", "Honest weigh   +400 BDT")
					if wait > 0:
						hud.hint = "Magnet cooldown   ·   %ds" % wait
					elif actors.away:
						hud.hint = "Looking away   ·   Hold F for magnet"
					else:
						hud.hint = "Customer watching"
			else:
				hud.hint = "Weigh goods at B14B"
		"Reporter":
			if camera_up:
				var hit : Dictionary = actors.aim()
				hud.distance_label = "20 m limit"
				if hit.uid > 0:
					hud.distance_label = "%.1f m" % float(hit.distance)
					if hit.distance > CAMERA_RANGE:
						hud.distance_label = "Out of Range"
				if maxf(float(me.fire), next_fire) > current_time:
					hud.distance_label = "Shutter   %.1f s" % (maxf(float(me.fire), next_fire) - current_time)
				hud.hint = "Click to photograph   ·   C to lower"
			else:
				hud.hint = "C    Raise camera   ·   20 m"
		"Police":
			police_objective(wait)
	if int(me.team_no) == 1 and near(locations.vault) and interaction == "":
		hud.hint = "P    Hide cash in Safe Stash"
	if hud.snitch_mode:
		var sn_hit : Dictionary = actors.aim()
		var sn_cd : float = float(me.get("snitch_cd", 0.0)) - current_time
		hud.distance_label = "15 m snitch range"
		if sn_hit.uid > 0 and sn_hit.uid != local_id:
			hud.distance_label = "%.1f m" % float(sn_hit.distance)
			if sn_hit.distance > SNITCH_RANGE:
				hud.distance_label = "Out of Range (>15 m)"
		if sn_cd > 0.0:
			hud.distance_label = "Cooldown  %ds" % ceili(sn_cd)
		hud.hint = "Click to snap & snitch to Police   ·   T or ESC to close"
	elif me.role != "Police" and me.role != "Reporter" and float(me.get("snitch_cd", 0.0)) <= current_time and not hud.hint.contains("[T]"):
		hud.hint = (hud.hint + "   ·   T  Phone Snitch") if not hud.hint.is_empty() else "T    Phone Snitch Camera (15 m)"


func builder_objective():
	var step : int = int(live.completed)
	if live.grant == "":
		hud.hint = "Waiting for Bridge Project grant..."
	elif step >= 5 and str(live.get("road_grant", "")) == "":
		hud.hint = "Bridge complete! Waiting for Chairman's Road Grant..."
	elif step >= 11:
		guide(locations.vault, "B02   Vault")
		hud.hint = "Bridge & Road complete! Hide cash in Safe Stash at B02"
	elif me.item != "":
		var site : Array = locations.sites[step]
		var job : String = "Bridge   %d / 5" % (step + 1)
		var action : String = "BRIDGE_SEGMENT"
		var verb : String = "Build Bridge"
		if step >= 5:
			job = "Road   %d / 6" % (step - 4)
			action = "ROAD_REPAIR"
			verb = "Pave Road"
		guide(site, job, Hud.GREEN)
		hud.hint = job + "   ·   Step into the green hammer circle   ·   Q to drop"
		# Auto-submit as soon as the Builder stands inside the glowing green circle with material!
		if near(site, 2.75) and not pending_input and not hud.phone_open and not hud.grant_modal_open and not hud.audit_modal_open and current_time >= float(live.built_at) + 1.15:
			perform(action)
		elif near(site, 3.1):
			interact(action, "%s (%s)" % [verb, str(Hud.ITEM_NAMES[me.item])])
	elif int(me.pocket_cash) < 1500:
		guide(locations.depot, "B06   Credit steel", Hud.GREEN)
		hud.hint = "Emergency government steel   ·   +1,500 BDT"
		if near(locations.depot):
			interact("CREDIT_STEEL", "Collect credit steel")
	else:
		guide(live.pickups[0], "Steel", Hud.GREEN)
		guide(live.pickups[1], "Bamboo")
		hud.hint = "Steel   4,500    ·    Bamboo   1,500    ·    Bill   6,000"
		if near(live.pickups[0]):
			interact("TAKE_STEEL", "Buy steel   4,500 BDT")
		elif near(live.pickups[1]):
			interact("TAKE_BAMBOO", "Buy bamboo   1,500 BDT")


func police_objective(_wait : int):
	var active_warrants : Array[Dictionary] = []
	for uid in seats:
		var s : Dictionary = seats[uid]
		if str(s.get("role", "")) == "Police":
			continue
		var w_end : float = float(s.get("warrant", 0.0))
		var w_notify : float = float(s.get("warrant_notify_at", 0.0))
		if w_end > current_time and current_time >= w_notify:
			active_warrants.append(s)
			var w_key : String = "%d_%.1f" % [int(uid), w_end]
			if not announced_warrants.has(w_key):
				announced_warrants[w_key] = true
				hud.toast("ACTIVE CALL  ·  %s (%s) — %s" % [str(s.display_name), str(s.role), str(s.zone)], 3.4)

	var crisis : bool = bool(live.get("crisis_active", false)) or escape_id > 0 or not active_warrants.is_empty()
	var active_stall : int = int(live.get("chanda_stall", -1))
	var show_idx : int = active_stall if (not crisis and float(me.jail) <= current_time and not hud.finished) else -1
	actors.set_active_police_chanda_stall(show_idx)
	if crisis and chanda_holding:
		_cancel_chanda_hold()
	if escape_id > 0:
		hud.hint = "Stop %s    ·    %d / 2 hits" % [str(seats[escape_id].display_name), int(seats[escape_id].hits)]
		return
	if not active_warrants.is_empty():
		last_warrant = int(active_warrants[0].user_id)
		var call_txt : String = "ACTIVE CALLS (%d)" % active_warrants.size() if active_warrants.size() > 1 else "ACTIVE CALL"
		hud.hint = "%s · Chase & Tase suspects! (ঘুষ & চাঁদা paused)" % call_txt
		return
	last_warrant = -1
	hud.hint = "Click to tase   ·   11 m"
	if maxf(float(me.fire), next_fire) > current_time:
		hud.hint = "Taser   %.1f s" % (maxf(float(me.fire), next_fire) - current_time)
	if chanda_holding:
		hud.hint = "Hold E outside stall (3.5s)   ·   Watch out for cameras!"
	elif show_idx >= 0 and show_idx < locations.stalls.size():
		var open_left : int = maxi(1, ceili(float(live.get("chanda_open_left", 0.0))))
		guide(locations.stalls[show_idx], "Stall চাঁদা  %ds" % open_left, Hud.GOLD)
		if _near_active_chanda_stall(2.65):
			interact("CHANDA_HOLD", "Hold E  Collect চাঁদা (3.5s)")
		else:
			hud.hint = "Stall open for চাঁদা (%ds)   ·   Click to tase" % open_left
	elif float(live.get("chanda_wait", 0.0)) > 0.0:
		hud.hint = "Next stall opportunity in %ds   ·   Click to tase" % ceili(float(live.get("chanda_wait", 0.0)))


func update_phone():
	var title : String = "Village account"
	var detail : String = "B02   ·   Treasury vault"
	var buttons : Array = []
	if float(live.start) == 0:
		title = "Waiting for players"
		detail = "%d / 5 ready" % int(live.ready)
	elif float(me.jail) > current_time and float(me.escape) == 0:
		title = "B22B   Lockup"
		detail = "%ds remaining" % ceili(float(me.jail) - current_time)
		if bool(live.get("crisis_active", false)):
			detail = "%ds left  ·  Police on call (ঘুষ paused)" % ceili(float(me.jail) - current_time)
		elif not me.ko and not me.unlocked and int(me.offer) == 0 and me.role != "Police" and int(me.pocket_cash) > 0:
			buttons.append(["OFFER_BRIBE", "Offer ঘুষ   %d BDT" % mini(1000, int(me.pocket_cash)), "lock"])
	elif me.role == "Chairman" and live.grant == "":
		var advance_taka : int = maxi(10000, int(round((float(cycle.opening_budget) * 0.28) / 500.0)) * 500)
		title = "Opening advance"
		detail = "%d BDT   ·   Fair in %ds" % [advance_taka, maxi(0, ceili(float(live.start) + 10 - current_time))]
		buttons = [["FAIR_BUDGET", "Fair Budget", "check"], ["SKIM_GRANT", "Skim 35% Grant", "lock"]]
	elif me.role == "Police":
		title = "Police dispatch"
		detail = "No active warrant"
		var active_list : Array[Dictionary] = []
		for uid in seats:
			var s : Dictionary = seats[uid]
			if str(s.get("role", "")) != "Police" and float(s.get("warrant", 0.0)) > current_time and current_time >= float(s.get("warrant_notify_at", 0.0)):
				active_list.append(s)
		if not active_list.is_empty():
			if active_list.size() == 1:
				var suspect : Dictionary = active_list[0]
				title = "%s (%s)" % [str(suspect.display_name), str(suspect.role)]
				detail = "%s · ঘুষ paused until cleared" % str(suspect.zone)
			else:
				var names : PackedStringArray = PackedStringArray()
				for s in active_list:
					names.append(str(s.role))
				title = "%d ACTIVE CALLS" % active_list.size()
				detail = ", ".join(names) + " · ঘুষ paused"
		elif not bool(live.get("crisis_active", false)):
			for uid in seats:
				if int(seats[uid].offer) > 0:
					buttons.append(["JAIL_BRIBE", "Accept ঘুষ   %d BDT" % int(seats[uid].offer), "check"])
					detail = "Offer from " + str(seats[uid].display_name)
					break
	elif int(me.team_no) == 1 and near(locations.vault):
		title = "B02 Safe Stash"
		detail = "%d BDT  ·  Police-proof" % int(me.pocket_cash)
		if int(me.pocket_cash) > 0:
			buttons.append(["STASH_BANK", "Hide in Safe Stash", "lock"])
		if float(me.get("snitch_cd", 0.0)) <= current_time:
			buttons.append(["OPEN_SNITCH_CAM", "Snap & Snitch  [T]", "shield"])
	elif me.role == "Reporter":
		title = "Press desk"
		detail = "%d exposure points" % int(me.marks)
	else:
		detail = "B02 vault   ·   %d m" % int(player.global_position.distance_to(Actors.point(locations.vault)))
		if me.role != "Police" and float(me.get("snitch_cd", 0.0)) <= current_time:
			buttons.append(["OPEN_SNITCH_CAM", "Snap & Snitch  [T]", "shield"])
	if demo_mode_active and buttons.size() < 4:
		buttons.append(["FINISH_DEMO", "Finish Demo Match (Save #1)", "check"])
	hud.phone_menu(title, detail, buttons)


func _tick_demo_showcase_npcs(delta : float):
	if not demo_mode_active or demo_script_busy or hud.finished or float(live.get("start", 0.0)) <= 0.0:
		return
	demo_script_elapsed += delta
	if not demo_skim_sent and str(live.get("grant", "")) == "" and demo_script_elapsed >= 2.0:
		demo_skim_sent = true
		_run_demo_step_async("CHAIRMAN_SKIM")
		return
	if not demo_road_skim_sent and int(live.get("completed", 0)) >= 5 and str(live.get("road_grant", "")) == "":
		demo_road_skim_sent = true
		_run_demo_step_async("CHAIRMAN_SKIM")
		return
	# Keep Demo Police cleanly looping Stall B15T4 Chanda when NOT jailed (if snitched, he goes STRAIGHT to B22B Jail!)
	demo_chanda_refresh_timer -= delta
	if demo_script_elapsed >= 3.2 and demo_chanda_refresh_timer <= 0.0 and roles.has("Police"):
		var pol_uid : int = int(roles.Police)
		var pol_s : Dictionary = seats.get(pol_uid, {})
		var pol_jailed : bool = float(pol_s.get("jail", 0.0)) > current_time
		if not pol_jailed and not actors.in_cell.has(pol_uid):
			var pol_av : ClayCharacterAnimator = actors.avatar(pol_uid)
			if pol_av != null and pol_av.global_position.distance_to(Actors.point(locations.stalls[3])) > 8.0:
				sync.place_demo_police_at_stall_b15t4(pol_uid)
			var need_loop : bool = (str(pol_s.get("item", "")) != "cash" or (float(pol_s.get("expires", 0.0)) - current_time) < 7.5)
			if need_loop and not actors.evidence_until.has(pol_uid):
				demo_chanda_refresh_timer = 7.0
				_run_demo_step_async("POLICE_CHANDA_LOOP")
				return
	# Keep Demo Chairman looping Relief Fund theft at B02 Vault Plaza (snitching triggers 55s Police Bounty, NOT instant jail!)
	demo_relief_refresh_timer -= delta
	if demo_script_elapsed >= 4.2 and demo_relief_refresh_timer <= 0.0 and roles.has("Chairman"):
		var ch_uid : int = int(roles.Chairman)
		var ch_s : Dictionary = seats.get(ch_uid, {})
		var ch_jailed : bool = float(ch_s.get("jail", 0.0)) > current_time
		var ch_warrant : bool = float(ch_s.get("warrant", 0.0)) > current_time
		var need_relief : bool = (str(ch_s.get("item", "")) != "voucher" or float(ch_s.get("relief_start", 0.0)) <= 0.0 or (float(ch_s.get("expires", 0.0)) - current_time) < 7.5)
		if not ch_jailed and not ch_warrant and need_relief and not actors.evidence_until.has(ch_uid):
			demo_relief_refresh_timer = 7.0
			_run_demo_step_async("CHAIRMAN_RELIEF_LOOP")


func _run_demo_step_async(step_name : String):
	demo_script_busy = true
	var reply : Dictionary = await api.trigger_demo_script_step(step_name)
	if is_inside_tree() and reply.get("ok", false) == true:
		apply_snapshot(reply)
	demo_script_busy = false


# Derive short deadlines locally between reconciliations. No HTTP polling here.
func _process(delta : float):
	if me.is_empty() or hud.finished:
		return
	current_time = Time.get_ticks_msec() * 0.001 + clock_offset
	if actors.update_custody(seats, current_time) and not exit_requested and not pending_input:
		exit_requested = true
		perform("CELL_EXIT")
	player.movement_locked = locked() or hud.phone_open or hud.grant_modal_open or hud.audit_modal_open or exit_requested
	if float(live.start) > 0:
		actors.update_counter(current_time - float(live.start), int(live.customer_done))
		if demo_mode_active:
			_tick_demo_showcase_npcs(delta)
	escape_id = -1
	hud.escape_left = 0
	for uid in seats:
		if float(seats[uid].escape) > current_time:
			escape_id = uid
			if uid == local_id or me.role == "Police":
				hud.escape_left = float(seats[uid].escape) - current_time
	for uid in seats:
		var seat : Dictionary = seats[uid]
		var tool : String = seat.item
		if tool == "cash" and current_time >= float(seat.expires):
			tool = ""
		if seat.role == "Police" and (tool == "" or escape_id > 0):
			tool = "taser"
			if escape_id > 0:
				tool = "pistol"
		if seat.role == "Reporter":
			tool = "camera"
		if float(seat.jail) > current_time or float(seat.stun) > current_time or seat.ko:
			tool = ""
		if uid == local_id:
			hud.tool = tool
			if camera_up or hud.phone_open or hud.grant_modal_open or hud.audit_modal_open or actors.local_body.visible:
				tool = ""
		actors.display_item(uid, tool)
	var pol_taking_chanda : bool = false
	var pol_world_pos : Vector3 = Vector3.ZERO
	if roles.has("Police"):
		var pol_uid : int = int(roles.Police)
		var pol_seat : Dictionary = seats.get(pol_uid, {})
		if str(pol_seat.get("item", "")) == "cash" and current_time < float(pol_seat.get("expires", 0.0)) and float(pol_seat.get("jail", 0.0)) <= current_time and float(pol_seat.get("stun", 0.0)) <= current_time and not bool(pol_seat.get("ko", false)):
			pol_taking_chanda = true
			if pol_uid == local_id:
				pol_world_pos = player.global_position
			else:
				var pol_av : Node3D = actors.avatar(pol_uid)
				if pol_av != null:
					pol_world_pos = pol_av.global_position
	actors.update_public_chanda_transfer(pol_taking_chanda, pol_world_pos, delta)
	var chair_cashing_relief : bool = false
	var chair_world_pos : Vector3 = Vector3.ZERO
	if roles.has("Chairman"):
		var ch_uid : int = int(roles.Chairman)
		var ch_seat : Dictionary = seats.get(ch_uid, {})
		if str(ch_seat.get("item", "")) == "voucher" and float(ch_seat.get("relief_start", 0.0)) > 0.0 and float(ch_seat.get("warrant", 0.0)) <= current_time and float(ch_seat.get("jail", 0.0)) <= current_time and float(ch_seat.get("stun", 0.0)) <= current_time and not bool(ch_seat.get("ko", false)):
			chair_cashing_relief = true
			if ch_uid == local_id:
				chair_world_pos = player.global_position
			else:
				var ch_av : Node3D = actors.avatar(ch_uid)
				if ch_av != null:
					chair_world_pos = ch_av.global_position
	actors.update_public_relief_transfer(chair_cashing_relief, chair_world_pos, delta)
	if me.role == "Police" and chanda_holding:
		if not Input.is_key_pressed(KEY_E) or not _near_active_chanda_stall(2.85) or hud.phone_open or bool(live.get("crisis_active", false)) or escape_id > 0 or locked():
			_cancel_chanda_hold()
		else:
			var held_sec : float = maxf(0.0, current_time - chanda_started_at)
			hud.hold_label = "HOLD E  ·  COLLECTING চাঁদা"
			hud.hold_duration = CHANDA_HOLD_DURATION
			hud.chanda_hold_ratio = clampf(held_sec / CHANDA_HOLD_DURATION, 0.0, 1.0)
			if held_sec >= CHANDA_HOLD_DURATION and not chanda_finish_sent and not pending_input:
				chanda_finish_sent = true
				chanda_holding = false
				hud.chanda_hold_ratio = 0.0
				perform("CHANDA")
	elif me.role == "Chairman" and relief_holding:
		if not Input.is_key_pressed(KEY_E) or me.get("item", "") != "voucher" or not near(locations.vault, 2.95) or hud.phone_open or hud.grant_modal_open or locked():
			_cancel_relief_hold()
		else:
			var held_r : float = maxf(0.0, current_time - relief_started_at)
			hud.hold_label = "HOLD E  ·  CASHING RELIEF FUND"
			hud.hold_duration = RELIEF_HOLD_DURATION
			hud.chanda_hold_ratio = clampf(held_r / RELIEF_HOLD_DURATION, 0.0, 1.0)
			if held_r >= RELIEF_HOLD_DURATION and not relief_finish_sent and not pending_input:
				relief_finish_sent = true
				relief_holding = false
				hud.chanda_hold_ratio = 0.0
				perform("FAKE_RELIEF_VOUCHER")
	else:
		hud.chanda_hold_ratio = 0.0
	hud.now = current_time
	refresh_in -= delta
	if refresh_in <= 0:
		refresh_in = 0.05
		if hud.grant_modal_open:
			var g_start : float = float(live.get("road_grant_start", 0.0)) if hud.grant_stage == 2 else float(live.get("start", 0.0))
			if g_start > 0.0 and current_time >= g_start + 15.05 and not polling and not pending_input:
				reconcile()
		if hud.audit_modal_open:
			var a_dead : float = float(live.get("road_audit_deadline", 0.0)) if hud.grant_stage == 2 else float(live.get("audit_deadline", 0.0))
			if current_time >= a_dead:
				set_audit_modal(false)
		update_objectives()
		if hud.phone_open:
			update_phone()
