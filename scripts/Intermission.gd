extends Base_Level
class_name Intermission

func _ready():
	pass
	
func set_level_number():
	Globals.GAMESCREEN.cur_lvl_number = 0
	level_type = 0

func setupLevel():
	.setupLevel()
	$UI.hideMissionUI()
	$UI.hideAIUI()
	player.add_resources(500)
	#spawnRewardCrates()
	player.position = Vector2(Globals.WIDTH/2, Globals.HEIGHT*0.7)
	print(player.position)
	
func handleLevelStartZooming():
#	set_zoom(Vector2(2.0, 2.0))
	Globals.set_zoom(Vector2(0.1, 0.1))
	Globals.do_zoom(Vector2(1.0, 1.0), 3.0)

func set_stage_dimensions():
	Globals.WIDTH = Globals.SCREEN.x
	Globals.HEIGHT = Globals.SCREEN.y
	Globals.ROADY = Globals.HEIGHT
	Globals.MUDY = Globals.HEIGHT
	
func get_level_gravity():
	return Vector2.ZERO

func createRoadMud():
	return

func placeClouds(amount):
	return

func placeMountains(amount, scaleMulti, layer):
	return

func placeBuildings():
	return

func instance_Spawner():
	return

func instance_MissionHandler():
	return

func set_boundary(): 
#	print("intermission set_boundary_red")
	$Various/Boundary/Node2D/A.shape.a = Vector2(0, 0)
	$Various/Boundary/Node2D/A.shape.b = Vector2(Globals.SCREEN.x, 0)
	$Various/Boundary/Node2D/B.shape.a = Vector2(Globals.SCREEN.x, 0)
	$Various/Boundary/Node2D/B.shape.b = Vector2(Globals.SCREEN.x, Globals.SCREEN.y - 10)
	$Various/Boundary/Node2D/C.shape.a = Vector2(Globals.SCREEN.x, Globals.SCREEN.y - 10)
	$Various/Boundary/Node2D/C.shape.b = Vector2(0, Globals.SCREEN.y - 10)
	$Various/Boundary/Node2D/D.shape.a = Vector2(0, Globals.SCREEN.y - 10)
	$Various/Boundary/Node2D/D.shape.b = Vector2(0, 0)
	
#	for n in $Various/Boundary/DmgNormal.get_children():
#		print(n.shape.a)
#		print(n.shape.b)

func get_class():
	return "Intermission"
	
func createBG_Plains():
	return
	
func createBG_Mountains():
	return

func create_background():
	createMainRect(Color())
	
	$HyperspacePart.position = Vector2(-100, Globals.HEIGHT/2)
	$HyperspacePart.process_material.emission_box_extents.y = Globals.HEIGHT/2 + 100
	
	#BG/Para_Test.queue_free()

#	var b = getColorRect("b", Color(0, 0, 0, 1), Vector2(0, 0), Vector2(Globals.WIDTH, Globals.HEIGHT))
#	b.set_mouse_filter(2)
#	$ParallaxLayer/BackgroundA/Pos.add_child(b)
#	var a = getColorRect("a", "000c5e", Vector2(25, 25), Vector2(Globals.WIDTH-50, Globals.HEIGHT-50))
#	a.set_mouse_filter(2)
#	$ParallaxLayer/BackgroundB/Pos.add_child(a)

func createMainRect(baseColor:Color):
	var rect = TextureRect.new()
	rect.name = "TextureRect"
	#rect.rect_size = Vector2(Globals.WIDTH, Globals.HEIGHT)
	var tex = GradientTexture2D.new()
	tex.width = Globals.SCREEN.x
	tex.height = Globals.SCREEN.y
	tex.width = 2560
	tex.height = 1440
	tex.fill_from = Vector2(0, 1)
	tex.fill_to = Vector2(0, 0)

	var grad = Gradient.new()

	var colors = PoolColorArray()
	colors.append(Color(0, 0.015442, 0.085938))
	colors.append(Color(0, 0.048431, 0.269531))
	colors.append(Color(0, 0.015442, 0.085938))

	var floats = PoolRealArray()
	floats.append(0.0)
	floats.append(0.5)
	floats.append(1)

	grad.offsets = floats
	grad.colors = colors
	tex.gradient = grad
	rect.texture = tex

	$BG/CanvasLayer_Back/MainRectPos.add_child(rect)
#	$BG/Parallax_Clouds/MainRectPos.add_child(rect)
	rect.set_mouse_filter(2)
	
#func handleLevelStartZooming():
#	set_zoom(Vector2(2.0, 2.0))
#	set_zoom(Vector2(0.1, 0.1))
#	do_zoom(Vector2(1.0, 1.0), 2.0)
	
func init_camera_from_stage():
	
	Globals.camera = $CamA
	
	$CamA.limit_left = -200
	$CamA.limit_top = -200
	$CamA.limit_right = Globals.SCREEN.x + 200
	$CamA.limit_bottom = Globals.SCREEN.y + 200
	$CamA.limit_left = 0
	$CamA.limit_top = 0
	$CamA.limit_right = Globals.SCREEN.x
	$CamA.limit_bottom = Globals.SCREEN.y

func getBoxPos(index):
	
	var xBorder = 150
	var width = Globals.SCREEN.x - xBorder*2
	var maxPerRow = 3
	var amount = 4

	var x = xBorder + (width / (amount+1) * index)
	var y = 300
	
	return Vector2(x, y)
#
func _on_resolutionChange():
	print("interm _on_resolutionChange")
	
	var oldRes = Globals.SCREEN
	
	._on_resolutionChange()
	init_camera_from_stage()
	set_boundary()
	create_background()
	
	reposLoot()
	
func reposLoot():
	
	var xBorder = 150
	var width = Globals.SCREEN.x - xBorder*2
	var maxPerRow = 3
	var amount = 6

	var count = 0
	for node in $Neutral_Units.get_children():
		count += 1
		
		var x = xBorder + (width / (amount+1) * count)
		var y = 150
		var n = node.get_child(0)
		node.position = getBoxPos(count)
#		Vector2(x, y)
		if n.loot.full_ui_box != null:
			n.loot.full_ui_box.rect_global_position = Vector2(n.global_position.x -n.loot.full_ui_box.rect_size.x/2 , n.global_position.y -n.loot.full_ui_box.rect_size.y/2)
	
#		print("Box ", count, ", position: ", node.position)
		
	
#	var newRes = Globals.SCREEN
#
#	var playerpos = player.global_position
#
#	player.global_position = playerpos / newRes * oldRes
		
		
func draw_boundary():
	var thick = 3
	draw_rect(Rect2(Vector2(1, 1), Vector2(Globals.SCREEN.x, Globals.SCREEN.y -5)), Color(1, 0, 0, 1), false, thick, false)
