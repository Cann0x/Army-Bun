#region player_Start
extends CharacterBody3D


const SPEED = 8.0
const JUMP_VELOCITY = 8
const SENSITIVITY = 0.02
const BOB_FREQ = 1.2
const BOB_AMP = 0.07
const MAX_PITCH:float = deg_to_rad(90)

var t_bob = 0.0
var JUMP_COUNT = 0
var JUMP_HOLD = 0
var FLOOR_COOL = 0

@onready var camera: Camera3D = $Camera3D
@onready var head: RemoteTransform3D = $head
@onready var attack_timer: Timer = $Timer
@onready var audio = $stenShoot
@onready var anim = $stenFire
@onready var reload = $stenReload

@export var current_weapon: Weapon
@export var camera_rotation:Vector2

@export var ground_speed:float
@export var air_speed:float

@export var ground_friction:float
@export var aerial_friction:float

@export var ground_accel:float
@export var aerial_accel:float
#endregion

#region player_Ready&Input
func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var relative = event.screen_relative
		camera_rotation.y -= relative.y * (5.0 / 1000.0)
		camera_rotation.x -= relative.x * (5.0 / 1000.0)
		camera_rotation.y = clamp(camera_rotation.y,-MAX_PITCH,MAX_PITCH)
		head.basis = Basis()
		head.rotate_x(camera_rotation.y)
		head.rotate_y(camera_rotation.x)
		#print(camera_rotation)
#endregion

#region player_Main
func _physics_process(delta: float) -> void:
	# Adds Gravity
	#print(velocity.y)
	#print(velocity.x)
	if not is_on_floor():
		velocity += get_gravity() * delta

	else:
		JUMP_COUNT = 0

	# Handles the Bunnyhop
	if Input.is_action_pressed(&"jump") and is_on_floor():
		JUMP_HOLD += 1
		#print("Holding")

	if Input.is_action_just_pressed(&"jump") and not is_on_floor() and JUMP_COUNT < 2:
		JUMP_COUNT += 1
		velocity.y = JUMP_VELOCITY * 3

	if Input.is_action_just_released(&"jump") and JUMP_COUNT < 2 and is_on_floor():
		JUMP_COUNT += 1
		if JUMP_HOLD >= 18:
			JUMP_HOLD = 18
		#print(JUMP_VELOCITY)
		#print(JUMP_HOLD)
		velocity.y = JUMP_VELOCITY + JUMP_HOLD / 1.2
		JUMP_HOLD = 0

	# Handles Shooting, also see func at bottom
	if Input.is_action_pressed(&"shoot"):
		fire_weapon()

	# Handles Movement
	var input_dir = Input.get_vector(&"strafeLeft", &"strafeRight", &"forward", &"backward")
	var direction = Vector3(input_dir.x, 0, input_dir.y).normalized()
	direction = direction.rotated(Vector3.UP, camera.global_rotation.y)

	var speed = ground_speed if is_on_floor() else air_speed
	var friction = ground_friction if is_on_floor() else aerial_friction
	var accel = ground_accel if is_on_floor() else aerial_friction
	if direction:
		velocity.x = lerp(velocity.x, direction.x * speed, delta * accel)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * accel)
	else:
		velocity.x = lerp(velocity.x, 0.0, delta * friction)
		velocity.z = lerp(velocity.z, 0.0, delta * friction)
  
	# Handles Head Bob
	t_bob += delta * velocity.length() * float(is_on_floor())
	head.transform.origin = _headbob(t_bob)
	
	move_and_slide()
#endregion

#region player_Functions
func _headbob(time) -> Vector3:
	var pos = Vector3.ZERO
	pos.y = sin(time * BOB_FREQ * 1.5) * BOB_AMP
	pos.x = cos(time * BOB_FREQ / 2) * BOB_AMP
	pos.y += 1.3
	return pos

func fire_weapon():
	if not attack_timer.is_stopped(): return
	current_weapon.fire_projectile(camera.global_position, -camera.transform.basis.z)
	audio.play()
	anim.play("stenFire")
#endregion
