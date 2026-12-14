extends "res://ui/PanelItemStats.gd"

var ticks = int(1)
var update_interval_left:float
const UPDATE_INTERVAL:float = 0.1

func _ready():
	update_interval_left = UPDATE_INTERVAL
	
func _physics_process(delta):
	update_interval_left -= delta
	if update_interval_left <= 0.0:
		update_interval_left = UPDATE_INTERVAL
		update_player_stats()


func update_player_stats():
#	print("update_player_stats")
#	var keys = ["Acceleration", "Velocity", "Boost", "BoostCharge", "Position", "Rotation". "Dist", "Mouse"]
#	$VBox/VBox_Traits.get_node("rowAccel/value").text = str(round(player.accel.length()))
	$VBox/VBox_Traits.get_node("row_Accel/value").text = str(round(player.thrust_accel))
	$VBox/VBox_Traits.get_node("row_Max/value").text = str(round(player.max_speed))
	$VBox/VBox_Traits.get_node("row_Drag/value").text = str("%.2f" % player.drag_coefficient)
	$VBox/VBox_Traits.get_node("row_Velocity/value").text = str(round(player.velocity.length()))
	$VBox/VBox_Traits.get_node("row_Boost/value").text = str(player.is_boosting())
#	$VBox/VBox_Traits.get_node("rowBoostCharge/value").text = str(player.boost_charge)
	$VBox/VBox_Traits.get_node("row_BoostCharge/value").text = str("%.0f" % player.boost_charge)
	$VBox/VBox_Traits.get_node("row_Position/value").text = str(int(player.global_position.x), " / " , int(player.global_position.y))
	$VBox/VBox_Traits.get_node("row_Rotation/value").text = str(int(player.rotation_degrees))
	$VBox/VBox_Traits.get_node("row_ShiftCooldown/value").text = str("%.2f" % player.shift_cooldown)
	$VBox/VBox_Traits.get_node("row_ShiftDuration/value").text = str("%.2f" % player.shift_duration)
	$VBox/VBox_Traits.get_node("row_Dist/value").text = str(int(player.position.distance_to(Globals.MOUSE)))
	$VBox/VBox_Traits.get_node("row_Mouse/value").text = str(round(Globals.MOUSE.x)) + " / " + str(round(Globals.MOUSE.y))
	$VBox/VBox_Traits.get_node("row_Grav/value").text = str(round(player.gravity_vec.x)) + " / " + str(round(player.gravity_vec.y))

