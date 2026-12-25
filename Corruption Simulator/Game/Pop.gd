extends Button

var gloss = ColorRect.new()
var elapsed = 0.0
var shine_time = 1.0
var movement
var normal_size = Vector2.ONE
var shade = Color("#251638")

func setup(caption, colour, font, font_size):
    text = caption
    add_theme_color_override('font_color',Color.WHITE)
    pivot_offset = size / 2
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    add_theme_font_override("font",font)
    add_theme_font_size_override("font_size",font_size)
    add_theme_color_override("font_outline_color",shade)
    add_theme_constant_override("outline_size",6)
    for state in ["normal","hover","pressed","focus","hover_pressed"]:
        var face = StyleBoxFlat.new()
        face.set_corner_radius_all(22)
        face.skew = Vector2(0.08,0)
        face.bg_color = colour
        face.set_border_width_all(4)
        face.border_color = Color.WHITE
        face.shadow_color = Color("#150e30c9")
        face.shadow_size = 6
        face.shadow_offset = Vector2(4,9)
        face.border_width_bottom = 8
        if state == "hover":
            face.bg_color = colour.lightened(0.14)
            face.shadow_offset.y = 13
        if state == "pressed" or state == "hover_pressed":
            face.shadow_offset.y = 2
            face.border_width_bottom = 3
        if state == "focus":
            face.bg_color = Color.TRANSPARENT
            face.border_color = Color("#ffec7a")
            face.shadow_size = 0
            face.border_width_bottom = 4
        add_theme_stylebox_override(state,face)
    gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
    gloss.position = Vector2(16,6)
    gloss.size = size - Vector2(32,16)
    gloss.material = ShaderMaterial.new()
    gloss.material.shader = preload("Effects/Shine.gdshader")
    add_child(gloss)
    arrival()
    mouse_entered.connect(bounce.bind(1.065))
    mouse_exited.connect(bounce.bind(1.0))
    button_down.connect(bounce.bind(0.91))
    button_up.connect(bounce.bind(1.0))
    focus_entered.connect(bounce.bind(1.045))
    focus_exited.connect(bounce.bind(1.0))

func bounce(amount):
    if amount > 1:
        shine_time = 0.0
    if movement:
        movement.kill()
    movement = create_tween()
    var duration = 0.16
    var angle = 0.0
    if amount < 1:
        duration = 0.055
    if amount > 1:
        angle = -0.025
    movement.set_parallel(true)
    movement.tween_property(self,"rotation",angle,duration)
    movement.tween_property(self,"scale",normal_size*amount,duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func arrival():
    var start = position
    position.x -= 74
    modulate.a = 0
    var enter = create_tween()
    enter.tween_interval(0.06*get_index())
    enter.tween_property(self,"position",start,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    enter.parallel().tween_property(self,"modulate:a",1.0,0.14)

func _process(delta):
    elapsed += delta
    shine_time += delta
    var cycle = fmod(elapsed+3.5-0.4*get_index(),4.2)
    if shine_time < 0.6:
        cycle = shine_time*1.45
    gloss.material.set_shader_parameter("progress",cycle*1.8-0.17)
    if text == "LOG IN" and size.y > 80 and not is_hovered() and not has_focus():
        var pulse = max(0.0,1.0-abs(cycle-0.3)*2.6)
        scale = Vector2.ONE*(1.0+0.035*pulse)

