class_name Foilage_Generator extends Generator_Data

@export var detail_map : Noise = FastNoiseLite.new()
@export var variation_map : Noise = FastNoiseLite.new()

##the tiled used for the null tile. Can be null or a default tile
@export var empty_tile : Tile_Info = null
##Represent how often the variation will be an empty tile
@export var emptiness : float = 0.5

@export var grass_weight: int = 50
@export var grass_set : Array[Tile_Info]
@export var tree_weight: int = 50
@export var tree_set : Array[Tile_Info]
@export var rock_weight: int = 25
@export var rock_set : Array[Tile_Info]

@export var foliage_layer_id :String = "foliage"
	
func pick_foliage(pos)->Tile_Info:
	
	var variation_roll = ((detail_map.get_noise_2d(pos.x,pos.y)+1)/2)*(1+emptiness)
	var total_weight = grass_weight + tree_weight + rock_weight
	var random_roll = (variation_map.get_noise_2d(pos.x,pos.y)+1)/2*total_weight

	if variation_roll > 1:
		return empty_tile
		
	if grass_set.size() > 0 && random_roll <= grass_weight: #60:
		return grass_set[round((grass_set.size()-1)*variation_roll)]
	elif rock_set.size() > 0 && random_roll <= rock_weight+grass_weight:
		return rock_set[round((rock_set.size()-1)*variation_roll)]
	elif tree_set.size() > 0 && random_roll <= rock_weight+grass_weight+tree_weight:
		return tree_set[round((tree_set.size()-1)*variation_roll)]
	else:
		return empty_tile


func get_tile_info(coord : Vector2i, global_coord : Vector2, masks:Dictionary[String,Vector4]={})->Tile_Info:
	return pick_foliage(global_coord)

#NOTE: THE TIOLE HANDLER WON'T KNOW THE LAYER SIZE. the generator should have a way to tell 
#either by poviding a default id for the layer to sample, picking a tile info without needing the global coords
#or providing a default size
func generate_tile(coord:Vector2i= Vector2i(),state:Dictionary[StringName,Variant] = {})->void:
	var owner:Node2D = state.get(OWNER_KEY)
	var tile_layers:Dictionary[Variant,TileMapLayer] = state.get(LAYERS_KEY,{})
	if (owner==null):
		return
	if (!can_set_tile(coord,state)):
		return
	var layer: TileMapLayer = tile_layers.get(foliage_layer_id)
	if(!layer or !layer.tile_set):
		return
	var tile_info :Tile_Info = pick_foliage(owner.global_position + Vector2(coord *layer.tile_set.tile_size))
	if(!tile_info):
		return
	if (tile_info.layer_id != foliage_layer_id):
		layer = tile_layers.get(tile_info.layer_id)
		if(!layer):
			return
	layer.set_cell(coord,tile_info.source_id,tile_info.atlas_coords,tile_info.alternative_tile)
	var generated_tiles :Dictionary = get_generated_tiles(coord,state)
	generated_tiles.set(tile_info.layer_id,layer.get_cell_tile_data(coord))
	#var coord_cache : Dictionary = get_tile_data_cache(coord,state)
	#coord_cache.set(tile_info.layer_id,layer.get_cell_tile_data(coord))
	
