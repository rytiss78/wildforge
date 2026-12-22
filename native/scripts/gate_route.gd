extends RefCounted

# A hidden graph on the same four-metre vertices as RealmWorld's collision
# mesh. No terrain edits, tile walls, visible roads or per-frame path searches.
const STEP=4.
const NEIGHBOURS=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const LIMIT=240. # Inside every coastline, beyond every original gate.
var points=PackedVector3Array()
var gate=Vector3.ZERO
var blocked={}
var lane={}
var shrine_sites=[]
var shrine_paths=[]

# Mirror Vale and Thunder Dump already have tile networks. Prefer a detour
# to editing a tile. A level change occupies two cells (ramp then landing).
# Plan before caching so the terrain, minimap and party all see the same edges.
static func connect_tiles(lab: Dictionary,goal: Vector2):
	var terraces=lab.has("terraces")
	var width=Terraces.TILE if terraces else Labyrinth.CELL
	var n: int=lab.n
	var offset=Vector2.ONE*float(lab.origin)
	var spawn=Vector2i((-offset/width).floor())
	var end=Vector2i(((goal-offset)/width).floor())
	var start=spawn.y*n+spawn.x
	var target=end.y*n+end.x
	var costs={start:0}
	var floors={start:0}
	var prev={}
	var queue=[Vector2i(0,start)]
	while not queue.is_empty():
		var pair: Vector2i=queue.pop_back()
		var cur=pair.y
		if cur==target: break
		if -pair.x!=costs[cur]: continue
		var cell=Vector2i(cur%n,cur/n)
		for d in NEIGHBOURS:
			for steps in range(1,3 if terraces else 2):
				var t: Vector2i=cell+d*steps
				if t.x<0 or t.y<0 or t.x>=n or t.y>=n: continue
				var next=t.y*n+t.x
				var cost=int(costs[cur])+steps
				var floor_id: int=floors[cur]
				if terraces:
					if lab.level[next]<0 or Vector2(t-spawn).length()*width>216.: continue
					if steps==2:
						var mid=(cur+next)/2
						if lab.level[mid]<0 or Vector2(Vector2i(mid%n,mid/n)-spawn).length()*width<Terraces.START_CLEAR: continue
						var change=signi(lab.level[next]-floor_id)
						if change==0: continue
						floor_id+=change
						if lab.slope[mid]!=cur or lab.level[mid]!=floor_id: cost+=100
					if lab.level[next]!=floor_id or lab.slope[next]>=0: cost+=100
					if Vector2(t-spawn).length()*width<Terraces.START_CLEAR and floor_id!=0: continue
				elif not Labyrinth.open(lab,cell.x,cell.y,d.x,d.y):
					cost+=1000
				if cost>=costs.get(next,2147483647): continue
				floors[next]=floor_id
				costs[next]=cost
				prev[next]=cur
				var key=Vector2i(-cost,next)
				queue.insert(queue.bsearch(key),key)
	var to=target
	while prev.has(to):
		var from: int=prev[to]
		if terraces:
			lab.level[to]=floors[to];lab.slope[to]=-1
			if absi(to-from) in [2,2*n]:
				var mid=(from+to)/2
				lab.level[mid]=floors[to];lab.slope[mid]=from
		elif lab.maze[to] or lab.maze[from]:
			Labyrinth.open_edge(lab.east,lab.south,n,from,to)
		to=from

# Reserve fixed obstacles before searching. A half-edge allowance protects
# the space between neighbouring samples as well as the vertices themselves.
func exclude(p: Vector3,radius: float):
	var centre=Vector2(p.x,p.z)
	var origin=Vector2i((centre/STEP).round())
	var extent=ceili(radius/STEP)
	for z in range(-extent,extent+1):
		for x in range(-extent,extent+1):
			var cell=origin+Vector2i(x,z)
			if centre.distance_squared_to(Vector2(cell)*STEP)<=radius*radius: blocked[cell]=true

func clear_ground(w,cell: Vector2i) -> bool:
	if blocked.has(cell): return false
	var p=Vector2(cell)*STEP
	if p.length_squared()>LIMIT*LIMIT: return false
	if w.lava_at(Vector3(p.x,0,p.y)): return false
	var h=w.raw_height_at(p.x,p.y)
	# Keep both wheels away from cliff lips and maze walls. Each of the
	# terrain triangles has a grade below the player's 52 degree limit.
	for d in NEIGHBOURS:
		var q=p+Vector2(d)*STEP
		var edge=w.raw_height_at(q.x,q.y)
		if absf(edge-h)>3.: return false
		# A steep diagonal corner can catch the car even on a level edge.
		for sign_value in [-1,1]:
			var r=q+Vector2(-d.y,d.x)*STEP*sign_value
			if absf(w.raw_height_at(r.x,r.y)-edge)>3.: return false
	return true

