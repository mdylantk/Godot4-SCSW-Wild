class_name Water_Generator extends Generator_Data

@export var water_map : Noise = FastNoiseLite.new()

@export var water_level : float = 0.0

@export var water_tile : Tile_Info

@export var fish_spawn_chance:float =0.1
@export var fish_entity:PackedScene = load("uid://dghoogotf0r7u")

##this states which masks will be applied to this generator
@export var applied_masks :Array[String] =["terrain"]

const neighboring_bits:Dictionary[Vector2i,int]={
	Vector2i(-1,-1):1,
	Vector2i(0,-1):2,
	Vector2i(1,-1):4,
	Vector2i(1,0):8,
	Vector2i(1,1):16,
	Vector2i(0,1):32,
	Vector2i(-1,1):64,
	Vector2i(-1,0):128
}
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

#NOTE: maybe try not to use masks now that connections can connect. just need to block 
#areas that generations is not allowed
func get_masks_value(coord: Vector2i, masks:Dictionary[String,Vector4]):
	var value = 0
	for mask_id in masks:
		if applied_masks.has(mask_id):
			value = max(value, get_mask_value(coord, masks.get(mask_id)))
	return value

func check_if_water_tile(
	coord:Vector2i, 
	global_coord:Vector2,
	state:Dictionary[StringName,Variant],
	neighboring_coord:Vector2i,
	log_dirty:bool=true
	)->bool:
	#TODO: maybe check gebnerated or dirty before cached. 
	#then cache could be removed for direct lookup (only if it faster or same speed)
	#though cache could be more compressed by storung a bitmask instead of a array
	#of tile data
	
	#var tile_layers:Dictionary[Variant,TileMapLayer] = state.get(LAYERS_KEY,{})
	var masks:Dictionary[String,Vector4] = state.get(MASKS_KEY,{})
		#var layer:TileMapLayer = tile_layers.get(WATER_KEY)
		#if the coord was generated with this, it will return true instead of running
		#any more checks
	var cache_tiles:Dictionary = get_tiles_cache(coord, state, false)
	var generated_tiles:Dictionary = get_generated_tiles(coord, state, false)
	if (!cache_tiles && !generated_tiles):
		update_tile_cache(coord,state)
		#NOTE: needs to update the ref since if null, then it is likly
		#using the null dictionary. 
		cache_tiles = get_tiles_cache(coord, state, false)
	var dirty_tile_data:TileData = cache_tiles.get(water_tile.layer_id)
	if (generated_tiles.get(water_tile.layer_id)):
		return true
	if (cache_tiles.get(water_tile.layer_id)):
		if(log_dirty):
			var dirty_tiles:Dictionary = get_dirty_tiles(coord,state)
			dirty_tiles.set(water_tile.layer_id,dirty_tile_data)
			#var invert_neighboring_bit:int = neighboring_bit.get(neighboring_coord * -1,0)
		return true
	if (!can_set_tile(coord,state)):
		return false
	return water_map.get_noise_2d(global_coord.x,global_coord.y)+ get_masks_value(coord,masks)*2 <= water_level

