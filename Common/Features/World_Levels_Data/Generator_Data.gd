class_name Generator_Data extends Resource
	
static func create_generator_state(owner:Node2D, tile_layers:Dictionary[Variant,TileMapLayer],masks:Dictionary[String,Vector4]={})->Dictionary[String,Variant]:
	var state : Dictionary[String,Variant] = {
		"owner":owner,
		"tile_layers":tile_layers,
		"masks":masks,
		"tile_data_cache":{}
	}
	return state

#TODO: New system may not modify the data directly
#instead it will provide getter functions to get info from a noise map
#or catched state
##get some data representing the cell at the coord. Base cell data will be base
##on the data needed to make a tile in a tilemap layer
#func get_tile_info(coord : Vector2i, global_coord : Vector2, masks:Dictionary[String,Vector4]={})->Tile_Info:
#	return null
	
#func get_connection_id(tile_layers:Dictionary[Variant,TileMapLayer],coord: Vector2i, global_coord:Vector2, tile_size:Vector2i=Vector2i(), masks:Dictionary[String,Vector4]={})->int:
#	return -1


func get_tile_data_cache(coord:Vector2i, state:Dictionary[String,Variant]):
	var tile_data_cache : Dictionary
	if (!state.has("tile_data_cache")):
		state.set("tile_data_cache",tile_data_cache)
	else:
		tile_data_cache = state.get("tile_data_cache") 
	var coord_cache : Dictionary
	if (!tile_data_cache.has(coord)):
		tile_data_cache.set(coord,coord_cache)
	else:
		coord_cache = tile_data_cache.get(coord)
	return coord_cache
	
#may use a state to store a stare ref to the catch. it will store only vaild tile data
#and could use dict size to see if there any thing there. also generator could add to this
#instead of having it need to be updated. may add a prefix to the layer id to state if it was generated	
##update the state with the current tile data at a coord
##NOTE: may need to use local pos for variant size grids
func update_tile_data_cache(coord:Vector2i,state:Dictionary[String,Variant])->Dictionary[Variant,TileMapLayer]:
	var coord_cache : Dictionary = get_tile_data_cache(coord,state)
	var tile_layers :Dictionary= state.get("tile_layers",{})
	for layer_id in tile_layers:
		var layer:TileMapLayer = tile_layers.get(layer_id)
		if (!layer):
			continue
		#TODO fix this alas being buggy
		#if (layer.get_cell_atlas_coords(coord) == Vector2i(10,17)):
			#this tile is generating errors
			#I assume it the water tile set and may need to recreate it
			#continue
		var tile_data : TileData = layer.get_cell_tile_data(coord)
		
		if (!tile_data):
			continue
		coord_cache.set(layer_id,tile_data)	
	return coord_cache
	
#NOTE: should try to use local coords if possible. size may be needed for connections
#but could be assumed from the layers passed
func generate_tile(_coord:Vector2i= Vector2i(),_state:Dictionary[String,Variant] = {})->void:
	return
##a second generator pass that is less inportaint and could be help off till the end
func post_generate_tiles(_state:Dictionary[String,Variant] = {}):
	pass
##return false if there a tile in any of the layers at the given pos that will block
##setting that tile. Default will return false if the tile is set and children should override
##if the tile can be placed over or under other tiles
func can_set_tile(coord:Vector2i,state:Dictionary[String,Variant])->bool:
	var coord_cache : Dictionary = get_tile_data_cache(coord,state)
	if (coord_cache.is_empty()):
		update_tile_data_cache(coord,state)
	for layer_id in coord_cache:
		if (coord_cache.get(layer_id)):
			return false
	return true
