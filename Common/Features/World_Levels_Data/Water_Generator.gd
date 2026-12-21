class_name Water_Generator extends Generator_Data

@export var water_map : Noise = FastNoiseLite.new()

@export var water_level : float = 0.0

@export var water_tile : Tile_Info

@export var fish_spawn_chance:float =0.1
@export var fish_entity:PackedScene = load("uid://dghoogotf0r7u")

##this states which masks will be applied to this generator
@export var applied_masks :Array[String] =["terrain"]

#a circle mask with a soild inner(mask[2])2 and a fading outter (mask[3]) radius
func get_mask_value(coord: Vector2i,mask=Vector4()) -> float:
	var x = coord.x - mask.x
	var y = coord.y - mask.y
	var distance = sqrt(x * x + y * y)
	if distance <= mask.z:
		return 1.0

	if distance >= mask.w:
		return 0.0

	return  1.0 - ((distance - mask.z)/ (mask.w - mask.z))
	
func get_masks_value(coord: Vector2i, masks:Dictionary[String,Vector4]):
	var value = 0
	for mask_id in masks:
		if applied_masks.has(mask_id):
			value = max(value, get_mask_value(coord, masks.get(mask_id)))
	return value


func check_if_water_tile(coord:Vector2i, global_coord:Vector2,state:Dictionary[String,Variant] = {},log_dirty:bool=true)->bool:
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get("tile_layers",{})
	var masks:Dictionary[String,Vector4] = state.get("masks",{})
	if (!can_set_tile(coord,state)):
		var layer:TileMapLayer = tile_layers.get("water")
		#if the coord was generated with this, it will return true instead of running
		#any more checks
		if (state.get("generated_water_tiles",[]).has(coord)):
			return true
		if (layer):
			var tile_data = layer.get_cell_tile_data(coord)
			if(tile_data):
				if (!log_dirty):
					return true
				var dirty_tiles : Array
				if (!state.has("dirty_water_tiles")):
					state.set("dirty_water_tiles",dirty_tiles)
				else: 
					dirty_tiles = state.get("dirty_water_tiles")
				if (dirty_tiles.has(coord)):
					return true
				dirty_tiles.append(coord)
				return true
		return false
	return water_map.get_noise_2d(global_coord.x,global_coord.y)+ get_masks_value(coord,masks)*2 <= water_level


#need to check the layers and if blocked, then treat as not water, but if water, then probably should connect
#and change the water to a connection
func get_connection_id(coord: Vector2i, global_coord:Vector2, tile_size:Vector2i=Vector2i(), state:Dictionary[String,Variant] = {},log_dirty:bool=true)->int:
	#TODO: need to have it pass a something that can be used to offset the water level so static chunks and maybe 
	#random chucks wont need to worry about messing up water
	var check_coord:Vector2i = Vector2i(coord.x-1, coord.y-1)
	var check_point = Vector2(global_coord.x-tile_size.x,global_coord.y-tile_size.y)
	#check_coord *= tile_size
	var nw = check_if_water_tile(check_coord,check_point,state,log_dirty)
	#NOTE: could make an array of cords and add it to the cord and then for global, 
	#well times it by size and add to global coord should work
	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	check_coord.x = coord.x
	check_coord.y = coord.y - 1
	#check_coord *= tile_size
	check_point.x = global_coord.x
	check_point.y = global_coord.y-tile_size.y
	var n= check_if_water_tile(check_coord,check_point,state,log_dirty)

	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	check_coord.x = coord.x + 1
	check_coord.y = coord.y - 1
	#check_coord *= tile_size
	check_point.x = global_coord.x+tile_size.y
	check_point.y = global_coord.y-tile_size.y
	var ne= check_if_water_tile(check_coord,check_point,state,log_dirty)

	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	check_coord.x = coord.x + 1
	check_coord.y = coord.y 
	#check_coord *= tile_size
	check_point.x = global_coord.x+tile_size.y
	check_point.y = global_coord.y
	var e= check_if_water_tile(check_coord,check_point,state,log_dirty)

	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	check_coord.x = coord.x + 1
	check_coord.y = coord.y + 1
	#check_coord *= tile_size
	check_point.x = global_coord.x+tile_size.y
	check_point.y = global_coord.y+tile_size.y
	var se= check_if_water_tile(check_coord,check_point,state,log_dirty)

	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	check_coord.x = coord.x
	check_coord.y = coord.y + 1
	#check_coord *= tile_size
	check_point.x = global_coord.x
	check_point.y = global_coord.y+tile_size.y
	var s= check_if_water_tile(check_coord,check_point,state,log_dirty)

	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	check_coord.x = coord.x - 1
	check_coord.y = coord.y + 1
	#check_coord *= tile_size
	check_point.x = global_coord.x-tile_size.y
	check_point.y = global_coord.y+tile_size.y
	var sw =check_if_water_tile(check_coord,check_point,state,log_dirty)
	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	check_coord.x = coord.x - 1
	check_coord.y = coord.y
	#check_coord *= tile_size
	check_point.x = global_coord.x - tile_size.y
	check_point.y = global_coord.y
	var w= check_if_water_tile(check_coord,check_point,state,log_dirty)
	#water_map.get_noise_2d(check_point.x,check_point.y) + get_masks_value(check_point,masks)*2 <= water_level
	
	var id = 0
	if (nw):
		id |= 1;
	if (n):
		id |= 2;
	if (ne):
		id |= 4;
	if (e):
		id |= 8;
	if (se):
		id |= 16;
	if (s):
		id |= 32;
	if (sw):
		id |= 64;
	if (w):
		id |= 128;
	
	return water_tile.connection[id]