#NOTE: may recreate the function to connect tiles at a coord instead of get a connection id
func connect_tiles(coord: Vector2i, global_coord:Vector2, tile_size:Vector2i=Vector2i(), state:Dictionary[StringName,Variant] = {},log_dirty:bool=true)->int:
	var cache_tiles:Dictionary
	var generated_tiles:Dictionary
	var masks:Dictionary[String,Vector4] = state.get(MASKS_KEY,{})
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get(LAYERS_KEY,{})
	var layer: TileMapLayer = tile_layers.get(water_tile.layer_id)
	
	var check_coord:Vector2i = Vector2i(coord.x-1, coord.y-1)
	var check_position:Vector2 = Vector2(global_coord.x-tile_size.x,global_coord.y-tile_size.y)
	var invert_neighboring_coord:Vector2i
	var invert_neighboring_bit:int
	var connection_bitmask:int = 0
	var connection_coord :Vector2i
	var neighboring_bitmask:int = 0
	var neighboring_atlas_coord:Vector2i
	var dirty_neighbors:Dictionary[Vector2i,Vector2i]={}
	var neighboring_bit:int = 0
	for neighboring_coord in neighboring_bits:
		neighboring_bit=neighboring_bits.get(neighboring_coord)
		check_coord = coord + neighboring_coord
		check_position = global_coord + Vector2(tile_size*neighboring_coord)
		
		invert_neighboring_coord = neighboring_coord * -1
		invert_neighboring_bit = neighboring_bits.get(invert_neighboring_coord,0)

		generated_tiles = get_generated_tiles(check_coord, state, false)
		cache_tiles = get_tiles_cache(check_coord, state, false)
		if (!cache_tiles && !generated_tiles):
			update_tile_cache(check_coord,state)
			cache_tiles = get_tiles_cache(check_coord, state, false)
		neighboring_atlas_coord = layer.get_cell_atlas_coords(check_coord)
		if (generated_tiles.get(water_tile.layer_id)):
			connection_bitmask |= neighboring_bit
		elif (neighboring_atlas_coord != Vector2i(-1,-1)):
			dirty_neighbors.set(check_coord,neighboring_atlas_coord)
			connection_bitmask |= neighboring_bit
			neighboring_bitmask = water_tile.connection_coord_bitmasks.get(neighboring_atlas_coord,-1)
			neighboring_bitmask |= invert_neighboring_bit
			layer.set_cell(check_coord,water_tile.source_id,water_tile.get_connection_coord(neighboring_bitmask) ,water_tile.alternative_tile)
			state.post_gen_cost += 10
		elif (can_set_tile(check_coord,state)):
			if (water_map.get_noise_2d(check_position.x,check_position.y)+ get_masks_value(check_coord,masks)*2 <= water_level):
				connection_bitmask |= neighboring_bit
	connection_coord = water_tile.get_connection_coord(connection_bitmask)
	layer.set_cell(coord,water_tile.source_id,connection_coord ,water_tile.alternative_tile)
	state.post_gen_cost += 5
	if (connection_coord  != Vector2i(6,1) && connection_coord != Vector2i(0,0) && fish_entity):
		if (randf() <= fish_spawn_chance):
			var fish = fish_entity.instantiate()
			fish.global_position = layer.map_to_local(coord)
			layer.add_child(fish)
			state.post_gen_cost += 50
	
	#for dirty_coord in dirty_neighbors:
	#	neighboring_atlas_coord = dirty_neighbors.get(dirty_coord)
		
	#	pass
	return connection_bitmask



#need to check the layers and if blocked, then treat as not water, but if water, then probably should connect
#and change the water to a connection
func get_connection_id(coord: Vector2i, global_coord:Vector2, tile_size:Vector2i=Vector2i(), state:Dictionary[StringName,Variant] = {},log_dirty:bool=true)->int:
	#TODO: need to have it pass a something that can be used to offset the water level so static chunks and maybe 
	#random chucks wont need to worry about messing up water
	var check_coord:Vector2i = Vector2i(coord.x-1, coord.y-1)
	var check_point:Vector2 = Vector2(global_coord.x-tile_size.x,global_coord.y-tile_size.y)
	#check_coord *= tile_size
	
	var connection_flags:int = 0
	for neighbor_coord in neighboring_bits:
		check_coord = coord + neighbor_coord
		check_point = global_coord + Vector2(tile_size*neighbor_coord)
		if check_if_water_tile(check_coord,check_point,state,neighbor_coord,log_dirty):
			connection_flags |= neighboring_bits.get(neighbor_coord)
	return connection_flags
	#return water_tile.connection[connection_flags]

#DEPRECATED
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

