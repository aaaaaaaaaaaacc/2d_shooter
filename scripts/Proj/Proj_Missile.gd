extends Proj_Base
class_name Proj_Missile

var turn_rate_deg:int
var homing:bool = false
var homeTimer: float
var displaceTimer:float = 0.0
var displaceForce:float = 0.0
var displaceTimerBase:float = 0.0
var displaceForceBase:float = 0.0
var accelLimit:float
#var type:int = 2
var offset:Vector2 = Vector2.ZERO
var amplitude:float
var frequency:float

func _ready():
	pass
	
func constructProj(weapon):
	.constructProj(weapon)
		
	displaceTimerBase = weapon.displaceTimer
	displaceForceBase = weapon.displaceForce
	
	speed = round(speed) * rand_range(0.9, 1.1)
	turn_rate_deg = round(weapon.turn_rate_deg) * rand_range(0.9, 1.1)
	impactForce = weapon.recoilForce * 1
	accelLimit = speed
	displaceTimer = displaceTimerBase
	
#	offset = Globals.rng.randi_range(-25, 25)
	amplitude = 2.0
	frequency = 0.4 + rand_range(-0.1, 0.1)

	if not homing:
		$Tracer.show()
	
func setHomingTarget(homingTarget):
	homing = true
	target = homingTarget
	rotation += rand_range(-0.1, 0.1)

func _physics_process(delta):
	missile_move_logic(delta)
	
func missile_move_logic(delta):
	update_timers(delta)
	var desired_angle = rotation

	if homing:
		if is_instance_valid(target) and not target.destroyed:
			var to_target = target.position - position
			if to_target != Vector2.ZERO:
				desired_angle = to_target.angle()
#	else:
#		# Capture launch_heading after setting the spawn rotation.
#		desired_angle = launch_heading + displaceForce

	var angle_error = wrapf(desired_angle - rotation, -PI, PI)
	var max_turn = deg2rad(turn_rate_deg) * delta
	rotation += clamp(angle_error, -max_turn, max_turn)

	velocity = Vector2.RIGHT.rotated(rotation) * speed
	position += velocity * delta
	
func nano_missile_move_logic(delta):
	update_timers(delta)
	
	var desired_vel = get_desired_velocity()
	var needed_accel = (desired_vel - velocity) / delta
	var steer = needed_accel.limit_length(turn_rate_deg)

	velocity = (velocity + steer * delta).limit_length(speed)

	if velocity.length_squared() > 0.001:
		rotation = velocity.angle()

	position += velocity * delta
	
func get_desired_velocity() -> Vector2:
	# 1. Homing mode
	if homing:
		if is_instance_valid(target) and not target.destroyed:
			return (target.position - position).normalized() * speed
		# Target lost: keep flying forward along current heading
		return get_forward_dir() * speed

	# 2. Unguided / Swarm dispersion mode
	# (When displaceForce == 0.0, this simply flies straight as a fixed missile)
	return get_forward_dir().rotated(displaceForce) * speed
	
func get_forward_dir() -> Vector2:
	if velocity.length_squared() > 0.001:
		return velocity.normalized()
	return Vector2.RIGHT.rotated(rotation)
	
func update_timers(delta):
	homeTimer -= delta
	if homeTimer < 0.0:
		$Tracer.hide()
		homing = true
		accelLimit *= 2
			
	if displaceTimer > 0.0:
		displaceTimer -= delta
		if displaceTimer <= 0.0:
			displaceForce = rand_range(displaceForceBase, displaceForceBase*2) * Globals.getRandomEntry([1, -1])
			displaceTimer = displaceTimerBase
		
	
	
	
	
	
func xmissile_move_logic(delta):
	accel = Vector2.ZERO
	accel += seek()
	accel = accel.limit_length(accelLimit)
	velocity += accel * delta
	velocity = velocity.limit_length(accelLimit)
#	print("missile #", get_instance_id(), " rotation_degrees: ", rotation_degrees)
	rotation = velocity.angle()
#	print("missile #", get_instance_id(), " rotation_degrees: ", rotation_degrees)
	position += velocity * delta
	
	if homeTimer > 0.0:
		homeTimer -= delta
		if homeTimer < 0.0:
			$Tracer.hide()
			homing = true
			accelLimit *= 2
			
	if displaceTimer > 0.0:
		displaceTimer -= delta
		if displaceTimer <= 0.0:
			displaceForce = rand_range(displaceForceBase, displaceForceBase*2) * Globals.getRandomEntry([1, -1])
			displaceTimer = displaceTimerBase
			
func seek(): 
	var steer = Vector2.ZERO
	
	if homing:
		if  not is_instance_valid(target) or target == null or target.destroyed:
			#print("target invalid, null or destroyed")
			return steer
		var desired = (target.position - position).normalized() * accelLimit
		steer = (desired - velocity).normalized() * turn_rate_deg
		return steer
#	else: return Vector2(1, 0).rotated(rotation + rand_range(-0.5, 0.5)) * speed
	else: return Vector2(1, 0).rotated(rotation + displaceForce) * accelLimit

func get_class():
	return "Proj_Missile"
