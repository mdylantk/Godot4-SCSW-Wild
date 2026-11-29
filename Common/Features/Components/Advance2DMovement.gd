class_name Advance2DMovement extends Movement_Component_2D

@export var acceleration : float = 256
#NOTE TODO: should add an option to loose all acc velocity when colling with a wall
@export var deacceleration : float = 256
var acceleration_velocity : Vector2


func apply_velocity(direction:Vector2, body:PhysicsBody2D, delta:float=1.0) -> bool:
	if (body as CharacterBody2D):
		if (direction == Vector2.ZERO):
			acceleration_velocity = acceleration_velocity.move_toward(Vector2.ZERO,deacceleration*delta)
		else:
			if (body.is_on_floor()):
				acceleration_velocity = acceleration_velocity.move_toward(
					direction * max_speed * get_sprint_factor(body),
					acceleration*get_sprint_factor(body)*delta
					)
			else:
				acceleration_velocity = acceleration_velocity.move_toward(
					direction * max_speed,
					acceleration*delta
					)
			
		body.velocity = acceleration_velocity
		return true
	return false
