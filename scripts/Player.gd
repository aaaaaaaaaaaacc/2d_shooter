extends Base_Unit
class_name Player

#onready var mainUI = Globals.curScene.get_node("UI")
onready var main_ui = Globals.curScene.get_node("UI")

onready var mounts_a = $Mounts/A
onready var thruster_front = $ThrusterNodes/Front
onready var thruster_aft = $ThrusterNodes/Aft
onready var thruster_port = $ThrusterNodes/Port
onready var thruster_starboard = $ThrusterNodes/Starboard
onready var thruster_aft_boost = $ThrusterNodes/Aft_Boost
onready var thruster_front_boost = $ThrusterNodes/Front_Boost
onready var sprites = $Sprites

var frame = 0

var display = "Player"
var active_weapon:Weapon_Base


var healthRegenTime:float

var thrust_accel:float
var max_speed:float
var drag_coefficient:float
var boost_accel_multiplier:float
var boost_max_speed_multiplier:float
var agility:float

var isShifting = false

var shieldRegenTime:float
var shieldBreakTime:float

var new:bool = true

#var weapon
signal update_player_health
signal update_player_materials
signal updateShieldCooldown
signal boost_charge_changed
var _last_emitted_boost_int: int = -1
var _last_emitted_boost_max: float = -1.0

var thrusters =  Array()

var baseStats

var mouseDown = false


const FORWARD_WEIGHT := 1.0
const BACK_WEIGHT := 0.70
const SIDE_WEIGHT := 0.75
const BOOST_DRAIN_PER_SEC := 60.0
const GROUND_SMOKE_INTERVAL := 0.1
const GROUND_DMG_INTERVAL := 0.3
const CAP_DRAG_STRENGTH:float = 3.5

var active_item_index: int = -1
var materials: int = 0
var base_stats: Dictionary

var boost_charge: float
var boost_max_charge: float
var boost_regen_time: float
var boost_power: float
var is_recharging_boost := false

var side_thrust := false
var side_thrust_duration: float
var max_side_thrust_duration: float

var is_shifting := false
var shift_duration: float
var shift_cooldown: float

var time_since_ground_dmg := 0.0
var time_since_ground_smoke := 0.0

var _thrust_front := false
var _thrust_aft := false
var _thrust_port := false
var _thrust_starboard := false


var DRAG_CO:float = 1.5
var BOOST_DRAG_CO:float = 1.5


func _ready():
	print("_ready player")

func set_stats():
	pass
	
func get_base_stats():
	return {
		"maxHealth": 30,
		"healthRegenTime": 0.0,
		"thrust_accel": 800.0,
		"max_speed": 400.0,
		"drag_coefficient": 0.22,
		"agility": 10.0,
		"boost_accel_multiplier": 1.6,
		"boost_max_speed_multiplier": 1.35,
		"boost_charge": 60,
		"boost_max_charge": 60,
		"boost_regen_time": 3.0,
		"boost_power": 1.5,
		"shift_duration": 2.0,
		"shift_cooldown": 1.0,
		"shieldStats": {"maxShield": 30, "shieldRegenTime": 1.0, "shieldBreakTime": 4.0, "shieldFastCharge": 0.6, "shieldRadius": 30},
#		"shieldStats": {"maxShield": 10, "shieldRegenTime": 10.0, "shieldBreakTime": 40.0, "shieldFastCharge": 0.6, "shieldRadius": 30},
	}

func set_base_stats():
	
	var stats = get_base_stats()
	
	baseStats = stats
	
	for stat in stats:
#		print(stat)
		if stat in self:
#			print(stat)
			self[stat] = stats[stat]
		
	coreRange = 60
	
	
	
func _unhandled_input(event: InputEvent) -> void:
	if not ready:
		return

	if event.is_action_pressed("ui_select") and can_warp_out():
		warp_out_phase_one()
		get_tree().set_input_as_handled()
	elif event.is_action_pressed("alt_use_item") and active_item_index >= 0:
		getActiveItem().doUse()
	elif event.is_action_pressed("right_click"):
		enableShifting()
	elif event.is_action_released("right_click"):
		disableShifting()
	elif event.is_action_pressed("hold_shift") and boost_charge > 0.0 and Input.is_action_pressed("0"):
		if not is_aft_boosting():
			enable_aft_boosting()
	elif event.is_action_released("hold_shift"):
		disable_aft_boosting()
	elif event.is_action_pressed("180") and boost_charge > 0.0:
		if not is_front_boosting():
			enable_front_boosting()
	elif event.is_action_released("180"):
		disable_front_boosting()

	if Input.is_action_pressed("fire"):
		mouseDown = true
	elif Input.is_action_just_released("fire"):
		mouseDown = false
	