func plan(w,preferred: Vector3):
	for mesa in w.climb_mesas:
		var c: Vector2=mesa.center
		exclude(Vector3(c.x,0,c.y),mesa.radius+(10. if mesa.kind=="steps" else 6.))
	for pad in w.climb_pads: exclude(pad.position,5.)
	if w.realm==3:
		for site in w.art.pyramids.sites:
			exclude(Vector3(site.center.x,0,site.center.y),site.radius+4.)
	var goal=Vector2(preferred.x,preferred.z)/STEP
	var target=Vector2i(goal.round())
	var target_clear=not blocked.has(target) and clear_ground(w,target)
	var start=Vector2i.ZERO
	var parent={start:start}
	var pending=[Vector3i.ZERO]
	var best=start
	var distance=goal.length_squared()
	# Greedy best-first search. Coordinate tie breaks keep the result identical
	# on party peers. Only the reachable component can supply a replacement gate.
	while not pending.is_empty():
		var entry: Vector3i=pending.pop_back()
		var cur=Vector2i(entry.y,entry.z)
		var gap=Vector2(cur).distance_squared_to(goal)
		if gap<distance:
			best=cur
			distance=gap
		if cur==target or (not target_clear and gap<=9.): break
		for d in NEIGHBOURS:
			var next: Vector2i=cur+d
			if parent.has(next) or blocked.has(next): continue
			if not clear_ground(w,next):
				blocked[next]=true
				continue
			parent[next]=cur
			var key=Vector3i(-roundi(Vector2(next).distance_squared_to(goal)*100.),next.x,next.y)
			pending.insert(pending.bsearch(key),key)
	var cell=best
	while true:
		var p=Vector2(cell)*STEP
		points.append(Vector3(p.x,w.raw_height_at(p.x,p.y),p.y))
		lane[cell]=true
		if cell==start: break
		cell=parent[cell]
	points.reverse()
	gate=points[-1]+Vector3.UP*.2
	if best==target and absf(preferred.y-gate.y)<1.5:
		gate=preferred
	plan_shrines(w,goal)
	blocked.clear()

# Preserve the first three branches, then search either side of the gate route.
func plan_shrines(w,goal: Vector2):
	var direction=goal.normalized()
	for branch_target in [Vector2(1.65,18),Vector2(-1.65,26),Vector2(PI,33),Vector2(.82,25),Vector2(-.82,21)]:
		var aim=direction.rotated(branch_target.x)*branch_target.y
		var start=Vector2i.ZERO
		var queue=[Vector3i.ZERO]
		var parent={start:start}
		var best=start
		var score=INF
		while not queue.is_empty():
			var key: Vector3i=queue.pop_back()
			var cell=Vector2i(key.y,key.z)
			var pos=Vector2(cell)*STEP
			var at=Vector3(pos.x,w.raw_height_at(pos.x,pos.y),pos.y)
			var gap=Vector2(cell).distance_squared_to(aim)
			if pos.length()>36. and not near(at,12.) and pos.distance_to(Vector2(60,-35))>15. and not shrine_sites.any(func(p):return Vector2(p.x,p.z).distance_to(pos)<40.):
				var grade=0.
				for d in NEIGHBOURS:
					grade=maxf(grade,absf(w.raw_height_at(pos.x+d.x*STEP,pos.y+d.y*STEP)-at.y))
				var value=gap+grade*grade*25.
				if value<score:
					best=cell
					score=value
			if score<4. or (best!=start and parent.size()>160): break
			for d in NEIGHBOURS:
				var next: Vector2i=cell+d
				if parent.has(next) or blocked.has(next): continue
				if not clear_ground(w,next):
					blocked[next]=true
					continue
				parent[next]=cell
				var entry=Vector3i(-roundi(Vector2(next).distance_squared_to(aim)*100.),next.x,next.y)
				queue.insert(queue.bsearch(entry),entry)
		if best==start: continue
		var site=Vector2(best)*STEP
		shrine_sites.append(Vector3(site.x,w.raw_height_at(site.x,site.y),site.y))
		var branch=PackedVector3Array()
		while best!=start:
			branch.append(Vector3(best.x*STEP,0,best.y*STEP))
			lane[best]=true
			best=parent[best]
		branch.append(Vector3.ZERO)
		branch.reverse()
		shrine_paths.append(branch)

# Called only while populating a chunk or placing a barrel group. Test the
# samples with a half-edge allowance so props cannot slip between them.
func near(p: Vector3,margin: float) -> bool:
	var centre=Vector2(p.x,p.z)
	var origin=Vector2i((centre/STEP).round())
	var extent=ceili(margin/STEP)
	for z in range(-extent,extent+1):
		for x in range(-extent,extent+1):
			var cell=origin+Vector2i(x,z)
			if lane.has(cell) and centre.distance_squared_to(Vector2(cell)*STEP)<margin*margin+STEP*STEP*.25: return true
	return false
