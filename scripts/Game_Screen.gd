extends Node2D

var cur_lvl_number:int

#var stage0 = preload("res://scenes/Stage_0.tscn")
#var intermission = preload("res://scenes/Intermission.tscn")
#var map = preload("res://scenes/Map.tscn")

func _ready():
	Globals.GAMESCREEN = self
	Globals.set_resolution()

func start_new_game():
	init_handlers()
	init_ui()
	init_map_scene()
	
func start_new_mission_by_name(name):
	init_handlers()
	init_ui()
	
	var node = Globals.MAP_NODE.instance()
	node.do_init(
		"test",
		"test",
		Vector2(0, 0),
		-1,
		0,
#		Globals.handler_mission.get_mission_by_name("mission_protect_cargo_hauler")
#		Globals.handler_mission.get_mission_by_name("mission_survive_time")
		Globals.handler_mission.get_mission_by_name(name),
		"Stage_0"
	)
	
	if name == "mission_shop":
		node.base_stage = "Intermission"
	
	start_new_mission(node)

func init_handlers():
	print("init_handlers")
	Globals.handler_mission.do_bare_setup()
	Globals.handler_spawner.do_bare_setup()
#	Globals.handler_spawner.do_disable()
#	Globals.handler_mission.set_obj()

func init_ui():
	if Globals.UI == null:
		print("init_ui")
		Globals.UI = load("res://ui/UI.tscn").instance()
		
func init_map_scene():
	print("init_map_scene")
	Globals.MAP_SCENE = load("res://scenes/Map.tscn").instance()
	$Menu_BG.add_child(Globals.MAP_SCENE)

func start_new_mission(map_node:Map_Node):
	print("start_new_mission")
	
#	check()
	if  map_node:
		map_node.mission_class.logic.print_props()
		Globals.handler_spawner.mission_unit_data = map_node.mission_class.logic.unit_data
		print("__________")
		print("do start mission")
		
		instantiate_basestage_scene(map_node)
		
		Globals.curScene.get_node("Objective_Scene").add_child(map_node.mission_class)
		Globals.curScene.add_child(Globals.UI)
		
		Globals.GAMESCREEN.add_child(Globals.curScene)
		Globals.curScene.setupLevel()
		Globals.GAMESCREEN.get_node("Menu_BG").hide()
		
		Globals.handler_mission.mission_node = map_node
		Globals.handler_mission.do_enable()
		
		map_node.mission_class.logic.mission_final_setup_self()

func instantiate_basestage_scene(map_node):
	print("instantiate_basestage_scene")
	Globals.curScene = load(str("res://scenes/", map_node.base_stage, ".tscn")).instance()
	Globals.curScene.name = "Level"
	
func check():
	print("l: ", Globals.UI.get_node("Place/Topleft/WeaponsOverview/VB").get_child_count())

func on_warp_out_end_level():
	print("on_warp_out_end_level")
	
	if Globals.MAP_SCENE != null:
		Globals.MAP_SCENE.selected_node.mission_class.logic.set_mission_condition_success()

	
#	for n in Globals.curScene.get_node("Enemy_Units").get_children():
##		if n.is_target:
##			n.unmark_as_target()
#		n.queue_free()
#
#	for n in Globals.curScene.get_node("Neutral_Units").get_children():
##		if n.is_target:
##			n.unmark_as_target()
#		n.queue_free()
		
		
		
	Globals.handler_mission.terminate_remains_on_mission_scene_end()
	Globals.PLAYER.on_exit_level()
	Globals.PLAYER.unload_items()
	Globals.handler_spawner.do_disable()
	Globals.handler_mission.do_disable()
	
	Globals.curScene.get_node("Player_Pos").remove_child(Globals.PLAYER)
	Globals.UI.get_node("Pause_details/MC/VBC/PC/HBC2/GFX_settings").disconnectResolutionChange()
	Globals.UI.get_node("Pause_details/MC/VBC/PC/HBC2/GFX_settings").disconnectZoomChange()
	
	Globals.UI.reset_ui_ai_debug_list()
	Globals.curScene.remove_child(Globals.UI)
	Globals.curScene.queue_free()
	
	
	for n in Globals.UI.get_node("LootNodes").get_children():
		n.queue_free()
	for n in Globals.UI.get_node("POI/actives").get_children():
		n.queue_free()
		
	Globals.GAMESCREEN.get_node("Menu_BG").show()
	
	call_deferred("return_to_map")
	

func return_to_map():
	print("return to map")
	
	if Globals.MAP_SCENE != null:
		Globals.MAP_SCENE.do_progress()
	