func post_generate_tiles(state:Dictionary[StringName,Variant] = {}):
	
	#var owner:Node2D = state.get(OWNER_KEY)
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get(LAYERS_KEY,{})
	var layer: TileMapLayer = tile_layers.get(water_tile.layer_id)
	#
	#if (state.has("dirty_water_tiles")):
	#	var dirty_tiles:Array = state.get("dirty_water_tiles",[])
	state.post_gen_cost = 0
	#cheaty way to have this start a frame after post was called
	#since generate might have just been called, delaying it allows
	#reducing overloading the frame
	#await layer.get_tree().process_frame
	for generated_coord in state.get(GENERATED_TILES_KEY):
		state.post_gen_cost += 5
		if (get_generated_tiles(generated_coord,state).has(water_tile.layer_id)):
			var global_coord:Vector2 =layer.global_position + Vector2(generated_coord *layer.tile_set.tile_size)
			connect_tiles(generated_coord,global_coord,layer.tile_set.tile_size,state)
			#update_tile(generated_coord,state)
			if (state.post_gen_cost > 50):
				state.post_gen_cost = 0
				if (!layer || !layer.is_inside_tree()):
						#break the logic if no owner or not part of tree
					break
				await layer.get_tree().process_frame
	return			
	for dirty_coord in state.get(DIRTY_TILES_KEY):
		state.post_gen_cost += 1
		var dirty_tiles : Dictionary = get_dirty_tiles(dirty_coord,state,false)
		if(!dirty_tiles):
			continue
		if (!dirty_tiles.get(water_tile.layer_id)):
			continue
		var dirty_global_coord:Vector2 = layer.global_position + Vector2(dirty_coord *layer.tile_set.tile_size)
		var connection_id = get_connection_id(dirty_coord, dirty_global_coord,layer.tile_set.tile_size,state,false)
		if(connection_id >= 0):
			layer.set_cell(dirty_coord,water_tile.source_id,water_tile.get_connection_coord(connection_id),water_tile.alternative_tile)
			var modified_tiles : Dictionary = get_modified_tiles(dirty_coord,state)
			modified_tiles.set(water_tile.layer_id,layer.get_cell_tile_data(dirty_coord))
		if (state.post_gen_cost > 4):
			state.post_gen_cost = 0
			if (!layer || !layer.is_inside_tree()):
				break
			await layer.get_tree().process_frame
			
#TODO:maybe in the post gen connect generated tiles and then generate dirty
#as well as gen fish
#TODO: see if there a way to reduce generated tiles size, if not, then maybe change
#logic to end early if it is a full tile that do not need to be regen
func update_tile(coord:Vector2i= Vector2i(), state:Dictionary[StringName,Variant] = {}):
	#var owner:Node2D = state.get(OWNER_KEY)
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get(LAYERS_KEY,{})
	var layer: TileMapLayer = tile_layers.get(water_tile.layer_id)
	if(!layer or !layer.tile_set):
		return
	var global_coord:Vector2 =layer.global_position + Vector2(coord *layer.tile_set.tile_size)
	var tile_info :Tile_Info = water_tile
	var waterId = get_connection_id(coord, global_coord,layer.tile_set.tile_size,state)
	var connection_coord :Vector2i = water_tile.get_connection_coord(waterId)
	#water_generator.connection_pos(waterId)
	if(waterId >= 0):
		layer.set_cell(coord,tile_info.source_id,connection_coord ,tile_info.alternative_tile)
		
		#var tile_data:TileData = layer.get_cell_tile_data(coord)
		#if (!tile_data):
		#	return
		#var generated_tiles:Dictionary = get_generated_tiles(coord, state)
		#generated_tiles.set(tile_info.layer_id,tile_data)
		if (connection_coord  != Vector2i(6,1) && connection_coord != Vector2i(0,0) && fish_entity):
			if (randf() <= fish_spawn_chance):
				var fish = fish_entity.instantiate()
				fish.global_position = layer.map_to_local(coord)
				layer.add_child(fish)

func generate_tile(coord:Vector2i= Vector2i(), state:Dictionary[StringName,Variant] = {})->void:
	var owner:Node2D = state.get(OWNER_KEY)
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get(LAYERS_KEY,{})
	var masks:Dictionary[String,Vector4] = state.get(MASKS_KEY,{})
	if (!can_set_tile(coord,state)):
		return
	var layer: TileMapLayer = tile_layers.get(water_tile.layer_id)
	if(!layer or !layer.tile_set):
		return
	var global_coord:Vector2 =owner.global_position + Vector2(coord *layer.tile_set.tile_size)
	var tile_info :Tile_Info = get_tile_info(coord,global_coord,masks)
	if(!tile_info):
		return
	#moving the connection logic to post since it can add a lot of load and post 
	#won't stop map from loading
	layer.set_cell(coord,tile_info.source_id,tile_info.atlas_coords,tile_info.alternative_tile)
	var tile_data:TileData = layer.get_cell_tile_data(coord)
	if (!tile_data):
		return
	var generated_tiles:Dictionary = get_generated_tiles(coord, state)
	generated_tiles.set(tile_info.layer_id,tile_data)
