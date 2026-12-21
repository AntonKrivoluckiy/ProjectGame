extends Panel

@onready var time_label: Label = $Time
@onready var btn_pause: TextureButton = $Pause
@onready var btn_x1: TextureButton = $Speed_x1
@onready var btn_x2: TextureButton = $Speed_x2
@onready var btn_x4: TextureButton = $Speed_x4

func _ready() -> void:
	btn_pause.toggle_mode = true
	btn_x1.toggle_mode = true
	btn_x2.toggle_mode = true
	btn_x4.toggle_mode = true
	
	btn_pause.toggled.connect(_on_pause)
	btn_x1.toggled.connect(func(on): _on_speed_btn(on, 1.0, btn_x1))
	btn_x2.toggled.connect(func(on): _on_speed_btn(on, 2.0, btn_x2))
	btn_x4.toggled.connect(func(on): _on_speed_btn(on, 4.0, btn_x4))
	
	TimeManager.time_changed.connect(_on_time_changed)
	TimeManager.speed_changed.connect(_on_speed_changed)
	
	_on_time_changed(TimeManager.day, TimeManager.hour, int(TimeManager.minute))
	_sync_buttons(TimeManager.speed)

func _on_time_changed(day: int, hour: int, minute: int) -> void:
	time_label.text = "Day %d  %02d:%02d" % [day, hour, minute]

func _on_pause(on: bool) -> void:
	if on:
		TimeManager.set_speed(0.0)
	else:
		# снятие паузы → ×1, если скорость была 0
		if TimeManager.speed <= 0.0:
			TimeManager.set_speed(1.0)

func _on_speed_btn(on: bool, value: float, btn: TextureButton) -> void:
	if on:
		TimeManager.set_speed(value)
	elif TimeManager.speed == value:
		# повторный клик по активной — можно оставить скорость или поставить паузу
		pass

func _on_speed_changed(speed: float) -> void:
	_sync_buttons(speed)

func _sync_buttons(speed: float) -> void:
	btn_pause.set_pressed_no_signal(speed <= 0.0)
	btn_x1.set_pressed_no_signal(is_equal_approx(speed, 1.0))
	btn_x2.set_pressed_no_signal(is_equal_approx(speed, 2.0))
	btn_x4.set_pressed_no_signal(is_equal_approx(speed, 4.0))
