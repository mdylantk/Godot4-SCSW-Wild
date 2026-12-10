class_name Fishing_Pond_Map extends Canvas_Scene

#TODO: this whole system may need to be rebuilt. the logic is split between two
#spots where this handles the ai, rendering, and input while the other kind of handles
#the other parts. should have this self contain and if events needs to be listen too,
#then have the state be pair with an event object/resource to listen too
#or let state have it handle the events(either have the state static like or keep it dynamic)
signal catched(fish_data:Dictionary)
signal missed(vaild:bool) #return true if catch was in water, else false
signal canceled()


@export var water_atlas_coords : Vector2i
@export var default_fish_atlas_coords : Vector2i
@export var rare_fish_atlas_coords : Vector2i
@export var fish_update_rate : float = 0.1
@export var default_fish_move_rate : float = 0.1
#TODO: should there be a min and max fish rate by default?
#@export var rare_fish_move_chance : float = 0.3
@export var player_atlas_coords : Vector2i
@export var player_coords : Vector2i

@export var fishing_distance : float = 6

@export var ui_state : UI_State = UI_State.get_default_instance()
			
@export var player_state : Player_State = Player_State.get_default_instance()

@onready var cursor = %Cursor

#TODO: Maybe call this in the ready or make sure it calls the needed logic
var state : Pounce_Fishing_State = Pounce_Fishing_State.new()

#NOTE: dose not always disable collsion on load.
#either attach to a diffrent viewport or have it run a similar logic flow
#on ready
var running : bool = false :
	set(value):
		if running == value:
			#running all the time was causing pausing to break
			return
		running = value
		running_changed()
		
var active_fish : Array[Dictionary]

#NOTE:this may need a rename? mouse_state is action state(of the cursor)
var mouse_state: int = 0
#NOTE: this mean to ignore mouse movement
var mouse_mode: bool = true

func on_start():
	for count in range(randi_range(5,15)):
		var pick_fish_data : Dictionary = state.pick_fish()
		var layer = 1
		var move_rate = randf_range(.001,0.3)
		var picked_coords = get_water_coords().pick_random()
		if pick_fish_data.get("pick") == null:
			break
			#TODO: decide on a number for default rarity. also should not happen
			#but should handle it incase it dose to help detect it
		layer = pick_fish_data.get("rarity",0)
		if layer >= 3: 
			layer = 3
			move_rate = randf_range(.5,1)
		add_fish(picked_coords, default_fish_atlas_coords, layer,
			{"move_rate":move_rate,"pick_fish_data":pick_fish_data}
		)
		resume()

#NOTE: mouse_state = -1 is to prevent input untill a fresh press

#due to the logic in running only triggerng if it change, state may
#not be the same. this can be called to fix it. also the state change
#will be moved here instead of running setter
func running_changed():
	if running:
		#Input.mouse_mode = ui_state.unfocus_mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		#Input.mouse_mode = ui_state.focus_mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	#TODO: handle player input diffrently either use a signal or something built in
	ui_state.enable_player_input = !running
	#for layer_id in get_layers_count():
		
	#	set_layer_enabled(layer_id,running)
	%Ground.enabled = running
	%"Common Fish".enabled = running
	%"Uncommon Fish".enabled = running
	%"Rare Fish".enabled = running
	#TODO: try to use open() and close() from canvas_scene
	#this would make it easier to listen to without guessing
	#why visiblity was changed
	visible = running

func pause():
	running = false

func resume():
	fish_update()
	mouse_state = -1
	#below is a failsafe incase input breaks
	#though the logic to handle it may be faulty if input bugs out

func catch_missed(vaild:bool = false):
	if vaild == true:
		ui_state.send_notifcation.emit("Failed to catch a fish.")
		#General_Events.send_notifcation("Failed to catch a fish.")
		state.missed.emit()
		end()
	else:
		end(true)

#NOTE: Start() may be redundent? but also easier to understand
#TODO: look to see how to make start and resume to be diffrent
#func start():
#	fish_update()

#NOTE: This is overriding canvas scene end(). could add super()
#but will need to make sure it wont break it
func end(is_canceled:bool = false):
	clear_fish()
	mouse_state = -1 
	if state.action_state:
		#state.action_state.is_canceled = is_canceled
		#NOTE: using the action to end instead of the state. may rename the state end
		#to _end since it is more of an helper for the action to end the state and 
		#emit the proper signals. also could remove end and use the signal
		state.action_state.action.end(state.action_state,is_canceled)
		state.action_state = null
	state.end.emit()

func cancel():
	state.canceled.emit()
	#canceled.emit()
	end(true)

