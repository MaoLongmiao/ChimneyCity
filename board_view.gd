extends RefCounted
# One world-aligned square per walkable cell. Never projected above scenery.
const surface=preload("res://board.gdshader")
const COLORS=[
 ["17202c","a1bbb9",.15,.36,.014],
 ["135969","69ecde",.51,.90,.023],
 ["a56c1c","ffdd70",.75,1.,.065],
 ["153f8b","79bffd",.68,1.,.044],
 ["532338","e48379",.65,.96,.04],
 ["9c2620","ff6847",.78,1.,.063],
 ["20988a","b1fff1",.8,1.,.04],
 ["d8edce","ffffff",.58,1.,.067]
]
var materials=[]
const SURFACE_Y=.174
var mesh=PlaneMesh.new()
var raised=BoxMesh.new()
var cells={}
var base={}
var previous=[]
var last=Vector2i(-1,-1)

func _init():
	mesh.size=Vector2.ONE
	raised.size=Vector3(.955,.12,.955)
	for config in COLORS:
		var mat=ShaderMaterial.new()
		mat.shader=surface
		mat.set_shader_parameter("fill",Color(config[0],config[2]))
		mat.set_shader_parameter("edge",Color(config[1],config[3]))
		mat.set_shader_parameter("weight",config[4])
		materials.append(mat)

func paint(t,layer):
	var g=t.g
	cells.clear()
	base.clear()
	previous.clear()
	last=Vector2i(-1,-1)
	for i in g.team.size(): base[t.pos(i)]=2 if i==t.idx and not t.phase else 3
	for id in g.enemies:
		var p=g.points[id]
		var ok=t.ready_for_input() and g.ammo_action and t.valid(t.pos(t.idx),p,t.spec()[1])
		if t.slot()==0 and not t.magic() and (t.unit().jam or t.unit().ammo==0): ok=false
		base[p]=5 if ok else 4
	for x in range(1,int(g.data.width)):
		for z in range(1,int(g.data.height)):
			var p=Vector2i(x,z)
			if not base.has(p):
				if g.grid.is_point_solid(p): continue
				base[p]=1 if t.paths.has(p) else 0
			var node=MeshInstance3D.new()
			node.mesh=raised if base[p] else mesh
			node.material_override=materials[base[p]]
			node.cast_shadow=0
			layer.add_child(node)
			node.position=Vector3(x,SURFACE_Y-.06 if base[p] else .102,z)
			cells[p]=node

func trace(t,tile):
	if last==tile: return
	last=tile
	for p in previous:
		if cells.has(p): cells[p].material_override=materials[base[p]]
	previous=t.paths.get(tile,[])
	for p in previous:
		if cells.has(p): cells[p].material_override=materials[7 if p==tile else 6]

func space_units(g,people,px):
	# Keep the skeleton and pixel scale fixed. Only ease the horizontal
	# billboard offset when two units are nearly on top of one another.
	var feet=[]
	for a in people: feet.append(g.camera.unproject_position(a.position)/px)
	for i in people.size():
		var a=people[i]
		if a.dead: continue
		var shift=0.
		for j in people.size():
			if i==j or people[j].dead: continue
			var gap=feet[i]-feet[j]
			if abs(gap.y)>.8 or abs(gap.x)>.62: continue
			var side=sign(gap.x) if abs(gap.x)>.02 else (1 if i>j else -1)
			shift+=side*(.62-abs(gap.x))*.5*smoothstep(.8,.25,abs(gap.y))
		var goal=clamp(shift,-.32,.32)/(a.PIXEL*a.scale.y)
		a.sprite.offset.x=move_toward(a.sprite.offset.x,goal,85.*g.get_process_delta_time())
		a.sprite.render_priority=clampi(roundi(feet[i].y*5.),-120,120)

func target_at(g,mouse,tile):
	var id_at_feet=""
	for id in g.enemies:
		if g.points[id]==tile: id_at_feet=id
	if id_at_feet!="": return id_at_feet
	if tile==g.points.get("steam",Vector2i(-1,-1)): return "steam"
	var best=""
	var closest=INF
	for id in g.enemies:
		var a=g.actors[id]
		var px=g.get_viewport().get_visible_rect().size.y/g.camera.size
		var feet=a.screen_foot(g.camera,px)
		var h=px*a.screen_height()
		var rel=(mouse-feet)/h
		if abs(rel.x)<.285 and rel.y<0 and rel.y> -1.:
			var cost=rel.distance_to(Vector2(0,-.5))
			if cost<closest:
				best=id
				closest=cost
	return best

func place_labels(g,people,px):
	var used=[]
	for bar in [g.ui.ribbon,g.ui.minimap,g.ui.roster,g.ui.book,g.ui.dock.get_parent()]:
		used.append(bar.get_parent().get_global_rect().grow(4.))
	for a in people:
		if a.dead: continue
		var f=a.screen_foot(g.camera,px)
		var h=px*a.screen_height()
		used.append(Rect2(f-Vector2(.32*h,h),Vector2(.64*h,h)))
	var labels=g.tags.duplicate()
	if g.highlight:
		for i in g.party_labels.size(): labels[i]=g.party_labels[i]
	for id in labels:
		var b=labels[id]
		if not b.visible: continue
		var origin=b.position
		if g.battle and id in g.enemies:
			var a=g.actors[id]
			origin.y=g.camera.unproject_position(a.position).y-px*a.screen_height()-b.size.y-2.
		var best=origin
		var score=INF
		for offset in [Vector2.ZERO,Vector2(-.52,0),Vector2(.52,0),Vector2(0,-1.1),Vector2(.7,-1.),Vector2(-.7,-1.),Vector2(0,-2.2),Vector2(0,1.2),Vector2(-.4,1.65),Vector2(.4,1.65)]:
			var pos=origin+offset*b.size
			var rect=Rect2(pos,b.size).grow(2)
			var cost=offset.length()*70
			for other in used: cost+=rect.intersection(other).get_area()
			if cost<score:
				best=pos
				score=cost
			if cost==0: break
		b.position=best.round()
		used.append(Rect2(b.position,b.size))
