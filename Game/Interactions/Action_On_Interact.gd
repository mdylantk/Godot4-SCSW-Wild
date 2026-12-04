class_name Action_On_Interact extends Interactive_Data

#cont strings to use as keys so they are located at one spot
#const key_end_interact : String = '$end_action'
const KEY_ACTION : String = 'action'
const KEY_ACTION_STATE : String = 'action_state'

@export var action : Base_Action

func on_action_end(action_state:Action_State):
	end_interact(action_state.is_canceled)
	action_state.ended.disconnect(on_action_end)

func _run():
	if action != null:
		#var action_state = Action_State.new(interactor,interactee)
		var action_state = action.setup_state()
		action_state.owner = interactor
		action_state.target = interactee
		action_state.targets.append(interactee)
		#TODO: decide if action need to be stored
		data[KEY_ACTION] = action
		data[KEY_ACTION_STATE] = action_state
		#NOTE: action system may take over the bulk of the work or this need to provide
		#if it should let the action system manage it or if it should manage it itself
		#Note: the action system is meant to not depend on the action system node
		#and the node/class is to make debuging, monitering, and exicuting of actions
		#simple and universal (at the cost of all long term actions being manage at global level
		#if using the global manager
		var vaild_action : bool = Action_System.run_action(action_state)
		#var vaild_action : bool =  action.run(action_state)
		
		if vaild_action and action_state.is_referred:
			action_state.ended.connect(on_action_end)
			return
		
	end_interact()
