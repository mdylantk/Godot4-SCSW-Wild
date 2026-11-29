##This is to allow movement logic to be esaier to reuse and swap out
##the main goal is to provide how directional movement is handled
##with support of adding additinal forces and how it could be applied
class_name Movement_Component_2D extends Resource

@export var default_max_speed : float = 100:
	set(value):
		if (max_speed == default_max_speed):
			max_speed = value
		default_max_speed = value

@export var default_sprint_modifier : float = 1.0 :
	set(value):
		if (sprint_modifier == default_sprint_modifier):
			sprint_modifier = value
		default_sprint_modifier = value
		
##if true, this should be clone when ever assign as a momenent component
@export var is_template :bool = false

var max_speed: float = default_max_speed
var sprint_modifier : float = default_sprint_modifier

##This is the sprint flag, but it is a float incase it needs to be handle as
##an input strength
var sprint_strength : float = 0.0

func get_sprint_factor(body:PhysicsBody2D)->float:
	#since top_down dose not need to know about floors, then it is fine to treat
	#it as floating. just need to make sure the default state is correct
	if (body is CharacterBody2D):
		if (body.motion_mode == CharacterBody2D.MOTION_MODE_GROUNDED):
			if(!body.is_on_ceiling() and !body.is_on_floor() and !body.is_on_wall()):
				return 1.0
	return sprint_modifier*sprint_strength+1.0


#NOTE: keep function getter but return max speed or current speed plus max or accelration
func get_push_force(body:PhysicsBody2D)->float:
	return max_speed

var forces:Dictionary[String,Vector2]

func apply_forces(direction:Vector2, body:PhysicsBody2D, delta:float=1.0)-> bool:
	if (body is CharacterBody2D): 
		for id in forces:
			body.velocity += forces.get(id)
		return true
	return false
func apply_velocity(direction:Vector2, body:PhysicsBody2D, delta:float=1.0) -> bool:
	if (body is CharacterBody2D):
		body.velocity = direction * max_speed * get_sprint_factor(body)
		return true
	return false

func apply_push(body:PhysicsBody2D, delta:float=1.0):
	if (body is CharacterBody2D):
		var force : float = get_sprint_factor(body) * get_push_force(body)
		for i in body.get_slide_collision_count():
			var other_body = body.get_slide_collision(i)
			if other_body.get_collider() is RigidBody2D:
				other_body.get_collider().apply_central_force(
					-other_body.get_normal() * force
				)
#may keep the body ref for more control on how things move around
func move(direction:Vector2, body:PhysicsBody2D, delta:float=1.0)->bool:
	apply_push(body, delta)
	var moved = apply_velocity(direction,body,delta)
	apply_forces(direction,body,delta)
	if (body is CharacterBody2D):
		body.move_and_slide()
	return moved
