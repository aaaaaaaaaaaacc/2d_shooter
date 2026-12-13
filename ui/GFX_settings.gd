extends HBoxContainer

onready var res = $Resolution
onready var zoom = $Zoom
signal resolutionChange
signal zoomChange

func _ready():
	init_resolution()
	connectResolutionChange()
	connectZoomChange()
	pass
	
func _init():
	pass
	
func init_gfx_scene():
	pass
		
func connectResolutionChange():
	if not is_connected("resolutionChange", Globals, "_on_resolution_change"):
		connect("resolutionChange", Globals, "_on_resolution_change")

func disconnectResolutionChange():
	if is_connected("resolutionChange", Globals, "_on_resolution_change"):
		disconnect("resolutionChange", Globals, "_on_resolution_change")
		
func connectZoomChange():
	if not is_connected("zoomChange", Globals, "_on_zoom_change"):
		connect("zoomChange", Globals, "_on_zoom_change")

func disconnectZoomChange():
	if is_connected("zoomChange", Globals, "_on_zoom_change"):
		disconnect("zoomChange", Globals, "_on_zoom_change")

func _on_Resolution_item_selected(index):
	var pick = Globals.reso_options[index]
	Globals.SCREEN = pick
	emit_signal("resolutionChange")
	return
	
	if Globals.SCREEN != pick:
		Globals.SCREEN = Globals.reso_options[index]
		emit_signal("resolutionChange")
#		Globals.set_resolution()
#		get_tree().set_screen_stretch(SceneTree.STRETCH_MODE_2D, SceneTree.STRETCH_ASPECT_EXPAND, Globals.SCREEN)
	
func _on_Zoom_item_selected(index):
	var pick:float = Globals.zoom_options[index]
	Globals.ZOOM = Vector2(pick, pick)
	emit_signal("zoomChange")
	return
	
	if Globals.ZOOM != Vector2(pick, pick):
		Globals.set_zoom(Vector2(Globals.zoom_options[index], Globals.zoom_options[index]))
		emit_signal("zoomChange")

func _on_Fullscreen_pressed():
	OS.window_fullscreen = !OS.window_fullscreen

func init_resolution():
	var index:int = -1
	for option in Globals.reso_options:
		index += 1
		var string = str(option.x, " x ", option.y)
		$Resolution.add_item(string)
		if Globals.SCREEN == option:
			$Resolution.selected = index

	index = -1
	for i in Globals.zoom_options:
		index += 1
		$Zoom.add_item(str(i))
		if Globals.ZOOM == Vector2(i, i):
			$Zoom.selected = i

	_on_Resolution_item_selected($Resolution.selected)
	_on_Zoom_item_selected($Zoom.selected)
	#Globals._on_resolutionChange()

func check_zoom_sync():
#	intget_item_at_position(position: Vector2, exact: bool = false
#	get_item_count() cons
	
	for i in $Zoom.get_item_count():
		var string = $Zoom.get_item_text(i)
#		print(string)
		if string == str(Globals.ZOOM.x):
#			print("ding")
			$Zoom.selected = i
			return
		
#	index = -1
#	for i in Globals.zoom_options:
#		index += 1
#		$Zoom.add_item(str(i))
#		if Globals.ZOOM == Vector2(i, i):
#			$Zoom.selected = i
