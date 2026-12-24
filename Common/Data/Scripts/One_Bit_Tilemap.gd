#TODO: rename this something to do with generated tilemap
#also maybe should rethink the generator? or make sure it used as data and caculator
#and not expecting a timer (or let owner handler how much an action is called)

#TODO: have generator handle an array of tileMapLayer that this manage and have it use the 
#static func for getting a layer id or copy the logic
#have the generator use the layer id to add to the correct layer and maybe add block layer id
#to the tile info or in the generatot so it can ignore placing things if that layer tile contains a tile
#this is more for when placing folige or props on a tile and may also need an allowed field and a
#require feild
#the use case can vary quite a lot. there can even be variation for tiles of place above a tile
#such a paths having a bridge variation if generated over water
#NOTE: such advance generation is for the future or not at all, just possibilies to think about

#NOTE: the default tilemap will list the types of layers that may exist in their render order
#depending on generation, only some will be needed and it might remove the extra in a future date
#things like water and foliage will be used and maybe an object one

class_name One_Bit_Tilemap extends Tilemap_Handler
signal on_chunk_ready(pos)

##NOTE: order matters
@export var generators : Array[Generator_Data] =[
	load("uid://pjnqre64113s"),
	load("uid://c7267jk27323m")
	
]

##a mask against the generator. currently it is the x an y size
##and then the hard mask(full block) and then a soft mask(variable block like an alpha)
##may change in the future to try to have one value for the variant adn the other valure 
##for the curature since it is currently a circle mask
@export var generator_masks: Dictionary[String,Vector4] = {
	"terrain":Vector4(
		64.0/2.0,#x radius in tiles
		64.0/2.0,#y radius in tiles
		32-1-4, #hardmask in tiles
		32-1 #softmask in tiles
		)
}

var processing_step: int = 0

func load_map()->void:
	call_deferred("generate")

@export var region_size : int = 8
@export var chunk_size : int = 8

func generate()->void:
	map_is_loaded = false
	var coord : Vector2i
	var generator_state:Dictionary[StringName,Variant] = Generator_Data.create_generator_state(
		self, _layers, generator_masks
	)
	#TODO:either duplicate the generator and have it have a state or pass
	#a state to the generator
	#this state is to log what coords was populated with meta of useful infomation (such as bitflag)
	#an log static tiles that need to be modified by their new neighbors
	#could have a ref to the layer and masks, but probably should not pass the owner
	#a dictionary be easier but lack type safty
	#also could skip the array and pass the dictionary. could also be an array and have
	#the generator provide an enum to acess it
	#var generator_state : Array[Dictionary]
	for region_x in range(region_size):
		for region_y in range(region_size):
			for chunk_x in range(chunk_size):
				for chunk_y in range(chunk_size):
					coord = Vector2i(
						Vector2i(chunk_x,chunk_y)+(Vector2i(region_x,region_y)*chunk_size)
					)
					Generator_Data.update_tile_cache(coord,generator_state)
					for generator in generators:
						#generator.update_tile_data_cache(coord,generator_state)
						#todo: generator owner should be a node2d (since it for tilemaps and need global position)
						generator.generate_tile(coord,generator_state)
			await get_tree().process_frame
	for generator in generators:
		#NOTE: maybe have the state store a post generate state
		#and use a while loop that await every x time
		#though the current approch probably better since each post may beed diffrent 
		#sleep cycles
		generator.post_generate_tiles(generator_state)
	map_is_loaded = true
