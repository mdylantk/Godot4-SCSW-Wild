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

var _data :Dictionary[String,Variant]

#NOTE: timer slot are reserver for possible timers for this action
#they should not be transfered nor saved (except current time).
#on save, it may need to save the time it is at, but timers should 
#be handled externally and what assign them should reassign them on load
#additinal timers may be added to data or an extended state, but that action
#will decided how they are treated
var delay_timer:Object
var interval_timer:Object
#cooldown probably won't have a timer. it can compare the last time between 
#runs and just fail the action if it in cooldown
#var cooldown_timer:Object

#Note: owner will be the trigger and if the trigger is not the correct type, 
#then target self actions would fail
##the one that calls the actions and is consider the self target
var owner : Object #: 


#TODO: need to try to use targets instead
##the one the action effects. most likly interaction component or
##null. maybe a character2d or some other node 
var target : Object


#NOTE: targets may be an array of dictionaries containing a target node or object
#and data on the type of target it is. aka is an event data on them
#so checkers need to check the type and extract target if it a dictionary
#else it be an object. 
#NOTE: maybe it should be an array of object and the event can be inside data
#using the enemy as a key
var targets : Array[Object] 

#NOTE: the action state might not be used for extended action
#other systems would keep track of the action.
#this is here incase it is still being used
##NOTE: This may be used as long as action do not store it and acess it via function parameter
##but it might be removed if there an easy exteranl way to get the action ref
##The action that is or last used this state..but it be easier to store the action
##in the action state and store the state in the action system
var action : Base_Action #:
	#set(value):
	#	set_data('_action',value)
	#get:
	#	return get_data('_action',action)

#NOTE: Addition times may be stored base on the action, but these should be the most
#common or used
##This is the miliseconds passed between the engin starting and this state being created
##Note: this is not useful for saving and is more useful for getting the time passed
##since creation. #NOTE: may be set during set_up as well as _init. setup usally called
##before action is used while init will just state the default so it is not 0
var creation_time : int 
		
##This is the miliseconds passed between the engin starting and this state last ran being called
##defaulting to the system time since it is simple. action can then cacilated the time pass
##from one or all of the three values
##NOTE: this will only be set if it ran succesfully or unless _ran set it but return false
var ran_time : int 

##This is the miliseconds passed between the engin starting and this state last end being called
##need to subtracted this by creation time to get time pass before end and then subtract bt
##time passed since ran to get the diffrence from ran and end
var end_time : int 



#Note: this may need cleanup. creator of actions should connect to sub action's
#disposed signal and remove it from sub_actions and either end or dispose itself once it is 
#empty. may need to decided how parent action should dispose while having subaction
#could end it or dispose it. probably end with a cancel and then disposed
##this is reserve for actions that calls multiple actions so they can be monitored
##and managed after being called with the primary state
var sub_actions: Array[Action_State]


#NOTE: removing the setter on some properties that probably should not
#live in data. I kept the getter incase data override them 
#except is_disposed since that should be not saved or transfered
#some probably should not be overrided in data, but keeping it just in case
#since it is unlikly they will be set. Disabling should be only fo things that
#that should not be saved and not be transfer to a new state
	
##state if the action data is being handled
##by a diffrent system. This is used to see if
##a action transfer ownership of it state during its run logic.
##This means the action dose not really end after run, but ends 
##sometime later. '$on_end' may be added to the data that should be 
##called when the action is done. 
var is_referred : bool = false :
	#set(value):
	#	_data.set(KEY_IS_REFERRED,value)
	get:
		return _data.get(KEY_IS_REFERRED, is_referred)

##This is for referred cases to state the action was force ended instead of natural
##used to stop state changes from happening on end depending on the system that handles it.
var is_canceled : bool = false:
	#set(value):
	#	_data.set(KEY_IS_CANCELED,value)
	get:
		return _data.get(KEY_IS_CANCELED, is_canceled)
		
var is_disposed : bool = false#:
	#set(value):
	#	_data.set("_is_disposed",value)
	#get:
	#	return _data.get("_is_disposed", is_disposed)
	
##A flag so the action knows if it should call end on action
var is_ended : bool = false

##The action init (or every) run call will be delay by this amount if the handler
##supports it. Note that the action may also have a property like this
##and this will either override it or extends it depending on the action
##best assume the action will set it and not modify this value
##and action should be extended to increase or decrease this base on 
##modifies in the state
var delay: int = 0:
	get:
		return _data.get("delay", delay)
		
var interval: int = 0:
	get:
		return _data.get("_interval", interval)

var cooldown: int = 0:
	get:
		return _data.get("_cooldown", cooldown)
		
var max_cycles: int = 0:
	get:
		return _data.get("_max_cycles", max_cycles)
		
var cycles: int = 0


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

func dispose():
	is_disposed = true
	disposed.emit(self)
	#NOTE: if sub actions states are needed to be reused or their
	#state salvage, then do so on the dispose signal callback
	#and remove from subaction if need to prevent disposal or early ending 
	for action_state in sub_actions:
		action_state.end(true)
		action_state.dispose()
	#wipe the state. dispose should free this. end should be used to state the end of a cycle
	#or stage in an action
	#note: the last step may be commented out for debugging disposed actions
	owner = null
	target = null
	targets.clear()
	sub_actions.clear()
	_data.clear()
		
#NOTE: will just take a optional action state. data can be added afterwards
func _init(owning_state:Action_State = null) -> void:
	#NOTE: data is to allow setting dynamic varibles eaier and to bulk copy properties
	#from a state to a new state. currently the full state lives in _data
	#this may change to some properties later that should not need to be saved or
	#transfered
	if (owning_state):
		_data = owning_state._data.duplicate()
		owner = owning_state.owner
		target = owning_state.target
		targets.assign(owning_state.targets)
	#TODO: Remove setting object meta 
	#if !data.is_empty():
	#	for key in data:
	#		set_meta(key, data[key])
	#owner = new_owner
	#target might not be needed. even owner should not be need outside of having its lifetime tied to
	#though target should be in data while owner do not need to be
	#may keep owner as a way to tell if it own and to force ownership and a way to null actions that
	#creator or target is no long around to make use of it (while setting owner to action system instance
	#allow it to stay vaild)
	#target = new_target
	creation_time = Time.get_ticks_msec()
	