func _set_boost_charge(new_value: float) -> void:
	boost_charge = clamp(new_value, 0.0, boost_max_charge)

	# Must match your overlay formatting. If the label uses
	# str(int(boost_charge)), use int(). If it uses "%.0f", use int(round(...)).
	var charge_int := int(boost_charge)

	if charge_int == _last_emitted_boost_int \
			and is_equal_approx(boost_max_charge, _last_emitted_boost_max):
		return

	_last_emitted_boost_int = charge_int
	_last_emitted_boost_max = boost_max_charge
	emit_signal("boost_charge_changed", boost_charge, boost_max_charge)

func process_movement(delta: float) -> void:
	var input_vec := _poll_move_axes() if ready else Vector2.ZERO
	handle_angular_rotation(input_vec, delta)
	_update_thrusters(input_vec)
	_update_side_thrust(input_vec, delta)
	_recharge_boost(delta)

	var facing := Vector2.RIGHT.rotated(rotation)
	var side := facing.rotated(PI * 0.5)

	# Acceleration vector (px/s^2). Weights stay as multipliers of thrust_accel.
	var thrust_vec := Vector2.ZERO
	if input_vec.x > 0.0:
		thrust_vec += facing * thrust_accel * FORWARD_WEIGHT
	elif input_vec.x < 0.0:
		thrust_vec -= facing * thrust_accel * BACK_WEIGHT
	if input_vec.y != 0.0:
		thrust_vec += side * input_vec.y * thrust_accel * SIDE_WEIGHT

	var effective_max_speed := max_speed
	if aft_boosting and input_vec.x > 0.0:
		thrust_vec *= boost_accel_multiplier
		effective_max_speed *= boost_max_speed_multiplier
		_set_boost_charge(boost_charge - BOOST_DRAIN_PER_SEC * delta)
#		var previous := boost_charge
#		boost_charge = max(0.0, boost_charge - BOOST_DRAIN_PER_SEC * delta)
#		if boost_charge != previous:
#			emit_signal("boost_charge_changed", boost_charge, boost_max_charge)
		if boost_charge <= 0.0:
			disable_aft_boosting()

	# 1. Accelerate
	velocity += thrust_vec * delta

	# 2. Drag: exponential decay = frame-rate independent, stable at any fps.
	#    Base drag bleeds momentum while coasting. Extra drag kicks in near
	#    max_speed so you approach the cap asymptotically instead of hitting
	#    a hard wall — this is what makes thrust_accel and max_speed truly
	#    independent stats.
	var speed:float = velocity.length()
	var effective_drag := drag_coefficient
	var soft_cap_start := effective_max_speed * 0.75
	if speed > soft_cap_start and effective_max_speed > 0.0:
		var over := (speed - soft_cap_start) / (effective_max_speed * 0.25)
		effective_drag += CAP_DRAG_STRENGTH * over * over  # 

	velocity *= exp(-effective_drag * delta)

	# 3. Safety clamp only (knockback, boosts, gravity edge cases)
	velocity = velocity.limit_length(effective_max_speed)
	
#	print(velocity)
#	velocity += Globals.BASEGRAVITY * delta
#	print(Globals.BASEGRAVITY)

#	gravity_vec = Vector2.ZERO if input_vec.x > 0.5 else Globals.BASEGRAVITY * 2.25

func _poll_move_axes() -> Vector2:
	if Input.is_action_pressed("stop_move"):
		accel = Vector2.ZERO
		velocity = Vector2.ZERO
		extForces = Vector2.ZERO
		return Vector2.ZERO
	return Input.get_vector("180", "0", "270", "90")

func handle_angular_rotation(input_vec, delta):
	# 1. Calculate the angle we WANT to face (toward the mouse)
	var target_dir = global_position.direction_to(get_global_mouse_position())
	var target_angle = target_dir.angle()
	
	var weight := 1.0 - exp(-agility * delta)  # always in [0, 1]
	rotation = lerp_angle(rotation, target_angle, weight)
	

	# 2. Smoothly rotate toward that angle
	# 'agility' acts as your rotation speed. 
	# Values between 5.0 and 15.0 usually match that arcade feel.
	
