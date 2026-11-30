@tool
##this is a manager for the action system to support monitoring actions called through it
class_name Action_System extends Node
static var manager:Action_System
#NOTE:will store the state and not the action and the state should have a vaild action
#else the action is not vaild for rerun
#NOTE: there are actions and conditinals. ideally an action will hold a conditions
#for active actions


#TODO NOTE: some action arrays could be appended smart (first in first out
#so the array is flip before removal and then flip back for like 2-3 times the size of array)
#other wise a custom support may be needed if arrays grow too large
#this one finds instead of erase entries and null them and then pass that index
#to a array or dictionary. probably an array with filter support and have the low 
#index first. then when adding to the array will fill null values first
#and then append. also need to run a resize function after either each time or 
#after a size change (like the index array reaching 0, resize the main array
#by looping from end to start and poping every null value untill one is reach
#NOTE: this have an issue that it may have overhead if done in gdscript
#and probably should not be added unless many actiongs get managed or monitored
#(probably like over 100 or 1000)#NOTE: only do above is nearing or going pass 1k
#or operations somehow handles hundreds per update fore serveral dozen updates in a row
#NOTE so it is more likly the above idea will be used if this si convert to c++
#and there not a better existing system (aka check out if list is like js lists or better)

##the action system will log other actions under active actions
@export var monitor_other_actions:bool=true
##other actions usally are ran and disposed in a frame. This
##will delay the action system from disposing right after being ran
##so the action state can be read
@export var other_actions_disposed_delay:float=10.0
var active_actions: Array[Action_State]

##stored action managed by this that is being handled by a diffrent system. This acts as a
##memeory checker to see if there any loss actions that failed to call disposed when finished
var referred_actions: Array[Action_State]

##stores actions that will be called later and is used to monitor them
##TODO: provably should log the time it was assign here to caculate how long it been in the array
var delayed_actions: Array[Action_State]

##list the last action state to be handled
@export var monitor_last_action: bool = true
var last_action:Action_State

#TODO: the action system probably should ref its base classes indirectly
#such as varibles or static varibles under the autoload if it to be a proper
#plugin. for now it is not nessary since it is a lib under the plugin folder

#TODO: should add setter and getter for active actions, also a run loop that
#verify and run actions. Note: may need more than one active action arrays base
#on how it is called. some may get directly called after, other may get called a
#frame after, other may get called after x amount of time, while the rest will be 
#called every tick or every second or x seconds(may share a timer or each gets their own timer

##return true if action state is vaild to be used as an action
##It needs an owner. An owner help state if it is still being managed by a node
##also need an action to be able to run internally, but it not nessary and can be checked
##directly. may add a is_vaild to the action or state but this is more dependent on the action
static func is_vaild_state(state:Action_State)->bool:
	if (state.owner):
		return true
	return false

	#NOTE: state need to be diffrent per action else thing get shared that not ment to be shared
	#but need state to be connected to before the action is ran.\
	#could pass an action and a state and expect the state to be new. if action is noy null
	#could be used to check, but action may be asign before so it better to state to make
	#a new state per action (and owner/target(s) combo) 
