extends Node

# Simple shared session holder (Autoload) connecting Start.tscn login to RiverVillage.tscn.
# Stores only the temporary session token and display name — never database credentials.

var backend_url: String = "http://127.0.0.1:33700"
var token: String = ""
var username: String = ""
var is_admin: bool = false
var match_id: int = 0
var round_no: int = 1
var join_code: String = ""
var game_mode: String = "Solo"


func clear_session() -> void:
	token = ""
	username = ""
	is_admin = false
	match_id = 0
	round_no = 1
	join_code = ""
	game_mode = "Solo"
