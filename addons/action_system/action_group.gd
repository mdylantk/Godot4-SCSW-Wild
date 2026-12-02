class_name Action_Group extends Base_Action

#NOTE: This will run all vaild actions as long as
#the conditions are met.

@export_enum("AND","OR") var comparison:int
@export var conditions : Array[Base_Conditional]
@export var actions : Array[Base_Action]

const comparison_state: Array[bool] = [true,false]

func _run(action_state:Action_State) -> bool:
	var is_true:bool = comparison_state[comparison]
	for condition:Base_Conditional in conditions:
		if comparison == 0:
			if !condition.is_true(action_state):
				break
		elif comparison == 1:
			if condition.is_true(action_state):
				is_true = true
				break
	if is_true:
		for action:Base_Action in actions:
			run_sub_action(action,action_state)
	action_state.ran.emit(action_state)
	return true
