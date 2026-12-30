extends RefCounted

static func shoreline(w):
	# Find an open stretch of bank with space on both sides for the test.
	for y in range(-220,220,12):
		for x in range(-420,420,12):
			var cell = w.start+Vector2(x,y)
			if w.blocked(cell,0) and w.blocked(cell+Vector2.LEFT*24,0):
				if not w.blocked(cell+Vector2.RIGHT*48,35): return cell+Vector2.RIGHT*12
	return Vector2.INF
