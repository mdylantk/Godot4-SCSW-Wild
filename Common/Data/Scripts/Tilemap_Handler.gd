#@tool
##this is to handle tilemap layers assign directly under it
##so that external scripts have a way to acess the layers
##They will be stored as an array ordered by their tree order.
class_name Tilemap_Handler extends Node2D

#TODO: should make sure add and set tile have a correct function
#and that this emit a signal if they are changed
#NOTE: TileMapLayer seem to lack dedicated connection
#so having this manager tha adding, setting, and removing tiles
#may be ideal..BUT emiting signal for them is not nessary
#since the generator might use the array instead of this...maynbe
#havimg a ref to this would allow lookup by id, but that may not be 
#supported also may be better the generator dose not depend on this
#and just depend on the built in types (beside the custom tile definintions)

##called when the map is about to be loaded as well as after ready
signal map_loading
##called when the map finish loading
signal map_loaded

##allow manageing tile_map_layers under children and their children
##WARNING: the default implemention will only update when its children's order changes
##but not when those children's children changes so layer may be incorect if children add
##or rearrage their children
@export var recursively_manage_child_layers:bool = true

#will use metadata to override the layer id if the name can not be used
#and making them static so external object call also use this to check
static var LAYER_ID_KEY:String = "_layer_id"
static func get_layer_id(layer:TileMapLayer)->Variant:
	return layer.get_meta(LAYER_ID_KEY, layer.name)
	

#TODO: rename to tile_layers or layers and see if there a way to populate it
#in the editor when a layer is assign as a child. also maybe add a flag to state
#if they should be loaded automaticly or manually
#NOTE: was thinking about using an dictinary, just need to add a number at the end
#for dublicate ids.could use the way godot append it and add _2 if there a dulpicate
#and then start counting them
#var _layers:Array[TileMapLayer]
var _layers:Dictionary[Variant,TileMapLayer]
#this is to limit updating layers once per frame
var _layers_dirty:bool = false

#TODO: change to map_ready
#var is_ready : bool = false

var map_is_loaded:bool = false:
	set(value):
		if (value != map_is_loaded):
			map_is_loaded = value
			if (map_is_loaded):
				map_loaded.emit()
			else:
				map_loading.emit()


##get a TileMapLayer that has the vaild id. It will return the first vaild case
##if more than one id exists (in cases where the metadata override the name as the id)
func get_tilemap_layer_by_id(id:String)->TileMapLayer:
	return _layers.get(id)
	#for layer in _layers:
	#	if (get_layer_id(layer) == id):
	#		return layer
	#return null

##get the index the layer is at. This is useful for later functions that uses the
##index instead of id.
#func get_layer_index(tile_layer:TileMapLayer)->int:
#	return _layers.find(tile_layer)
	
##get the TileMapLayer at the provide index
func get_tilemap_layer_by_index(index:int)->TileMapLayer:
	if _layers.keys().size() > index:
		return _layers.keys()[index]
	return null

##get a TileMapLayer base on a id. Int id will look up the layer base on its array index
##and any other value will use it's string as the id key for looking up by id.
##use this only if id could be either int or String, or Variant else use the
##dedicated functions
func get_tilemap_layer(id:Variant)->TileMapLayer:
	if (typeof(id)==TYPE_INT and !_layers.has(id)):
		return get_tilemap_layer_by_index(id)
	return _layers.get(id)
	#elif (typeof(id)==TYPE_STRING):
	#	return get_tilemap_layer_by_id(id)
	#return get_tilemap_layer_by_id(str(id))

#func get_tile(coords:Vector2i=Vector2i(),layer_index:int=0)->TileData:
#	if _layers.size() > layer_index:
#		return _layers[layer_index].get_cell_tile_data(coords)
#	return null
func get_tile(coords:Vector2i=Vector2i(),layer_id:Variant=0)->TileData:
	var layer = get_tilemap_layer(layer_id)
	if (!layer):
		return null
	return layer.get_cell_tile_data(coords)
	#if _layers.size() > layer_index:
	#	return _layers[layer_index].get_cell_tile_data(coords)
	#return null
	