#	if input_vec.x > 0:
#		rotation = lerp_angle(rotation, target_angle, agility/4 * delta)
#	else:
#		rotation = lerp_angle(rotation, target_angle, agility * delta)
		

func _set_thruster(node: Node, on: bool, prev: bool) -> bool:
	if on == prev:
		return prev
	for child in node.get_children():
		child.emitting = on
	return on


func _update_thrusters(input_vec: Vector2) -> void:
	if is_shifting:
		return
	_thrust_front = _set_thruster(thruster_front, input_vec.x < 0.0, _thrust_front)
	_thrust_aft = _set_thruster(thruster_aft, input_vec.x > 0.0, _thrust_aft)
	_thrust_port = _set_thruster(thruster_port, input_vec.y < 0.0, _thrust_port)
	_thrust_starboard = _set_thruster(thruster_starboard, input_vec.y > 0.0, _thrust_starboard)


func _update_side_thrust(input_vec: Vector2, delta: float) -> void:
	if side_thrust:
		if side_thrust_duration <= 0.0 or is_equal_approx(input_vec.y, 0.0):
			side_thrust = false
	elif side_thrust_duration > max_side_thrust_duration * 0.5 \
			and (Input.is_action_just_pressed("270") or Input.is_action_just_pressed("90")):
		side_thrust = true

	if not side_thrust:
		side_thrust_duration = min(max_side_thrust_duration, side_thrust_duration + delta * 0.2)


func _recharge_boost(delta: float) -> void:
	if not is_recharging_boost:
		return
#	boost_charge = min(boost_max_charge, boost_charge + boost_regen_time * delta)
	_set_boost_charge(boost_charge + boost_regen_time * delta)
	if boost_charge >= boost_max_charge:
		is_recharging_boost = false
#	emit_signal("boost_charge_changed", boost_charge, boost_max_charge)


func _tick_shift(delta: float) -> void:
	if is_shifting:
		shift_duration = max(0.0, shift_duration - delta)
		if shift_duration <= 0.0:
			disableShifting()
	else:
		shift_cooldown = max(0.0, shift_cooldown - delta)
		
		
		
		
		
		
		
		
		
		
		
		
		
		
		
		
		
		
		
func do_init_player():
	texDim = Vector2($Sprites/Main.texture.get_width() * $Sprites/Main.scale.x, $Sprites/Main.texture.get_height() * $Sprites/Main.scale.y)
	isPlayer = true
	$ColNodes/Node2D.set_collision_layer_bit(6, true)
	Globals.set_friendly(self)
#	set_base_stats()
	setMass()
#	health = baseStats.maxHealth
#	maxHealth = health
	gravity_vec = Globals.BASEGRAVITY
	
	update_stats()
	connectHurtBoxes()
	connect_main_ui_signals()
	
	if not is_connected("_has_warped_out", Globals.GAMESCREEN, "on_warp_out_end_level"):
		connect("_has_warped_out", Globals.GAMESCREEN, "on_warp_out_end_level")
		
	$Label.set_as_toplevel(true)
#	$Jump.set_as_toplevel(true)

	addPhysCollision()
#	addSightCollision()

func connect_main_ui_signals():
	connect("boost_charge_changed", main_ui, "updateBoostChargeBar")

func on_exit_level():
	for item in items:
		item.addCharge()

func add_resources(val):
	materials += val
	emit_signal("update_player_materials", materials)
	
func set_inactive():
	ready = false
	disable_col_nodes()
	set_physics_process(false)
	disableItems()
	for n in $Mounts/A.get_children():
		n.doDisable()
	for n in $ThrusterNodes.get_children():
		disableThruster(n)
		
	$Mounts.visible = false

func set_active():
	ready = true
	enableCollisionNodes()
	set_physics_process(true)
	enableItems()
	enableShield()
	setFirstWeaponActive()
	active_weapon.doSelect()
#	getActiveWeapon().doSelect()
	$Mounts.visible = true

func enableShield():
	$Mounts/A.get_child(0).doEnable()

func setFirstWeaponActive():
	var count = -1
	for wpn in $Mounts/A.get_children():
		count += 1
		if wpn.canBeSelected():
			active_weapon_index = count
			active_weapon = getActiveWeapon()
			return
	
func doSelectItem(key):
	var hits = 0
	var index = -1
	for item in items:
		index += 1
