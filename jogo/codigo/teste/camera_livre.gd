class_name CameraLivre
extends Camera3D
## Camera de voo para ver o mundo: WASD, Q e E descem e sobem, Shift acelera, botao direito olha.

var rapida := 12.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation.y -= e.relative.x * 0.003
		rotation.x = clampf(rotation.x - e.relative.y * 0.003, -1.5, 1.5)
	elif e is InputEventMouseButton and e.pressed:
		rapida *= {MOUSE_BUTTON_WHEEL_UP: 1.25, MOUSE_BUTTON_WHEEL_DOWN: 0.8}.get(e.button_index, 1.0)

func _process(dt: float) -> void:
	var d := Vector3(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)), int(Input.is_key_pressed(KEY_E)) - int(Input.is_key_pressed(KEY_Q)), int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
	position += basis * d * rapida * (6.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0) * dt
