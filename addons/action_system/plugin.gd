@tool
extends EditorPlugin
const SINGELTON_NAME:String = "Action_System_Manager"
const SINGELTON_PATH:String="res://addons/action_system/action_system.tscn"


func _enable_plugin():
	add_autoload_singleton(SINGELTON_NAME, SINGELTON_PATH)
	if(Engine.has_singleton(SINGELTON_NAME)):
		if (!Action_System.manager):
			Action_System.manager == Engine.get_singleton(SINGELTON_NAME)
	

func _disable_plugin():
	if(Engine.has_singleton(SINGELTON_NAME)):
		if (Action_System.manager == Engine.get_singleton(SINGELTON_NAME)):
			Action_System.manager == null
	remove_autoload_singleton(SINGELTON_NAME)
	pass
