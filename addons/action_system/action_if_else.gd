class_name Action_If_Else extends Base_Action

@export var condition : Base_Conditional
@export var true_action : Base_Action
@export var false_action : Base_Action

func _run(action_state:Action_State) -> bool:
	var is_true = false
	if condition != null : 
		is_true = condition.is_true(action_state)
	if is_true:
		if true_action == null : return false
		run_sub_action(true_action,action_state)
		#true_action.run(data)
	else:
		if false_action == null : return false
		run_sub_action(false_action,action_state)
		#false_action.run(data)
	action_state.ran.emit(action_state)
	return true