func get_water_coords() -> Array[Vector2i]:
	return %Ground.get_used_cells_by_id(-1, water_atlas_coords)
	#return get_used_cells_by_id(0, -1, water_atlas_coords)

func fish_update():
	if running : return #this should only one once
	else: running = !active_fish.is_empty() #but if not running, set to true so the logic starts
	while running:
		if active_fish.is_empty():
			running = false
			print("ending fish update")
			return #breaks the cycle, but running need to be set false first
		#NOTE, the pause check is why a timer handler may be useful. it can pause 
		#timers. also there may or may not be a timer singleton. if so, that may be use
		#instead of making one.
		for fish_id in range(active_fish.size()):
			var fish = active_fish[fish_id]
			move_fish(fish)
		#await Timers.sleep(fish_update_rate)
		await get_tree().create_timer(fish_update_rate,false).timeout

func get_tilemap_layer(index:int)->TileMapLayer:
	match index:
		0:
			return %Ground
		1:
			return %"Common Fish"
		2: 
			return %"Uncommon Fish"
		3:
			return %"Rare Fish"
	return null

func move_fish(fish_data:Dictionary):
	if fish_data["move_rate"] >= randf():
		var coords = fish_data["coords"]
		var atlas_coords = fish_data["atlas_coords"]
		var layer = fish_data["layer"]
		var nearby_tiles = %Ground.get_surrounding_cells(coords)
		nearby_tiles.shuffle()
		while !nearby_tiles.is_empty():
			var picked_coord = nearby_tiles.pop_back()
			var picked_tile = %Ground.get_cell_atlas_coords(picked_coord)
			if picked_tile == water_atlas_coords:
				var tilemap_layer := get_tilemap_layer(layer)
				tilemap_layer.set_cell(coords,-1)
				tilemap_layer.set_cell(picked_coord, 0, atlas_coords)
				fish_data["coords"] = picked_coord
				return
				
		
#NOTE: could use a resource, but dictionary quicker for the protype
func add_fish(coords:Vector2i, atlas_coords:Vector2i = default_fish_atlas_coords,
	layer:int = 1, data:Dictionary = {}
	):
	
	var fish_data = {
		"coords":coords,
		"atlas_coords":atlas_coords,
		"layer": layer,
		"move_rate": default_fish_move_rate,
		"type": null
	}
	for key in data:
		#will loop the data since it should not be bloated down
		fish_data[key] = data[key]
		
	active_fish.append(fish_data)
	var tilemap_layer := get_tilemap_layer(fish_data["layer"])
	tilemap_layer.set_cell(fish_data["coords"], 0, fish_data["atlas_coords"])

func clear_fish():
	for fish in active_fish:
		var coords = fish["coords"]
		var layer = fish["layer"]
		var tilemap_layer := get_tilemap_layer(layer)
		tilemap_layer.set_cell(coords,-1)
	active_fish.clear()
	running = false

func _process(_delta):
	
	if active_fish.is_empty():
		pause()

	#NOTE: if mouse is release when pause, the state get mess up
	#either have this not pause, but disable input...or find a way to fix the state
	#like maybe see if pause have a setter type of listerner
	if running:
		
		var movement_input = Vector2(
			Input.get_axis("Left", "Right"),Input.get_axis("Forward","Back")
			).normalized()
		if movement_input != Vector2.ZERO && cursor != null:
			update_cursor_position(cursor.position + movement_input*2)
		#TODO: mouse states should be delay a tick, not check often
		#then safty check can run here or on a slower tick
		#mouse state 2 the only one that need logic run overtime
		if !Input.is_action_pressed("Accept") && mouse_state > 0 && mouse_state < 3:
			#if accept not press when mouse_state is not 0, then that means
			#the state is invaild. Might mess with just release
			mouse_state = 0
			cursor.value = 0
		
		elif mouse_state == 2:
			if cursor.value < 80: #cursor.max_value:
			#unable to use float for value so may need to stor value as float
			#and add when >= than 1. also could add a timer
			#then update when at 1
				cursor.value += 1
		elif mouse_state == 1:
			mouse_state = 2
		elif mouse_state == 3:
			mouse_state = 0
			
