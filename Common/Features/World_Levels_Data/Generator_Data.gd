#TODO: rename to generator or something generator where something is a term that 
#means 2d tilemap layer generation
class_name Generator_Data extends Resource
	
const OWNER_KEY:StringName = "owner"
const LAYERS_KEY:StringName = "tile_layers"
const MASKS_KEY:StringName = "masks"
##Reserved for existing tile before any generation
const TILES_CACHE_KEY:StringName = "tile_cache"
##Reserved for tiles the generator created
const GENERATED_TILES_KEY:StringName = "generated_tiles"
##Reserved for tiles that were affected by a generator and may need to be updated in post generation
const DIRTY_TILES_KEY:StringName = "dirty_tiles"
##Reserved for tiles the generator modified
##NOTE: ideally for use in generate tile more than post generate, else it can be used to debug generation
const MODIFIED_TILES_KEY:StringName = "modified_tiles"

static var null_dictionary:Dictionary = {}:
	get():
		if (null_dictionary):
			null_dictionary.clear()
		if (!null_dictionary.is_read_only()):
			null_dictionary.make_read_only()
		return null_dictionary
		
		
	
static func create_generator_state(owner:Node2D, tile_layers:Dictionary[Variant,TileMapLayer],masks:Dictionary[String,Vector4]={})->Dictionary[StringName,Variant]:
	var state : Dictionary[StringName,Variant] = {
		OWNER_KEY:owner,
		LAYERS_KEY:tile_layers,
		MASKS_KEY:masks,
		TILES_CACHE_KEY:{},
		GENERATED_TILES_KEY:{},
		DIRTY_TILES_KEY:{},
		MODIFIED_TILES_KEY:{}
	}
	return state

static func update_tile_cache(coord:Vector2i,state:Dictionary[StringName,Variant])->void:
	var tile_cache : Dictionary# = get_tiles_cache(coord,state)
	var tile_layers :Dictionary= state.get(LAYERS_KEY,{})
	for layer_id in tile_layers:
		var layer:TileMapLayer = tile_layers.get(layer_id)
		if (!layer):
			continue
		var tile_data : TileData = layer.get_cell_tile_data(coord)
		if (!tile_data):
			continue
		if (!tile_cache):
			var coord_cache = state.get(TILES_CACHE_KEY)
			if (!coord_cache.has(coord)):
				coord_cache.set(coord, tile_cache)
			else:
				tile_cache = coord_cache.get(coord)
		tile_cache.set(layer_id,tile_data)
	
	
	
func get_generated_tiles(coord:Vector2i, state:Dictionary[StringName,Variant],create:bool=true)->Dictionary:
	var generated_tiles = state.get(GENERATED_TILES_KEY)
	if (!generated_tiles.has(coord) and create):
		generated_tiles.set(coord, {})
	return generated_tiles.get(coord,null_dictionary)
	
func get_dirty_tiles(coord:Vector2i, state:Dictionary[StringName,Variant],create:bool=true)->Dictionary:
	var dirty_tiles = state.get(DIRTY_TILES_KEY)
	if (!dirty_tiles.has(coord) and create):
		dirty_tiles.set(coord, {})
	return dirty_tiles.get(coord,null_dictionary)
	
func get_tiles_cache(coord:Vector2i, state:Dictionary[StringName,Variant],create:bool=true)->Dictionary:
	var tiles_cache = state.get(TILES_CACHE_KEY)
	if (!tiles_cache.has(coord) and create):
		tiles_cache.set(coord, {})
	return tiles_cache.get(coord,null_dictionary)
	
func get_modified_tiles(coord:Vector2i, state:Dictionary[StringName,Variant],create:bool=true)->Dictionary:
	var modified_tiles = state.get(MODIFIED_TILES_KEY)
	if (!modified_tiles.has(coord) and create):
		modified_tiles.set(coord, {})
	return modified_tiles.get(coord,null_dictionary)
	
#may use a state to store a stare ref to the catch. it will store only vaild tile data
#and could use dict size to see if there any thing there. also generator could add to this
#instead of having it need to be updated. may add a prefix to the layer id to state if it was generated	
##update the state with the current tile data at a coord
##NOTE: may need to use local pos for variant size grids
func update_tile_data_cache(coord:Vector2i,state:Dictionary[StringName,Variant])->Dictionary[Variant,TileMapLayer]:
	var tile_cache : Dictionary = get_tiles_cache(coord,state)
	var tile_layers :Dictionary= state.get(LAYERS_KEY,{})
	for layer_id in tile_layers:
		var layer:TileMapLayer = tile_layers.get(layer_id)
		if (!layer):
			continue
		var tile_data : TileData = layer.get_cell_tile_data(coord)
		if (!tile_data):
			continue
		tile_cache.set(layer_id,tile_data)
	return tile_cache
	
#NOTE: should try to use local coords if possible. size may be needed for connections
#but could be assumed from the layers passed
func generate_tile(_coord:Vector2i= Vector2i(),_state:Dictionary[StringName,Variant] = {})->void:
	return
##a second generator pass that is less inportaint and could be help off till the end
func post_generate_tiles(_state:Dictionary[StringName,Variant] = {}):
	pass
##return false if there a tile in any of the layers at the given pos that will block
##setting that tile. Default will return false if the tile is set and children should override
##if the tile can be placed over or under other tiles
func can_set_tile(coord:Vector2i,state:Dictionary[StringName,Variant])->bool:
	var coord_cache : Dictionary = get_tiles_cache(coord,state,false)
	var generated_cache : Dictionary = get_generated_tiles(coord,state,false)
	if (coord_cache):
		for layer_id in coord_cache:
			if (coord_cache.get(layer_id)):
				return false
	if (generated_cache):
		for layer_id in generated_cache:
			if (generated_cache.get(layer_id)):
				return false
	return true