func connection_pos(id, width=8):
	var tile= Vector2i(
		id % width,
		floor(id / width)
	);
	return tile



func get_tile_info(coord : Vector2i, global_coord : Vector2, masks:Dictionary[String,Vector4]={})->Tile_Info:
	var height = water_map.get_noise_2d(global_coord.x,global_coord.y) + get_masks_value(coord,masks)*2
	if height > water_level:
		return null
	return water_tile

func post_generate_tiles(state:Dictionary[String,Variant] = {}):
	var owner:Node2D = state.get("owner")
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get("tile_layers",{})
	var layer: TileMapLayer = tile_layers.get(water_tile.layer_id)
	if (state.has("dirty_water_tiles")):
		var dirty_tiles:Array = state.get("dirty_water_tiles",[])
		for i in range(dirty_tiles.size()):
			var dirty_coord = dirty_tiles.pop_back()
			var dirty_global_coord:Vector2 =owner.global_position + Vector2(dirty_coord *layer.tile_set.tile_size)
			if (typeof(dirty_coord) == TYPE_VECTOR2I):
				var connection_id = get_connection_id(dirty_coord, dirty_global_coord,layer.tile_set.tile_size,state,false)
				if(connection_id >= 0):
					layer.set_cell(dirty_coord,water_tile.source_id,connection_pos(connection_id),water_tile.alternative_tile)
					var coord_cache : Dictionary = get_tile_data_cache(dirty_coord,state)
					coord_cache.set(water_tile.layer_id,layer.get_cell_tile_data(dirty_coord))
			await owner.get_tree().process_frame

	
func generate_tile(coord:Vector2i= Vector2i(), state:Dictionary[String,Variant] = {})->void:
	var owner:Node2D = state.get("owner")
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get("tile_layers",{})
	var masks:Dictionary[String,Vector4] = state.get("masks",{})
	if (!can_set_tile(coord,state)):
		return
	var layer: TileMapLayer = tile_layers.get(water_tile.layer_id)
	if(!layer or !layer.tile_set):
		return
	var global_coord:Vector2 =owner.global_position + Vector2(coord *layer.tile_set.tile_size)
	var tile_info :Tile_Info = get_tile_info(coord,global_coord,masks)
	if(!tile_info):
		return
	var waterId = get_connection_id(coord, global_coord,layer.tile_set.tile_size,state)
	#water_generator.connection_pos(waterId)
	if(waterId >= 0):
		layer.set_cell(coord,tile_info.source_id,connection_pos(waterId),tile_info.alternative_tile)
		var generated_tiles:Array
		if (!state.has("generated_water_tiles")):
			state.set("generated_water_tiles",generated_tiles)
		else:
			generated_tiles = state.get("generated_water_tiles",generated_tiles)
		generated_tiles.append(coord)
		if (waterId != 14 && waterId != 0 && fish_entity):
			if (randf() <= fish_spawn_chance):
				var fish = fish_entity.instantiate()
				fish.global_position = layer.map_to_local(coord)
				owner.add_child(fish)
		var coord_cache : Dictionary = get_tile_data_cache(coord,state)
		coord_cache.set(tile_info.layer_id,layer.get_cell_tile_data(coord))
