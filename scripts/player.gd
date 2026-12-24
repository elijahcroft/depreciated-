extends Node3D
## You: an eye at 1.6 m that can turn and drift. There is no body.

signal moved                   # every frame, with the camera where it is drawn from

const EYE := 1.6
const SPEED := 3.6
const LOOK := 0.0022

var world: Node3D              # set by main.gd; asked where you may walk
var camera: Camera3D
var yaw := 0.0
var pitch := 0.0
var can_look := false
var can_move := false
var travelled := 0.0
var roll := 0.0                # set from outside for the glitch effect
var speed_scale := 1.0         # the story slows you while a thought holds you
var look_scale := 1.0          # how fast you turn with the mouse. Yours to set

## Tests drive you with these instead of the keyboard and mouse.
var auto_move := Vector2.ZERO  # x = strafe right, y = forward
var auto_on := false

var _t := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.05
	camera.far = 200.0
	camera.position.y = EYE
	add_child(camera)
	camera.make_current()


func place(x: float, z: float, new_yaw: float = 0.0) -> void:
	position = Vector3(x, 0.0, z)
	yaw = new_yaw
	pitch = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and can_look and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)


func look(relative: Vector2) -> void:
	yaw -= relative.x * LOOK * look_scale
	pitch = clampf(pitch - relative.y * LOOK * look_scale, -1.35, 1.35)


func _process(delta: float) -> void:
	_t += delta

	var input := Vector2.ZERO
	if auto_on:
		input = auto_move
	else:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			input.y += 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			input.y -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			input.x += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			input.x -= 1.0
		if can_look:
			if Input.is_physical_key_pressed(KEY_LEFT):
				yaw += 1.9 * delta
			if Input.is_physical_key_pressed(KEY_RIGHT):
				yaw -= 1.9 * delta

	if can_move and input.length() > 0.01:
		_move(input, delta)

	# a slow drift up and down: you float, you do not walk
	camera.position.y = EYE + sin(_t * 0.8) * 0.025
	camera.rotation = Vector3(pitch, yaw, roll)
	moved.emit()


func _move(input: Vector2, delta: float) -> void:
	var push := minf(1.0, input.length())
	var dir := input.normalized()
	var step := SPEED * speed_scale * delta * push
	var s := sin(yaw)
	var c := cos(yaw)
	# forward is (-sin yaw, -cos yaw); right is (cos yaw, -sin yaw)
	var dx := (-s * dir.y + c * dir.x) * step
	var dz := (-c * dir.y - s * dir.x) * step

	# slide along walls: try each axis on its own
	var nx := position.x
	var nz := position.z
	if world == null or world.walkable(nx + dx, nz):
		nx += dx
	if world == null or world.walkable(nx, nz + dz):
		nz += dz

	if world != null:
		for o: Vector3 in world.obstacles():
			var ax := nx - o.x
			var az := nz - o.y
			var d := sqrt(ax * ax + az * az)
			if d >= o.z or d < 0.0001:
				continue
			var px := o.x + ax / d * o.z
			var pz := o.y + az / d * o.z
			if world.walkable(px, pz):
				nx = px
				nz = pz
			else:
				nx = position.x
				nz = position.z

	travelled += Vector2(nx - position.x, nz - position.z).length()
	position.x = nx
	position.z = nz
