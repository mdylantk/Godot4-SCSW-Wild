class_name Base_Action extends Resource


#NOTE: Actions are meant to be read only. Action data is the 
#instance state of the action while actions contains the editor set
#values. (this is not set in stone. New actions could be created at
#run time, but this is design to help add logic to nodes).
#NOTE: Actions should return true unless it is force to be canceled
#or if it need a fail case. This is more a future prediction that an action
#fail may cause a sequence of actions to end or just to check to see if action
#was sucessful.
#NOTE: the return bool could be for cases that did not go well or failed instead
#of being canceled cases. canceled cases can be handle in the data
#TODO: deicide and make sure false is return (probably return true of handled
#and false means something went wrong and action ran did not do anything)

##a state verifcation that could be used to check a state before running or during
func is_vaild_state(action_state:Action_State)->bool:
	if (!action_state):
		return false
	if (!action_state.owner):
		return false
	if (action_state.is_canceled or action_state.is_ended or action_state.is_disposed):
		return false
	return true


func get_action_state_class()->Object:
	return Action_State

##returns a Action_State for this action intstance.
##this will also reset some of the state properties
##NOTE: data may be the data of an existing state. 
func setup_state(action_owner:Node, action_target:Node = null,data:Dictionary[String,Variant]={}) -> Action_State:
	var action_state:Action_State = get_action_state_class().new(action_owner,action_target,data)
	action_state.action = self
	#resetting the canceled flag since it might exist in the data, but canceled should have been
	#handled before this (so might need to decided on how to hanlde if canceled exists before this)
	action_state.is_canceled = false
	_setup(action_state)
	return action_state

##run the action. return true if it sucessfuly ran, else return false
##if it failed or ended incorrectly
func run(action_state:Action_State) -> bool:
	#NOTE: return false for _start or _run only if wanting to 
	#end in a cancel. return true if end is handled in the functions
	if (!_start(action_state)):
		end(action_state,true)
		return false
	if (!_run(action_state)):
		end(action_state,true)
		return false
	return true

##runs the action's end logic. Note: this end a stage in the action,
##finish will clean up the action
func end(action_state:Action_State, cancel:bool = false)->void:
	if (cancel):
		action_state.is_canceled = true
	_end(action_state)
	action_state.is_ended = true
	action_state.ended.emit(action_state)

##runs the clean up logic base on the action and action state
##by default it will call action_state disposed logic which should
##leads to the action state being freed from memory if handled correctly
func finish(action_state:Action_State)->bool:
	_finish(action_state)
	action_state.dispose()
	return action_state.is_disposed

func _setup(action_state:Action_State)->bool:
	return is_vaild_state(action_state)
	
##allow setting up the state before run calls started on the state
##also allow early cancelation.
##return true if the action is still running
func _start(action_state:Action_State)->bool:
	if (is_vaild_state(action_state)):
		#note: started may get called once or more than once. it is to notify the state is ready
		#for that action and should have all the nessary info. it being called more than once
		#means the state is just been update to a setup state again (and before the _run logic
		action_state.started.emit(action_state)
		return true
	if (action_state.is_canceled or action_state.is_ended or action_state.is_disposed):
		print_debug("NOTE: action failed _start due to its action state's cancel flag,
			ended flag, or disposed flag being set true. Ignore if expected, else
			try to flag them all on before restaring, making sure to end the action
			correctly, or see if the handler is properly disposing the state"
		)
	return false

func _run(action_state:Action_State) -> bool:
	#ran wont be called if run failed
	action_state.ran.emit(action_state)
	#By default it will end on the first run. repeating actions should override this
	#and call end when the loop ends
	_end(action_state)
	return true
	

	
##allow handling the end cases. should call finish if the action needs to end 
##for good, else do not call it. by default it will finish on end.
func _end(action_state:Action_State)->void:
	finish(action_state)


	
##called before sub action is ran and is uused to connect to the state
##or emit additional signals before that action is ran
func _sub_action_ready(action_state:Action_State, owning_state:Action_State)->void:
	pass
##run an addition action
func run_sub_action(action:Base_Action, owning_state:Action_State):
	var new_state : Action_State = action.setup_state(owning_state.owner,owning_state.target,owning_state._data)
	_sub_action_ready(new_state,owning_state)
	owning_state.sub_actions.append(new_state)
	#NOTE: need to connect before run so instance actions get clean up
	new_state.disposed.connect(on_sub_action_disposed.bind(owning_state),4)
	Action_System.run_action(new_state)
	#action.run(new_state)
	
	
	
##this is a default function for actions that trigger additional actions
##NOTE: it is here so all actions have acess to the default and can override it 
func on_sub_action_disposed(action_state:Action_State, owning_state:Action_State):
	owning_state.sub_actions.erase(action_state)
	if (owning_state.sub_actions.size() == 0):
		end(owning_state)
		#NOTE: will only call disposed if the flag was not set
		if (!owning_state.is_disposed):
			owning_state.dispose()

##Overriable function to handle additional logic before disposed
##This can not be canceled and finish should only be called when the action
##is done for good.
func _finish(action_state:Action_State)->void:
	pass
	