#		print(item.display)
		if item.type == 0:
			hits += 1
			if hits == key and active_item_index != index:
#				print("toggling!")
				items[active_item_index].toggle()
				active_item_index = index
				items[active_item_index].toggle()
				return
			elif hits == key and active_item_index == index:
				items[active_item_index].subPanel_Stats.showandfadeout()
#	print("no item to toggle foudn")

func selectWeapon(step):
	if not ready:
		return
#	if not getActiveWeapon().canBeUnselected():
	if not active_weapon.canBeUnselected():
		return false
	
#	getActiveWeapon().doUnselect()
	active_weapon.doUnselect()
	
	active_weapon_index += step
	if active_weapon_index > $Mounts/A.get_child_count()-1:
		active_weapon_index = 1
	elif active_weapon_index < 1:
		active_weapon_index = $Mounts/A.get_child_count()-1

	active_weapon = getActiveWeapon()
	active_weapon.doSelect()
#	getActiveWeapon().doSelect()
	
func getActiveWeapon():
	return $Mounts/A.get_child(active_weapon_index)
	
func do_unselect_all_weapons():
	for n in $Mounts/A.get_children():
		n.doUnselect()
			
func disableItemsAndWeapons():
		print("error")
	
func enableWeapons():
	for n in $Mounts/A.get_children():
		n.doEnable()
	active_weapon.doSelect()
#	getActiveWeapon().doSelect()
	
func enableItems():
	for n in $Items.get_children():
		n.doEnable()
		
func getActiveItem():
	if active_item_index >= 0: return items[active_item_index]
	return false

func doPrintFacing():
	var facing = self.rotation_degrees;
	var lookAt = rad2deg(Globals.mouse.angle_to_point(position))
	var dif = lookAt - facing
	
	print("facing: ", facing)
	print("lookAt: ", lookAt)
	print("dif: ", dif)
	
func _on_damage_taken():
	emit_signal("update_player_health", health, maxHealth)

func get_class():
	return "Player"
	
func checkForTriggers(condition):
	#print("checkForTriggers ", get_class(ww))
	for item in items:
		if item.trigger == condition:
			item.call_deferred("doUse")
			#
func can_warp_in():
	return true
	
func can_warp_out():
#	print("can_warp_out")
	if isWarping: 
		return false
	if ready and not isWarping:
		return true
	if Globals.handler_mission != null and Globals.handler_mission.is_mission_completed():
		return true
	elif Globals.handler_mission == null:
#		print("Globals.handler_mission == null")
		return true
	return false
	
func enableThruster(node):
	for n in node.get_children():
		n.emitting = true
#	node.get_node("Particle2D").emitting = true
	
func disableThruster(node):
	for n in node.get_children():
		n.emitting = false
#	node.get_node("Particle2D").emitting = false
	
func enableShifting():
	print("enableShifting")
	if isShifting or shift_cooldown > 0.0:
		return
	isShifting = !isShifting
	disable_col_nodes()
	$Sprites.hide()
	disableAllThrusterParticles()
	disable_boosting()
		
func disableShifting():
	print("disableShifting")
	if not isShifting:
		return
	isShifting = !isShifting
	enableCollisionNodes()
	$Sprites.show()
	shift_cooldown = baseStats["shift_cooldown"]
	shift_duration = baseStats["shift_duration"]

func disableAllThrusterParticles():
	disable_boosting()
	for thruster in $ThrusterNodes.get_children():
		for n in thruster.get_children():
			n.emitting = false
	
func is_boosting():
	return front_boosting or aft_boosting
	
func is_aft_boosting():
	return aft_boosting

func is_front_boosting():
	return front_boosting
	
func enable_aft_boosting():
	aft_boosting = true
	is_recharging_boost = false
#	$BoostRegen.stop()
	enableThruster($ThrusterNodes/Aft_Boost)

func disable_aft_boosting():
	aft_boosting = false
	is_recharging_boost = true
#	$BoostRegen.start()
	disableThruster($ThrusterNodes/Aft_Boost)
	
func enable_front_boosting():
	front_boosting = true
	is_recharging_boost = false
#	$BoostRegen.stop()
	enableThruster($ThrusterNodes/Front_Boost)

func disable_front_boosting():
	front_boosting = false
	is_recharging_boost = true
#	$BoostRegen.start()
	disableThruster($ThrusterNodes/Front_Boost)

