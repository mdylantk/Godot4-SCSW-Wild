class_name Random_Action extends Base_Action

@export var actions : Array[Base_Action]

func _run(action_state:Action_State) -> bool:
	var action :Base_Action = actions.pick_random()
	if (!action):
		return false
	run_sub_action(action,action_state)
	action_state.ran.emit(action_state)
	return true
	#return actions.pick_random().run(action_state)
