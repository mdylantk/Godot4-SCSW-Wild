##This is the base object pass by the action run function that contains any nessary
##info for the action event. Extra meta data can be handle by children of this 
##or by using the metadata. The approch depends on what the system design to use
class_name Action_State extends RefCounted

#NOTE TODO: see what is currently being used and decided if this will be a one
#time thing or allow it to last over time
#long term use will have a use, but a dedicated system might handled it instead of
#having the actions float around expecting the owner to clear them eventually
#with a dedicated system, it could listen to owner remove signals to auto clean up
#and a place to switch ownership to prevent the cleanup logic
#NOTE: there some limits to the state such either the action knows it or the state knows the action
#the latter one would be more useful but require actions to take the state as a parameter to
#reduce dependices. the system or owner would keep both

#NOTE:this is a safe notify incase the action state changes
#dedicated signals(of extended classes) can still work, but can break on chain action events.
#TODO: make sure to try to call set_data so this is called
signal data_changed(key:String, value:Variant)

#NOTE: actions are usally static. action signals could be used, but it be more
#reliable to use the state to signal since there should be one state per event and it holds
#all the nessary infomation
##emit after setup is called and the state is vaild. if not vaild, this won;t be call
##and the action should be assume failed. failed should be called in this case
signal ready(data:Action_State)
signal failed(data:Action_State)
signal started(data:Action_State)
signal ran(data:Action_State)
signal ended(data:Action_State)
##signal that this state is no long in used and that handler should free it
##instance actions should have this called after run. may need to add a flag 
##to state to manually manage the state, but dispose dose not delete or free it,
##all it dose it tell holder to null their ref so it can be free. Owner could still
##keep it untill it is finished with it.
signal disposed(data:Action_State)


#old key consts. on end might not be used in fav of state ended signal once it is all
#hooked up
#NOTE: the fishing seems to use on end and should be checked out and see if it can
#be applied to the new signal approach. also it uses referred so need to see if 
#it should stop using that check and reroute the logic to the action system if nessary
#Note: if the action is delayed, then fishing just need the action data and triggure the
#correct events such as run, on end, and even disposed if action_state is not managing it
#it may be an example of cases where action system do not need to manage a action though, 
#but the new events calls should be manage by the fishing game
const KEY_ON_END : String = '$on_end'
const KEY_IS_REFERRED : String = '_is_referred'
const KEY_IS_CANCELED : String = '_is_canceled'

#TODO: the owner and target might need to be stored in
#the _data, but the issue is the data probably should not
#store ref of object (only dict and array)
#if action state needs to be saved to disk, then
#these varibles should be converted to something that can
#be relinked on load. NOTE: this state may not need to be saved
#to disk and if such cases are needed, the node handling that state
#could try to convert the data to something it can load.
#NOTE: action state should act as an interface to data,
#but could hold its own data as long as the current system supports
#passing as a action state. _data acts more as a raw way to acess data
#that wont be loss if action state changes (such as a new action using
#an old action's state).

##the one that calls the actions. most likly character2d or a container node
var owner : Node : 
	set(value):
		set_data('_owner',value)
	get:
		if !is_instance_valid(get_data('_owner', owner)):
			set_data('_owner',null)
			return null
		return get_data('_owner', owner)

##the one the action effects. most likly interaction component or
##null. maybe a character2d or some other node 
var target : Node : 
	set(value):
		set_data('_target',value)
	get:
		if !is_instance_valid(get_data('_target', target)):
			set_data('_target',null)
			return null
		return get_data('_target', target)


#NOTE: the action state might not be used for extended action
#other systems would keep track of the action.
#this is here incase it is still being used
##NOTE: This may be used as long as action do not store it and acess it via function parameter
##but it might be removed if there an easy exteranl way to get the action ref
##The action that is or last used this state..but it be easier to store the action
##in the action state and store the state in the action system
var action : Base_Action : 
	set(value):
		set_data('_action',value)
	get:
		return get_data('_action',action)
		
##state if the action data is being handled
##by a diffrent system. This is used to see if
##a action transfer ownership of it state during its run logic.
##This means the action dose not really end after run, but ends 
##sometime later. '$on_end' may be added to the data that should be 
##called when the action is done. 
var is_referred : bool = false :
	set(value):
		_data.set(KEY_IS_REFERRED,value)
	get:
		return _data.get(KEY_IS_REFERRED, is_referred)

##This is for referred cases to state the action was force ended instead of natural
##used to stop state changes from happening on end depending on the system that handles it.
var is_canceled : bool = false:
	set(value):
		_data.set(KEY_IS_CANCELED,value)
	get:
		return _data.get(KEY_IS_CANCELED, is_canceled)
		
var is_disposed : bool = false:
	set(value):
		_data.set("_is_disposed",value)
	get:
		return _data.get("_is_disposed", is_disposed)

##an optinal flag to suto disposed on end. If not set, the node managing this
##needs to call disposed when it is finished with it. An action might also call
##it on its state if design that way.		
var disposed_on_end : bool = false:
	set(value):
		_data.set("_disposed_on_end",value)
	get:
		return _data.get("_disposed_on_end", disposed_on_end)

##The action init (or every) run call will be delay by this amount if the handler
##supports it. Note that the action may also have a property like this
##and this will either override it or extends it depending on the action
##best assume the action will set it and not modify this value
##and action should be extended to increase or decrease this base on 
##modifies in the state
var activation_delay: float = 0.0:
	set(value):
		_data.set("_activation_delay",value)
	get:
		return _data.get("_activation_delay", activation_delay)
	

#will use a dictionary instead of data
#and handle the action state more of a container and
#interface with the data (all properties related to the data
#would be stored in the data and the properties in the class
#will fetch and store to the data while mantaining types and formats)
var _data :Dictionary[String,Variant]

##return the raw data dictionary
func get_data(key:String, default:Variant= null)->Variant:
	return _data.get(key, default)

##this will emit data_changed if the data is changed. cull_null
##is used to remove null entries from the data.
##NOTE: Data can be changed without it being emitted
##at cases where a new action claimes an old action state.
func set_data(key:String, value:Variant, cull_null:bool = false)-> void:
	var old_value = _data.get(key)
	if cull_null and value == null:
		_data.erase(key)
	else:
		_data.set(key,value)
	if old_value != value:
		data_changed.emit(key,value)
		
##DEPRECATED
func get_action() -> Base_Action:
	return action

#assign a callback to call on end. if callback is null,
#then it will remove it from data

#call the end logic if assign.
#NOTE: might need to clear it after? depends on if all ref
#are cleared when the action state is removed
#also depends on if this should be the final end logic.
#NOTE: may keep this function so logic can be ran on end here
#could also have run and stuff instead of expecting outter to emit the signals
func end()->void:
	ended.emit(self)
	if (disposed_on_end):
		dispose()
	#get_data(KEY_ON_END, func():pass).call(is_canceled)

func dispose():
	is_disposed = true
	disposed.emit(self)

func _init(new_owner:Node, new_target:Node = null,data:Dictionary[String,Variant]={}) -> void:
	#NOTE: decided if the meta pass should be used or duplicated. the caller
	#could pass a ref it tracks or duplicate it not the case, but may be misleading
	#where it could use the action state instead
	#NOTE: data need to be set first
	_data = data
	#TODO: Remove setting object meta 
	#if !data.is_empty():
	#	for key in data:
	#		set_meta(key, data[key])
	owner = new_owner
	target = new_target
	