func handleAimRectangle(_delta):
#	print("handleAimRectangle player")

#	var angle:int = getActiveWeapon().deviation
	var angle:int = active_weapon.deviation
	if angle == 0: 
		angle = 1
	
	var targetUp = Vector2.ZERO
	var targetDown = Vector2.ZERO
	
	var close = 200
	targetUp = Vector2(close, 0).rotated(deg2rad(angle))
	targetDown = Vector2(close, 0).rotated(deg2rad(-angle))
	$"Mounts/1/AimClose".points[0] = targetUp
	$"Mounts/1/AimClose".points[1] = targetDown
	
	var mid = 450
	targetUp = Vector2(mid, 0).rotated(deg2rad(angle))
	targetDown = Vector2(mid, 0).rotated(deg2rad(-angle))
	$"Mounts/1/AimMid".points[0] = targetUp
	$"Mounts/1/AimMid".points[1] = targetDown
		
func limit_vector_magnitude(vector: Vector2, max_y: float) -> Vector2:
	var magnitude = sqrt(vector.x * vector.x + vector.y * vector.y)
	var desired_y = clamp(vector.y, -max_y, max_y)
	var new_x = (vector.x / magnitude) * sqrt(desired_y * desired_y + vector.x * vector.x)
	var new_y = desired_y
	return Vector2(new_x, new_y)

func addItemToUI(item):
	if item.type == 0: #actives
		item.full_ui_box.get_node("Vbox").remove_child(item.UI_node)
		item.full_ui_box.get_node("Vbox").remove_child(item.subPanel_Stats)
		main_ui.get_node("Place/Bottomleft/ItemsActive/HB").add_child(item.UI_node)
		main_ui.get_node("Place/BottomleftHigher").add_child(item.subPanel_Stats)
		item.subPanel_Stats.hide()
		item.full_ui_box.queue_free()
		if active_item_index == -1:
			for n in items:
				active_item_index += 1
				if item.id == n.id:
					#active_item_index = len(items)-1
					items[active_item_index].toggle()
					break
	elif item.type == 1: #stats
#		item.full_ui_box.get_node("Vbox").grow_horizontal = 1
#		item.full_ui_box.get_node("Vbox").grow_vertical = 1
		if item.full_ui_box.is_inside_tree():
			main_ui.get_node("LootNodes").remove_child(item.full_ui_box)
		main_ui.get_node("Pause_details/MC/VBC/HBC/PC/VBC/HBC").add_child(item.full_ui_box)
		item.subPanel_Stats.show()
	elif item.type == 2: #passives actives
#		item.full_ui_box.get_node("Vbox").grow_horizontal = 1
#		item.full_ui_box.get_node("Vbox").grow_vertical = 1
		if item.full_ui_box.is_inside_tree():
			main_ui.get_node("LootNodes").remove_child(item.full_ui_box)
		main_ui.get_node("Pause_details/MC/VBC/HBC/PC/VBC/HBC").add_child(item.full_ui_box)
		item.subPanel_Stats.show()
		
func addWeapon(weapon, mount = $Mounts/A):
	if not weapon:
		return
	mount.add_child(weapon)
	weapon.active = true
	weapon.isSelected = false
	weapon.shooter = self
	weapon.makeInvisible()
	weapon.doInitUI()
	
	if weapon.UI_node:
		weapon.full_ui_box.get_node("Vbox").remove_child(weapon.UI_node)
		weapon.full_ui_box.get_node("Vbox").remove_child(weapon.subPanel_Stats)
		Globals.curScene.get_node("UI/Place/Topleft/WeaponsOverview/VB").add_child(weapon.UI_node)
		Globals.curScene.get_node("UI/Place/TopleftLower/WeaponStatsPos").add_child(weapon.subPanel_Stats)
		weapon.subPanel_Stats.hide()
	
func get_and_init_shield():
	var shield_omni = Globals.weapon_shield_omni.instance()
	shield_omni.construct(5, "Shield", baseStats.shieldStats)
	shield_omni.position = Vector2(-15, 0)
	shield_omni.connect("updateShield_UI_Nodes", main_ui, "_on_updateShield_UI_Nodes")
	shield_omni.connect("updateShieldBreakCooldown", main_ui, "_on_updateShieldBeakCooldown")
	shield_omni.shieldbar = Globals.UI.get_node("Bars/Panel/VBox/CC_HealthShield/VBox/Bar_Shield")
	return shield_omni
	