##TODO: should use world pos and convert to coords
##and then get all tile since tile layers may be diffrent sizes
##NOTE: this is probably used by the generator and changing it will break things
##since it loop base on coords and not world pos so either all that needs to be changed
##(and probably should) or a second function is created to handle world postion
func get_tiles(coords:Vector2i=Vector2i(), target_tiles:Array[TileData] =[])->Array[TileData]:
	for layer in _layers.values():
	#for tile in _layers:
		var tile = layer.get_cell_tile_data(coords)
		if (tile):
			target_tiles.append(layer.get_cell_tile_data(coords))
	return target_tiles

##this should return all tiles at local position. safer than using map coords
##if layers are diffrent tile sizes
func get_tiles_at_local_position(pos:Vector2=Vector2())->Array[TileData]:
	#NOTE: the generator may not use this so it may have its own verion of this
	#or just copy it. could make it a static function 
	var tiles:Array[TileData]
	#for layer in _layers:
	for layer in _layers.values():
		tiles.append(layer.get_cell_tile_data(layer.local_to_map(pos)))
	return tiles
	
func set_tile(
	coords: Vector2i, 
	source_id: int = -1, 
	atlas_coords: Vector2i = Vector2i(-1, -1), 
	alternative_tile: int = 0,
	layer_id:Variant=0
	)->bool:
	var layer = get_tilemap_layer(layer_id)
	if (!layer):
		return false
	layer.set_cell(coords,source_id,atlas_coords,alternative_tile)
	return true
	#if _layers.size() > layer_index:
	#	_layers[layer_index].set_cell(coords,source_id,atlas_coords,alternative_tile)
	#	return true
	#return false

##NOTE: This is an old concept that may or may not be used. 
##an overrided function to compare the state of the tile
##for example if tage is foilage then child could check to see if any tiles in other
##layers are blocking "foliage: from spawning
func is_tile_modifiable(coords:Vector2i, tags:Array[String] = [])->bool:
	#will consider any vaild tile as blocked. children can override this
	for tile in _layers.values():
		if tile.get_cell_tile_data(coords):
			return false
	return true

func _refresh_layers()->void:
	_layers.clear()
	for layer in find_children("*","TileMapLayer",recursively_manage_child_layers):
		var layer_id:Variant = get_layer_id(layer)
		if (_layers.has(layer_id)):
			if (layer_id is int):
				while _layers.has(layer_id):
					layer_id += 1
			elif (layer_id is String or layer_id is StringName):
				var fragments:PackedStringArray = layer_id.split("_")
				if (fragments.is_empty()):
					layer_id = layer_id + "_2"
					"_".join(fragments)
				else:
					var index:int = int(fragments[-1])
					#will assume 0 index means an error
					if (fragments.size() > 1):
						fragments.remove_at(fragments.size() - 1)
					var layer_name = "_".join(fragments)
					while _layers.has(layer_id):
						index += 1
						layer_id = layer_name +"_"+ str(index)
			else:
				push_error("layer_id is not a int nor a string. any other types are not supported.")
		_layers.set(layer_id,layer)
		#_layers.append(layer)
		#will force the layers to update if one of the assign layers leave the tree it was in
		#this is mostly for recursively_manage_child_layers cases where a distance layer is removed
		#ro try to force all ref of it to be culled untill it reeneter this tree..if it dose
		if (!layer.tree_exited.is_connected(refresh_layers)):
			layer.tree_exited.connect(refresh_layers,4)
		#print_debug(_layers)
	_layers_dirty = false
	
##this will update layers to be all tileMapLayer children
##NOTE: this will not check their children by default
func refresh_layers()->void:
	if (_layers_dirty):
		return
	_layers_dirty = true
	call_deferred("_refresh_layers")
	
		
##This is called after ready and after the init map_loading signal and will set the map_is_loaded
##to true unless overrided to delay it
func load_map()->void:
	map_is_loaded = true
	#is_ready = true

#may make a loaded signal and along with the ready flag or figure out a diffrent term
#or call it map_ready or map_loaded
func _ready() -> void:
	map_loading.emit()
	#NOTE: layers should be update before loading the map. can always add to it 
	#during load_map if layers are created
	refresh_layers()
	load_map()
	child_order_changed.connect(refresh_layers)
	
