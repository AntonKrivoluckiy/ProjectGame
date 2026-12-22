extends Panel

@onready var time_label: Label = $Time
@onready var btn_pause: TextureButton = $Pause
@onready var btn_x1: TextureButton = $Speed_x1
@onready var btn_x2: TextureButton = $Speed_x2
@onready var btn_x4: TextureButton = $Speed_x4

func _ready() -> void:
	for b in [btn_pause, btn_x1, btn_x2, btn_x4]:
		b.toggle_mode = true
	
	# pressed срабатывает и при включении toggle — скорость задаём всегда явно
	btn_pause.pressed.connect(func(): TimeManager.toggle_pause())
	btn_x1.pressed.connect(func(): _request_speed(1.0))
	btn_x2.pressed.connect(func(): _request_speed(2.0))
	btn_x4.pressed.connect(func(): _request_speed(4.0))
	
	TimeManager.time_changed.connect(_on_time_changed)
	TimeManager.speed_changed.connect(_on_speed_changed)
	
	_on_time_changed(TimeManager.day, TimeManager.hour, int(TimeManager.minute))
	_sync_buttons(TimeManager.speed)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("TimeStop"):
		TimeManager.toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("TimeSpeed1"):
		_request_speed(1.0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("TimeSpeed2"):
		_request_speed(2.0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("TimeSpeed3"):
		_request_speed(4.0)  # третья кнопка = x4
		get_viewport().set_input_as_handled()

func _request_speed(value: float) -> void:
	# повторный выбор той же скорости — только подправить визуал, speed не трогаем
	if is_equal_approx(TimeManager.speed, value):
		_sync_buttons(value)
		return
	TimeManager.set_speed(value)

func _on_time_changed(day: int, hour: int, minute: int) -> void:
	time_label.text = TimeManager.get_time_string()
	# или: "Day %d  %02d:%02d" % [day, hour, minute]

func _on_speed_changed(speed: float) -> void:
	_sync_buttons(speed)

func _sync_buttons(speed: float) -> void:
	# no_signal — чтобы не вызвать pressed снова
	btn_pause.set_pressed_no_signal(speed <= 0.0)
	btn_x1.set_pressed_no_signal(is_equal_approx(speed, 1.0))
	btn_x2.set_pressed_no_signal(is_equal_approx(speed, 2.0))
	btn_x4.set_pressed_no_signal(is_equal_approx(speed, 4.0))
	# x10 из консоли — ни одна speed-кнопка не pressed, пауза тоже нет