func process_catch(fish_data:Dictionary):
	if !fish_data.is_empty():
		var fish_type:Item_Type = fish_data["pick_fish_data"]["pick"] as Item_Type
		var new_fish_item : Item = null
		if fish_type:
			new_fish_item  = Item.new(fish_data["pick_fish_data"]["pick"])
			if fish_type as Fish_Item_Type:
				new_fish_item.set_metadata(
					'size',randf_range(fish_type.min_size,fish_type.max_size)
				)
			player_state.fish_log.add_fish_to_log(
				new_fish_item.type_uid,
				new_fish_item.amount,
				new_fish_item.metadata.get('size')
			)
		else:
			print_debug('Picked fish is not an item type')
		
		player_state.add_item(new_fish_item)

		ui_state.send_notifcation.emit("Acquired "+ fish_type.display_name)
		
		if fish_data["pick_fish_data"]["rarity"] < 3:
			var total_fish_caught = player_state.get_score("common_fish_caught")
			player_state.set_score("common_fish_caught",total_fish_caught + 1)
			player_state.fish_log.score += 1
		else:
			var total_rare_fish_caught = player_state.get_score("rare_fish_caught")
			player_state.set_score("rare_fish_caught",total_rare_fish_caught + 1)
			player_state.fish_log.rare_score += 1
	
			
func catch_fish(coords:Vector2i):
	if coords == Vector2i(24,25):
		cancel()
	var vaild_coords :Array[Vector2i] = [Vector2i(1,0),Vector2i(1,1),
	Vector2i(0,1), Vector2i(-1,1), Vector2i(-1,0),Vector2i(-1,-1), 
	Vector2i(0,-1), Vector2i(1,-1)
	]
	var caught_fish_layer:int = -1
	var caught_fish_coords:Vector2i = Vector2i(-1,-1)
	vaild_coords.shuffle()
	vaild_coords.push_front(Vector2i(0,0))
	#print(vaild_coords)
	for index in range(vaild_coords.size()):
		#print(index)
		var picked_coords = coords + vaild_coords[index]
		var picked_tile = %Ground.get_cell_atlas_coords(picked_coords)
		if picked_tile == water_atlas_coords:
			for layer in range(4):
				var tilemap_layer := get_tilemap_layer(layer)
				if layer > 0:
					var fish = tilemap_layer.get_cell_atlas_coords(picked_coords)
				#TODO: could look for fish and check it. then if fish cought
				#loop the active fish untill vaild fish is found
					if fish != Vector2i(-1,-1):
						var catch_chance : float = (cursor.value + 20) - (5*index)
						var roll = randf_range(0,100)
						if catch_chance <= 0:
							catch_missed(true)
							return
						elif roll <= catch_chance:
							caught_fish_coords = picked_coords
							caught_fish_layer = layer
							for picked_fish in active_fish:
								if (picked_fish["coords"] == caught_fish_coords and
									picked_fish["layer"] == caught_fish_layer
								):
									picked_fish["catch_roll"] = roll
									picked_fish["catch_chance"] = catch_chance
									#state.add_fish(picked_fish)
									process_catch(picked_fish)
									state.catched.emit()
									end()
									#catched.emit(picked_fish)
									return
		elif vaild_coords[index] == Vector2i(0,0):
			print_debug("was not in water")
			#state.canceled.emit()
			#missed.emit(false)
			return
	catch_missed(true)


func _input(event: InputEvent) -> void:
	if running:
		if event.is_action("Cancel"):
			cancel()
			get_viewport().set_input_as_handled()
		elif event.is_action("Accept"):# is InputEventMouseButton:
			#TODO: need to have release reset input on new/resume game
			#but also need to make sure release is not needed to use input
			#also rename mouse_state to input or catch_state 
			#TODO: may add this to the _process except on relase
			if event.is_pressed() and mouse_state == 0:
				mouse_state = 1
				get_viewport().set_input_as_handled()
			elif event.is_released() and mouse_state == 2:
				mouse_state = 3
				catch_fish(%Ground.local_to_map(cursor.position))
				get_viewport().set_input_as_handled()
				cursor.value = 0#cursor.min_value
			elif event.is_released() and mouse_state < 0:
				mouse_state = 0
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion && mouse_mode:
			var cursor_coord: Vector2 = event.position
			update_cursor_position(cursor_coord)
			#var local_player_coords = map_to_local(player_coords)
			#var vector_from_player: Vector2 = cursor_coord - local_player_coords
			#var max_length = fishing_distance*16
			
			#if vector_from_player.length() > max_length:
			#	cursor_coord = local_player_coords + (vector_from_player.normalized()*max_length)
			#cursor.position = cursor_coord

func update_cursor_position(new_position : Vector2):
	var local_player_coords = %Ground.map_to_local(player_coords)
	var vector_from_player: Vector2 = new_position - local_player_coords
	var max_length = fishing_distance*16
			
	if vector_from_player.length() > max_length:
		new_position = local_player_coords + (vector_from_player.normalized()*max_length)
	cursor.position = new_position
	
func _ready() -> void:
	ui_state.pounce_fishing_state = state
	state.start.connect(on_start)
	running_changed()


func _on_texture_button_pressed() -> void:
	cancel()
