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

var periodic_actions: Array[Action_State]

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

static func run_action(state:Action_State, manager:Action_System = Action_System.manager)->bool:
	var action : Base_Action = state.action
	assert(action,"No vaild action.")
	
	if(manager):

		if (manager.monitor_last_action):
			manager.last_action = state

		if (state.is_referred):
			state.ended.connect(manager.on_action_end)
			state.disposed.connect(manager.on_action_disposed)
			manager.referred_actions.append(state)
			return action.run(state)
		elif (state.delay > 0.0):
			manager.manage_delay_actions(state)
			return true
		elif (state.interval > 0):
			manager.manage_periodic_action(state)
			#NOTE: should run it when called and if it need to be started later, 
			#use a delay since delay is only applied on the first run since it is
			#called from the action system run, each run after is called directly on the action
			return state.action.run(state)
		else:
			#active actions should monitor all actions if enable so need to be
			#added about the run so it can log it
			#NOTE:TODO: any instance one time actions may not give much info except
			#that they been called so this may not be too useful outside of debugging
			manager.manage_other_action(state)
			return action.run(state)
			
		manager.manage_action(state)
	return action.run(state)

##free all ref to the passed action state for this node
func free_action(action_state:Action_State):
	#active_actions.erase(action_state)
	referred_actions.erase(action_state)
	delayed_actions.erase(action_state)
	periodic_actions.erase(action_state)
	if (action_state.interval_timer):
		action_state.interval_timer.time_left = 0
	#TODO: also remove the connected afunc for periodics
	
	if (action_state.delay_timer):
		action_state.delay_timer.time_left = 0
	if (other_actions_disposed_delay > 0 and active_actions.has(action_state)):
		get_tree().create_timer(other_actions_disposed_delay).timeout.connect(
			func():
				active_actions.erase(action_state)
		,4)
	
#may need to remove this. dispose is more importain
func on_action_end(action_state:Action_State):
	action_state.ended.disconnect(on_action_end)

func on_action_disposed(action_state:Action_State):
	action_state.disposed.disconnect(on_action_disposed)
	#null timers just to be safe #NOTE TODO make sure to check if it is the correct
	#timer instances, though the timers set should be done by this system if managed by it
	free_action(action_state)
	if (action_state.delay_timer is SceneTreeTimer):
		#NOTE: as long as the timer callback is auto cleared, then can null
		#else need to either store the callable instance or clear all connections
		#on the timer
		action_state.delay_timer=null
	
func connect_to_action(action_state:Action_State):
	if (!action_state.ended.is_connected(on_action_end)):
		action_state.ended.connect(on_action_end)
	if (!action_state.disposed.is_connected(on_action_disposed)):
		action_state.disposed.connect(on_action_disposed)

func manage_delay_actions(action_state:Action_State):
	connect_to_action(action_state)
	action_state.delay_timer = manager.get_tree().create_timer(action_state.delay*0.001,false)
	manager.delayed_actions.append(action_state)
	action_state.delay_timer.timeout.connect(
		manager.run_delayed_action.bind(action_state),CONNECT_ONE_SHOT
	)

func manage_periodic_action(action_state:Action_State):
	if (action_state.is_disposed):
		#return if disposed since the state is invaild by the time this is called
		return
	connect_to_action(action_state)
	manager.periodic_actions.append(action_state)
	action_state.interval_timer = manager.get_tree().create_timer(action_state.interval*0.001,false)
	action_state.interval_timer.timeout.connect(
		manager.run_periodic_action.bind(action_state),CONNECT_ONE_SHOT
	)

func manage_other_action(action_state:Action_State):
	if (action_state.is_disposed):
		#return if disposed since the state is invaild by the time this is called
		return
	if (monitor_other_actions):
		active_actions.append(action_state)
		connect_to_action(action_state)
	else:
		manage_action(action_state)

func manage_action(action_state:Action_State):
	#should dispose itself when ready
	pass

func run_delayed_action(action_state:Action_State):
	manager.delayed_actions.erase(action_state)
	#clear the timer. the timer set should be the one this assigned
	#should use loop timer for any kind of repeating
	if (action_state.delay_timer is SceneTreeTimer):
		action_state.delay_timer=null
	if (action_state.is_disposed):
		return
	#NOTE: Before this should match the correct case for dedicated managed type
	#and then run other if non was handled
	if (action_state.interval > 0):
		manager.manage_periodic_action(action_state)
	else:
		manage_other_action(action_state)
		
	action_state.action.run(action_state)

func run_periodic_action(action_state:Action_State):
	if (action_state.is_disposed):
		if (action_state.interval_timer is SceneTreeTimer):
			action_state.interval_timer=null
		return
	action_state.action.run(action_state)
	if (action_state.interval > 0):
		action_state.interval_timer = manager.get_tree().create_timer(action_state.interval*0.001,false)
		action_state.interval_timer.timeout.connect(
			manager.run_periodic_action.bind(action_state),CONNECT_ONE_SHOT
		)

func _init() -> void:
	if (!Action_System.manager):
		Action_System.manager = self
