class_name State extends Resource

##A generic event that notify any listerners
signal notify(type:String, message:Variant)
##Called when a Variant value or certain properties are changed
##TODO: add types and decided if the name is fine since value feels more number like
signal value_changed(property:String, new_value:Variant, old_value:Variant)
##Called before the a saving so data can be updated.
signal saving()
##called when data is finished being loaded.
signal loaded()

const VERSION_KEY:String = "_version"

##state if the state is used as a template and should be cloned when assigned
@export var template_state:bool = false

##the metadata to set on load or reset. metadata is used to store data 
##for generic states, but extended states should provided named and typed feilds
@export var default_metadata:Dictionary[String,Variant] = {}

##The version of the state to be logged when the state is saved
@export var version:int

#TODO: states should have a flag to state if they are shared(default) or a template(duplicated on set)
#also maybe add a setter and getter for all states and a notify system for them
#though need to try to save and load as basic type. other states convert to a vaild save data
#could keep storing as metadata though

##Returns a state if a default exists.
##NOTE: may remove this and have the nodes decided how to get the ref to this
##either by a singlton or making sure the correct one is ref by uid or object ref
##mostly since this tends to use uid strings in extentions and the other approach would use
##a ref to a static object (aka class). Latter is easier to set up being at one spot
##and can have a node to be used to assign them(as long as the node is the first to load)
static func get_default_instance()-> State:
	return null
	
##Return true if the passed value is a float or int
##NOTE: may remove this and add the checks directly as needed
static func is_number(value:Variant)->bool:
	return typeof(value) == TYPE_FLOAT || typeof(value) == TYPE_INT

##this will set an id in metadata while also notifing it was changed
func set_data(key: String, value: Variant) -> void:
	var old_value = null
	if has_meta(key):
		old_value = get_meta(key)
	if old_value != value:
		set_meta(key,value)
		value_changed.emit(key, value, old_value)
		
##this is another way of calling get_meta to match get_data
##it may be overriden if metadata is not being used to extend the state
func get_data(key: String, default: Variant = null) -> Variant:
	if (!has_meta(key)):
		return default
	return get_meta(key, default)

func is_meta_key_public(id:Variant)->bool:
	if !(id.begins_with("_") || id.begins_with(".")):
		return true
	return false
	
#since we are not going to save this directly, metadata could be extracted instead
#of making our own verion
func get_metadata()->Dictionary[String,Variant]:
	var metadata:Dictionary[String,Variant]
	for id in get_meta_list():
		if is_meta_key_public(id):
			metadata.set(id, get_meta(id))
	return metadata
	
func set_metadata(new_meta:Dictionary[String,Variant])->void:
	for id in new_meta:
		set_meta(id, new_meta[id])

#clear only the vaild savable metadata
func clear_metadata():
	for id in get_meta_list():
		if is_meta_key_public(id):
			remove_meta(id)
	
func _reset_state() -> void:
	clear_metadata()
	set_metadata(default_metadata)
	
func get_save_data()->Dictionary[String,Variant]:
	saving.emit()
	var save_data : Dictionary[String,Variant] = {"_metadata":get_metadata()}
	save_data.set(VERSION_KEY,version)
	return save_data

func load_data(new_data:Dictionary[String,Variant]={})->void:
	if (new_data.is_empty()):
		set_metadata(default_metadata)
	else:
		set_metadata(new_data.get("_metadata", default_metadata))	
	loaded.emit()