static func run_action(state:Action_State, action:Base_Action = null, manager:Action_System = Action_System.manager)->bool:
	if (!action):
		action = state.action
	assert(action,"No vaild action passed or stored in action state.")
	state.action = action
	
	var sucess:bool

	if(manager):
		#set up the state and return if failed
		#also disposing since it assumed to be managed
		if (!action.setup(state)):
			state.dispose()
			return false
		
		#this is a debug var to see the state of the last action
		#since active actions should be empty since they should be disposed
		#right after
		if (manager.monitor_last_action):
			manager.last_action = state
		
		#End early if failded. not sure if disposed should be called
		#but if a manger is passed, then it should be managed by the manger
		
		
		#NOTE: referred mean that something else managing this and this will only
		#monitor them for debugging reasons. So do not referred if expectin this 
		#system to managed when disposed is called or additinal run is called
		if (state.is_referred):
			sucess = action.run(state)
			manager.referred_actions.append(state)
			state.ended.connect(manager.on_action_end)
			state.disposed.connect(manager.on_action_disposed)
			#return early to diable disposed
			return sucess
		elif(state.activation_delay > 0.0):
			manager.delayed_actions.append(state)
			state.ended.connect(manager.on_action_end)
			state.disposed.connect(manager.on_action_disposed)
			manager.get_tree().create_timer(state.activation_delay).timeout.connect(
				manager.run_delayed_action.bind(state),4
			)
		else:
			sucess = action.run(state)
			
			manager.manage_other_action(state)
			return sucess
			#TODO:
			#other cases should be handle before the active action debug array case
			#and return once set up correctly
			#activation_delay
			#for debugging, will store all actions as active actions if not handled
			#by other means
			#NOTE: this will fail on dispose on end cases. such cases wont be logable here
			#and will need to depend on last action or a diffrent approch
			#also will ignore all states that dispose on end to reduce overhead for this debug
			if (manager.monitor_other_actions and !state.disposed_on_end):
				manager.active_actions.append(state)
				state.ended.connect(manager.on_action_end)
				state.disposed.connect(manager.on_action_disposed)
				if (manager.other_actions_disposed_delay > 0):
					manager.get_tree().create_timer(manager.other_actions_disposed_delay).timeout.connect(
						func():
							state.dispose()
					,4)
					#NOTE: returning here since this one case manage disposing
					return sucess
			#NOTE: should note return for active_actions since they should be disposed
			#on end if not handled elsewhere
			
		manager.manage_action(state)
	else:
		if (!action.setup(state)):
			return false
		sucess = action.run(state)
	#NOTE: referred might only get flaged on after run is ran first
	#also may need to think if all functions should start at run to decided
	#if it started or running an aditinal time (it easier with one call though)
	
	#NOTE: wont disposed states not managed by action system
	#caller should manage it themselves in that case
	return sucess
	#also could add signals to notify when one starts, but rather have the ones with the
	#state ref connects to the state.

##free all ref to the passed action state for this node
func free_action(action_state:Action_State):
	active_actions.erase(action_state)
	referred_actions.erase(action_state)
	
func on_action_end(action_state:Action_State):
	action_state.ended.disconnect(on_action_end)

func on_action_disposed(action_state:Action_State):
	action_state.disposed.disconnect(on_action_disposed)
	free_action(action_state)

func manage_other_action(action_state:Action_State):
	if (action_state.is_disposed):
		#return if disposed since the state is invaild by the time this is called
		return
	if (monitor_other_actions and !action_state.disposed_on_end):
		active_actions.append(action_state)
		if (!action_state.ended.is_connected(on_action_end)):
			action_state.ended.connect(on_action_end)
		if (!action_state.disposed.is_connected(on_action_disposed)):
			action_state.disposed.connect(on_action_disposed)
		if (other_actions_disposed_delay > 0):
			get_tree().create_timer(other_actions_disposed_delay).timeout.connect(
				func():
					action_state.dispose()
			,4)
	else:
		manage_action(action_state)

func manage_action(action_state:Action_State):
	if (!action_state.disposed_on_end):
		action_state.dispose()
#todo: this and run should also set up looping actions and any other types.
#this is just delaying the run code, but anything else that happen after a managed
#run should also happen here. so disposed need to only be called if this is an one use
#action (with no auto disposed) when that data is added. may make a manage action function that 
#dose that
func run_delayed_action(action_state:Action_State):
	manager.delayed_actions.erase(action_state)
	var sucess = action_state.action.run(action_state)
	#NOTE: Before this should match the correct case for dedicated managed type
	#and then run other if non was handled
	manage_other_action(action_state)
	return sucess

func _init() -> void:
	if (!Action_System.manager):
		Action_System.manager = self
