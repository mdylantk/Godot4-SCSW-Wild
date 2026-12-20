class_name Generator_Data extends Resource
	
#TODO: New system may not modify the data directly
#instead it will provide getter functions to get info from a noise map
#or catched state
##get some data representing the cell at the coord. Base cell data will be base
##on the data needed to make a tile in a tilemap layer
func get_tile_info(coord : Vector2i, global_coord : Vector2, masks:Dictionary[String,Vector4]={})->Tile_Info:
	return null
	
func get_connection_id(tile_layers:Dictionary[Variant,TileMapLayer],coord: Vector2i, global_coord:Vector2, tile_size:Vector2i=Vector2i(), masks:Dictionary[String,Vector4]={})->int:
	return -1

#NOTE: should try to use local coords if possible. size may be needed for connections
#but could be assumed from the layers passed
func generate_tile(owner:Node, tile_layers:Dictionary[Variant,TileMapLayer], coord:Vector2i= Vector2i() ,masks:Dictionary[String,Vector4]={}):
	pass

##return false if there a tile in any of the layers at the given pos that will block
##setting that tile. Default will return false if the tile is set and children should override
##if the tile can be placed over or under other tiles
func can_set_tile(tile_layers:Dictionary[Variant,TileMapLayer], coord:Vector2i=Vector2i())->bool:
	for layer:TileMapLayer in tile_layers.values():
		if (layer.tile_set):
			var tile_coord:Vector2i = layer.get_cell_atlas_coords(coord)
			if (tile_coord != Vector2i(-1,-1)):
				return false
				var tile = layer.get_cell_tile_data(coord)
				if (tile):
					return false
	return true