func set_armaments():
	
	var weapons = []
	weapons.append(get_and_init_shield())
	weapons.append(Globals.getWeaponBase("autocannon"))
#	weapons.append(Globals.getWeaponBase("Laserblaster_1"))
#	weapons.append(Globals.getWeaponBase("Laserblaster_2"))
#	weapons.append(Globals.getWeaponBase("Nukelauncher"))
#	weapons.append(Globals.getWeaponBase("Player Rail"))
	
	for n in weapons:
		Globals.set_faction(n, faction)
		n.do_init_weapon()
		addWeapon(n)
	
#	addWeapon(Globals.getWeaponBase("Mace"))
#	addWeapon(Globals.getWeaponBase("Twin Autocannon"))
#	addWeapon(Globals.getWeaponBase("Scattergatling+"))
#	addWeapon(Globals.getWeaponBase("Player Rail"))
#	addWeapon(Globals.getWeaponBase("Burstblaster")) 
#	addWeapon(Globals.getWeaponBase("Hvy Autocannon"))
#	addWeapon(Globals.getWeaponBase("Expl. Autocannon"))
#	addWeapon(Globals.getWeaponBase("Torpedolauncher"))
#	addWeapon(Globals.getWeaponBase("Swarmlauncher"))

	
func addStartingItems():
##	addItem(Globals.getItemBase("Nearfield Deflector"))
#	return
#	addItem(Globals.getItemBase("Reactive Armor"))
#	addItem(Globals.getItemBase("Health UP Shield DOWN"))
	addItem(Globals.getItemBase("Conv. Bomb Rack (A)"))
#	addItem(Globals.getItemBase("Conv. Bomb Rack (P)"))
#	addItem(Globals.getItemBase("Missile Pod (P)"))
#	addItem(Globals.getItemBase("Counterbarrage System"))
	
#	addItem(Globals.getItemBase("Orbital Strike: Beam (A)"))
	
	
#	addItem(Globals.getItemBase("Minelayer (P)"))
#	addItem(Globals.getItemBase("Hail Support: Fighter"))
#	addItem(Globals.getItemBase("Reactive Armor"))
#	addItem(Globals.getItemBase("Orbital Strike (Arty)"))
#	pass
#	addItem(Globals.getItemBase("Counterbarrage System"))
#	addItem(Globals.getItemBase("Nearfield Deflector"))
#	addItem(Globals.getItemBase("Orbital Strike (Beam)"))
#	for n in items:
#		print("#", n.id)
#		print("stacks: ", n.result[0].stacks)
#
#	items[0].result[0].stacks = 5
	
		
		
#	items[0].full_ui_box.queue_free()
#	items[0].UI_node.queue_free()
#	items[0].subPanel_Stats.queue_free()
#	items[0].full_ui_box = null
#	items[0].setQuality(1)
#	items[0].setQuality(2)
#	items[0].setQuality(0)
#	items[0].setQuality(-2)
#	items[0].doInitUI()
#	addItemToUI(items[0])
#	addItem(Globals.getItemBase("Conv. Bomb Rack"))
#	addItem(Globals.getItemBase("Missile Pod"))
#	addItem(Globals.getItemBase("Conv. Bomb Rack"))
#	addItem(Globals.getItemBase("Hail Support: Frigate"))
#	addItem(Globals.getItemBase("Health UP Shield DOWN"))

#	for n in items:
#		print("#", n.id)
#		print("stacks: ", n.result[0].stacks)

#	get = "Health+Shield+"
#	get = "Orbital Strike (Beam)"
#	get = "Orbital Strike (Arty)"
#	get = "Hail Support: Fighter"
#	item = Globals.getItemBase(get)
#	item.quality = 2
#	item.initQuality()
#	addItem(item)

func update_stats():
	set_base_stats()
	maxHealth = baseStats.maxHealth
	boost_max_charge = baseStats.boost_max_charge
	
	for item in items:
		if item.trigger == "":
			for n in item.result:
				if n.prop in self and "isStat" in n and n.isStat == true:
					if n.amount != 0:
						#print(entry)
						match n.modType:
							"flat":
								self[n.prop] += n.amount
							"pct":
								self[n.prop] *= n.amount
	 
	maxHealth = max(1, maxHealth)
	health = min(health, maxHealth)
	
	emit_signal("update_player_health", health, maxHealth)
	main_ui.updateBoostChargeProps()
	emit_signal("boost_charge_changed", boost_charge, boost_max_charge)
