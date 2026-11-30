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
func is_vaild_state(data:Action_State)->bool:
	if (!data):
		return false
	if (!data.owner):
		return false
	return true

##setup the state. should be called before run or anything that acess the state
func setup(data:Action_State) -> bool:
	if (_setup(data)):
		data.ready.emit(data)
		return true
	data.failed.emit(data)
	return false

func run(data:Action_State) -> bool:
	#NOTE: action is likly to fail if action state is null
	#but some action do not make use of an action state
	#TODO: decide how to handle if action pass is null
	#chain action would need a proper state, so having one with
	#null values may be ideal (but could still break)
	if data:
		#NOTE: action state probably should not know about it action?
		#keeping this here, but m ay default to having action unknown
		#and let extended actions decided if they need theirselves stored
		#(also chain actions would work better if they store the starting action
		#and the progress state or the current action...if needed. such cases
		#may not be needed)
		data.action = self
	if (!_start(data)):
		_end(data)
		return false
	if (!_run(data)):
		_end(data)
		return false
	return true


func _setup(data:Action_State)->bool:
	return true
##allow setting up the state before run calls started on the state
##also allow early cancelation.
##return true if the action is still running
func _start(data:Action_State)->bool:
	if (is_vaild_state(data)):
		#note: started may get called once or more than once. it is to notify the state is ready
		#for that action and should have all the nessary info. it being called more than once
		#means the state is just been update to a setup state again (and before the _run logic
		data.started.emit(data)
		return true
	return false

func _run(data:Action_State) -> bool:
	#ran wont be called if run failed
	data.ran.emit(data)
	#By default it will end on the first run. repeating actions should override this
	#and call end when the loop ends
	return _end(data)
	return true

##allow handling the end case. return true if it ends as expected
##and false if cancled or failed unexpectly
func _end(data:Action_State)->bool:
	data.ended.emit(data)
	return true
	
