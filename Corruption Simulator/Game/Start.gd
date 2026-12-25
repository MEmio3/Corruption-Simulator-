extends Node

var font = preload("Fonts/LilitaOne.ttf")
var pink = Color("#ff2474")
var cyan = Color("#00b7d5")
var violet = Color("#6644c6")
var gold = Color("#ff9e0c")
var ui = CanvasLayer.new()
var page = Control.new()
var http = HTTPRequest.new()
var cast
var screen = ""
var fields = {}
var token = ""
var pending = ""
var message
var submit
var check_time = 0.0
func _ready():
    add_child(http)
    http.timeout = 6
    http.request_completed.connect(receive)
    add_child(ui)
    ui.add_child(page)
    cast = preload('Cast.gd').new()
    ui.add_child(cast)
    ui.move_child(cast,0)
    home()

func clear(next):
    screen = next
    fields.clear()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    for child in page.get_children():
        page.remove_child(child)
        child.queue_free()
    page.position.y = 25
    page.modulate.a = 0
    var intro = page.create_tween()
    intro.set_parallel(true)
    intro.tween_property(page,"position:y",0,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    intro.tween_property(page,"modulate:a",1,0.18)
    message = label("",16,735,595,23)

func label(text,x,y,width,points):
    var item = Label.new()
    item.text = text
    item.position = Vector2(x,y)
    item.size.x = width
    item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    item.add_theme_font_override("font",font)
    item.add_theme_font_size_override("font_size",points)
    item.add_theme_constant_override("outline_size",7)
    item.add_theme_color_override("font_outline_color",Color("#28163c"))
    item.add_theme_color_override("font_shadow_color",Color("#241536b9"))
    item.add_theme_constant_override("shadow_offset_y",4)
    item.mouse_filter = Control.MOUSE_FILTER_IGNORE
    page.add_child(item)
    return item

func button(text,x,y,width,colour,callback,height = 65,points = 31):
    var item = preload("Pop.gd").new()
    page.add_child(item)
    item.position = Vector2(x,y)
    item.size = Vector2(width,height)
    item.setup(text,colour,font,points)
    item.pressed.connect(callback)
    return item

func entry(key,placeholder,y):
    var field = LineEdit.new()
    field.placeholder_text = placeholder
    field.secret = key == "password"
    field.position = Vector2(87,y)
    field.size = Vector2(445,59)
    field.alignment = HORIZONTAL_ALIGNMENT_CENTER
    field.max_length = 150
    field.add_theme_font_size_override("font_size",23)
    var panel = StyleBoxFlat.new()
    panel.bg_color = Color("#231837f5")
    panel.set_corner_radius_all(16)
    panel.set_border_width_all(3)
    panel.border_color = Color("#fff2c9")
    field.add_theme_stylebox_override("normal",panel)
    field.add_theme_color_override("font_placeholder_color",Color("#e2d9ed"))
    page.add_child(field)
    fields[key] = field


func home():
    clear("home")
    submit = button("LOG IN",81,468,421,pink,form.bind("login"),93,50)
    submit.mouse_entered.connect(cast.react.bind(2))
    var register = button("CREATE ACCOUNT",81,589,421,cyan,form.bind("register"),76,33)
    register.mouse_entered.connect(cast.react.bind(0))
    button("EXIT",47,736,122,violet,get_tree().quit,46,21)

func form(kind):
    clear(kind)
    entry("name","Username",369)
    entry("password","Password",445)
    var caption = "LOG IN"
    if kind == "register":
        entry("email","Email",521)
        fields.password.placeholder_text = "Password  •  10+ characters"
        caption = "REGISTER"
        fields.email.text_submitted.connect(enter)
    else:
        fields.password.text_submitted.connect(enter)
    submit = button(caption,87,609,276,pink,send.bind(kind))
    button("BACK",385,609,145,violet,back)
    fields.name.grab_focus()
    cast.react(1)

func enter(_value):
    send(screen)

func back():
    if pending == "":
        home()

func signed_in(data):
    clear("account")
    GameSession.token = token
    GameSession.username = data.name
    GameSession.is_admin = bool(data.admin)
    var role = "PLAYER"
    if data.admin:
        role = "ADMIN"
    label("SIGNED IN   /   "+role,55,425,475,27)
    label(data.name,40,468,506,44)
    var play = button("PLAY RIVER VILLAGE",87,548,405,gold,enter_village,68,28)
    play.mouse_entered.connect(cast.react.bind(2))
    submit = button("LOG OUT",105,634,369,violet,send.bind("logout"),58,26)
    check_time = 30
    cast.react(2)

func enter_village():
    get_tree().change_scene_to_file("res://Game/Lobby.tscn")

func send(action):
    if pending != "":
        return
    var data = {"action":action,"token":token}
    for key in fields:
        data[key] = fields[key].text
    if action != "session":
        submit.disabled = true
        message.text = "Please wait..."
    pending = action
    var result = http.request("http://127.0.0.1:33700/auth",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(data))
    if result != OK:
        pending = ""
        submit.disabled = false
        message.text = "Start the local sign-in service."

func receive(_result,status,_headers,body):
    var action = pending
    pending = ""
    submit.disabled = false
    if status != 200:
        if action == "logout" or action == "session":
            token = ""
            home()
        message.text = "Offline. Start Service/local.py and try again."
        return
    var response = JSON.parse_string(body.get_string_from_utf8())
    if response.has("message"):
        if action == "session" or action == "logout":
            token = ""
            home()
        message.text = response.message
        cast.react(0)
    elif action == "logout":
        token = ""
        home()
    elif action != "session":
        token = response.token
        signed_in(response)

func _process(delta):
    if screen == "account":
        check_time -= delta
        if check_time <= 0:
            check_time = 30
            send("session")

func _input(event):
    if event.is_action_pressed("ui_cancel") and screen in ["login","register"]:
        back()