#	main_ui.updateBoostChargeBar(boost_charge, boost_max_charge)
	
	update_shield_stats()
	
	
func update_shield_stats():
	var shield = get_shield_weapon()
	if not shield: return
	
	#shield.set_shield_base_stats()
	var shieldStats = baseStats.shieldStats
	
	for item in items:
		if item.trigger == "":
			for n in item.result:
				if n.prop in shieldStats and "isStat" in n and n.isStat == true:
					if n.amount != 0:
						#print(entry)
						match n.modType:
							"flat":
								shieldStats[n.prop] += n.amount
							"pct":
								shieldStats[n.prop] *= n.amount
								
	for n in shieldStats:
		shield[n] = shieldStats[n]
	
	shield.updateShield()
	
	
	
func xupdate_shield_stats():
	var shield = get_shield_weapon()
	if not shield: return
	shield.set_shield_base_stats()
	
	for item in items:
		if item.trigger == "":
			for n in item.result:
				if n.prop in shield and "isStat" in n and n.isStat == true:
					if n.amount != 0:
						#print(entry)
						match n.modType:
							"flat":
								shield[n.prop] += n.amount
							"pct":
								shield[n.prop] *= n.amount
	 
	
	shield.updateShield()
	
func reInitItems():
	for n in player.items:
		n.doInit()

func checkAggro(shooterObj):
	return
	
func handle_weapons(_delta):
#	print("handle_weapons")
	if Input.is_action_pressed("fire"):
#		var weapon = getActiveWeapon()
#		if weapon and weapon.can_fire():
#			weapon.do_fire(null)
		
		if active_weapon and active_weapon.can_fire():
			active_weapon.do_fire(null)

	
func handleItems(_delta):
	return
	
func init_debug_menu_entry():
	return
	
func update_debug_menu_entry():
	return
	
func updateDebugList():
	return
	
func handleControlNodes():
	return

func initSteering():
	return

func setMass():
	mass = 20.0
	
func kill():
	return
	
func bound_process(_delta):
	position.x = clamp(position.x, 5, Globals.WIDTH -5)
	position.y = clamp(position.y, 5, Globals.ROADY -5)
	gravity_vec = Vector2.ZERO
	
#	print(position.y)

	if Globals.curScene.name != "Intermission":
		if time_since_ground_smoke > 0.1 and accel.length():
			time_since_ground_smoke = 0.0
			var smoke = Globals.SMOKE_GROUND.instance()
			Globals.curScene.get_node("Various").add_child(smoke)
			smoke.position = position + Vector2(sign(velocity.x) * 15, 0)
			smoke.emitting = true
		else: time_since_ground_smoke += _delta
		
		if position.y == Globals.ROADY - 5:
			if time_since_ground_dmg > 0.3:
				time_since_ground_dmg = 0.0
		#
				var ram = Globals.curScene.get_node("Various/Boundary").getRamDamage()
				ram.global_position = global_position + Vector2(0, 10)
				ram.velocity = Vector2(0, -10)

				take_damage(ram, 3)
				ram.postImpacting()
			else: time_since_ground_dmg += _delta

func _on_BoostRegen_timeout():
	is_recharging_boost = true
	
func getStatByName(key):
	match key:
		"": return ""
		"maxHealth": return get(key)
		"maxShield": if get_shield_weapon(): 
			return get_shield_weapon().maxShield
		"healthRegenTime": return get(key)
		"shieldBreakTime":  if get_shield_weapon(): 
			return str("%.1f" % get_shield_weapon().shieldBreakTime)
		"shieldRegenTime":  if get_shield_weapon():
			return str("%.1f" % get_shield_weapon().shieldRegenTime)
		"enginePower": return get(key)
		"boost_charge": return str("%.1f" % get(key))
		"boost_max_charge": return str("%.0f" % get(key))
		"boost_power": return str("%.1f" % get(key))
		"agility": return str("%.1f" % get(key))
		"materials": return get(key)
	return "null"
	
func setShieldBarHealth():
	if shieldbar == null:
		return
	shieldbar.value = self.shield
	shieldbar.max_value = self.maxShield
	if shieldbar.has_node("Value"):
		shieldbar.get_node("Value").text = str(round(self.shield), " / ", self.maxShield)
