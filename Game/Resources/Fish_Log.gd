#NOTE: Changing the role of this to act as the state of the fish log
#and to have exported value for debugging. Log manager will own these
#log states to keep the player handler logic thin, bit the player state may
#hole the log state and extract the _data from it for saving or setting it on load
class_name Fish_Log extends Resource

enum COLLECTION_TYPE {CAUGHT,DELIVERED}

signal score_changed(new_score:int)
signal rare_score_changed(new_score:int)
signal log_entry_changed(id, new_entry)
#may move score to fish log as fishing score. can have a total score
#if needed, but it be easier keeping them group up
const SCORE_KEY = "_score"
const RARE_SCORE_KEY = "_rare_score"
const LOG_KEY = "_log"
#note: may add signals later
@export var score:int:
	get():
		return _data.get(SCORE_KEY,0)
	set(value):
		if (_data.get(SCORE_KEY,0) != value):
			_data.set(SCORE_KEY,value)
			score_changed.emit(value)
		
@export var rare_score:int:
	get():
		return _data.get(RARE_SCORE_KEY,0)
	set(value):
		if (_data.get(RARE_SCORE_KEY,0) != value):
			_data.set(RARE_SCORE_KEY,value)
			rare_score_changed.emit(value)

@export var display_log : Dictionary:
	get():
		return _data.get(LOG_KEY,{})

func get_log()-> Dictionary:
	if (!_data.has(LOG_KEY)):
		_data.set(LOG_KEY,{})
	return _data.get(LOG_KEY,{})
	#NOTE: set should not be needed since the get return a ref and setting
	#will break ref path
#@export var player_state : Player_State = load('uid://c67c2fehtuhni')

var _data : Dictionary = {
	SCORE_KEY:0,
	RARE_SCORE_KEY:0,
	LOG_KEY:{}
}#: 
	#get:
#		return player_state.get_collection('fish_log') as Dictionary[String,Variant]

func get_fish_id(fish:Item_Type)->int:
	return ResourceLoader.get_resource_uid(fish.resource_path)

func get_fish_from_id(fish_id)->Item_Type:
	if ResourceUID.has_id(fish_id):
		return load(ResourceUID.get_id_path(fish_id))
	return

#note: may be better called as get_fish_entry
func get_fish_entry(fish_id:int)->Dictionary:
	#if fish_id == -1:
	#	push_error('item dose not have an id.')
	#	return {}
	var log = get_log()
	if !log.has(fish_id):
		log.set(fish_id,{})
	return log.get(fish_id)

func get_fish_min_weight(fish_entry : Dictionary)->float:
	return fish_entry.get('min_size',0.0)

func set_fish_min_weight(fish_entry : Dictionary, size:float):
	fish_entry.set('min_size',size)
	
func get_fish_max_weight(fish_entry : Dictionary)->float:
	return fish_entry.get('max_size',0.0)
	
func set_fish_max_weight(fish_entry : Dictionary, size:float):
	fish_entry.set('max_size',size)
	
func get_fish_amount(fish_entry : Dictionary,collection_type:COLLECTION_TYPE = COLLECTION_TYPE.CAUGHT)->int:
	return fish_entry.get(COLLECTION_TYPE.keys()[collection_type],0)

func set_fish_amount(fish_entry : Dictionary, amount:int, collection_type:COLLECTION_TYPE = COLLECTION_TYPE.CAUGHT):
	fish_entry.set(COLLECTION_TYPE.keys()[collection_type],amount)

func add_fish_to_log(
		fish_id:int,
		amount:int=1,
		size:float=0.0,
		collection_type:COLLECTION_TYPE = COLLECTION_TYPE.CAUGHT
	)->void:
	var entry : Dictionary = get_fish_entry(fish_id)
	#var collection_type_id : String = COLLECTION_TYPE.keys()[collection_type]
	var old_amount : int = get_fish_amount(entry,collection_type)
	var min_size : float = get_fish_min_weight(entry)
	var max_size : float = get_fish_max_weight(entry)
	set_fish_amount(entry, old_amount + amount,collection_type)
	if size > 0.0:
		if size > max_size:
			set_fish_max_weight(entry,size)
			#entry.set('max_size', size)
		if size < min_size || min_size <= 0.0:
			set_fish_min_weight(entry,size)
			#entry.set('min_size',size)
	log_entry_changed.emit(fish_id,entry)
