extends Mission_Base
class_name Mission_Shop

const mission_time:float = 300.0
const time_until_player_arrives:float = 1.0


func _ready():
	pass
	
func _physics_process(delta):
	pass
	
func set_base_props():
	code = "SHOP"
	title = "Shopping title"
	difficulty = 0
	reward = 0
	desc = "Shopping desc."
	
func do_setup_player_for_mission():
	Globals.curScene.readyPlayer()
	Globals.PLAYER.position = Vector2(Globals.WIDTH/2, Globals.HEIGHT/2)
	Globals.PLAYER.setup_delayed_warp_in(time_until_player_arrives)
	Globals.set_camera_to(Globals.PLAYER)
	
func mission_final_setup_self():
	do_init(mission_time)
	do_setup_player_for_mission()
	do_setup()
	Globals.PLAYER.connect("_has_warped_in", self, "do_start_mission")
	
func set_level_gravity():
	Globals.BASEGRAVITY = Vector2(0, 0)

func do_init(init_time):
	maxTime = init_time
	timeRemain = init_time
	
func do_setup():
	spawnRewardCrates()
	
func do_start_mission():
	print("do_start_mission")
	missionState = M_State.ACTIVE
	Globals.UI.update_on_start_mission(self)
	
#	handler_s.increase_difficulty(15)
	handler_s.connect_debug_diffi_ui_in_game()
#	handler_s.do_enable()

func spawnRewardCrates():
	var xBorder = 150
	var width = Globals.SCREEN.x - xBorder*2
	var maxPerRow = 3
	var amount = 4

	var count = 0
	for n in amount:
		count += 1
		
		var tPos:Vector2 = getBoxPos(count)
		
		var x = xBorder + (width / (amount+1) * count)
		var y = 300

		var node = Position2D.new()
		var box = Globals.CURRENCY_BOX.instance()
		node.add_child(box)
		Globals.curScene.get_node("Neutral_Units").add_child(node)
		#$Neutral_Units.add_child(node)
		box.do_init_unit()
#		box.addHealthLabel()
#		box.get_node("ControlNodes/Health_Label/Label").text = str("Cost: ", box.cost)
		node.position = tPos
#		box.kill()


		var label = Globals.TEXT_LABEL.instance()
		label.name = "Cost_Label"
		label.offset = Vector2(0, 0)
		label.rect_position.y = 75
		label.get_node("CenterContainer/Label").text = str(box.cost)
		box.get_node("ControlNodes").add_child(label)


func getBoxPos(index):
	
	var xBorder = 150
	var width = Globals.SCREEN.x - xBorder*2
	var maxPerRow = 3
	var amount = 4

	var x = xBorder + (width / (amount+1) * index)
	var y = 300
	
	return Vector2(x, y)
