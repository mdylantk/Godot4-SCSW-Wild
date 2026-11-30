class_name A_Start_Pounce_Fishing extends Base_Action

@export var random_table: Random_Table_Resource

@export var ui_state : UI_State = UI_State.get_default_instance()

func _setup(action_state:Action_State)->bool:
	#set up the state. since fishing game is handling it, it need to be marked as
	#referred
	action_state.disposed_on_end = true
	action_state.is_referred = true
	return true

#verifing if it can run
func _start(action_state:Action_State)->bool:
	if random_table:
		return super(action_state)
	#if ending early do to lack of datam then flaged as canceled unless
	#canceled is reserverd for a more extream cased
	action_state.is_canceled = true
	return false

func _run(action_state:Action_State) -> bool:
	if random_table:
		ui_state.pounce_fishing_state.random_table = random_table
		#ui_state.pounce_fishing_state.interactor = action_state.owner
		ui_state.pounce_fishing_state.action_state = action_state
		ui_state.pounce_fishing_state.start.emit()
		action_state.ran.emit(action_state)
		return true
		#return super(action_state)
	#TODO: add the fishing state to the ui state
	#acess that state and set the random table and other settings,
	#trigger the start logic, and then return true as long as everything ran
	return false
