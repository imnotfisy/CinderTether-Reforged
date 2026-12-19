extends RefCounted

var kind = 0
var values: Array = []
var goal: Array = []
var sequence: Array = []
var cursor = 0
var mistakes = 0

func begin(seed_value: int):
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value+713
	kind = posmod(seed_value,3)
	cursor = 0
	mistakes = 0
	values.clear()
	goal.clear()
	sequence.clear()
	if kind==0:
		for i in range(3):
			values.append(0)
			goal.append(rng.randi_range(1,3))
	elif kind==1:
		# A three-switch circuit. Generate the target from a reachable switch state.
		values = [0,0,0]
		goal = [0,0,0]
		var mask = rng.randi_range(1,7)
		for i in range(3):
			if mask & (1<<i):
				for j in range(3):
					if absi(i-j)<=1: goal[j] = 1-int(goal[j])
	else:
		sequence = [0,1,2,3]
		for i in range(3,0,-1):
			var j = rng.randi_range(0,i)
			var tmp = sequence[i]
			sequence[i] = sequence[j]
			sequence[j] = tmp
		goal = sequence.duplicate()

func press(index: int) -> bool:
	if index<0 or index>3: return false
	if kind==0:
		if index<3: values[index] = (int(values[index])+1)%4
	elif kind==1:
		if index<3:
			for j in range(3):
				if absi(index-j)<=1: values[j] = 1-int(values[j])
	else:
		if index==sequence[cursor]:
			cursor += 1
		else:
			cursor = 0
			mistakes += 1
	return solved()

func solved() -> bool:
	return cursor==4 if kind==2 else values==goal
