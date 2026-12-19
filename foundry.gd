extends Node3D
# Geometry is generated per district. Reuse primitives across all buildings.
const IRON="273a43"
const BRASS="d7984e"
const COPPER="a55232"
const GOLD="ffba57"
const MINT="64fbe3"
var mats={}
var shapes={}
var rng=RandomNumberGenerator.new()
var vents=[]
var walls=[]
var boilers=[]
var drawbridge
var gate
const Surface=preload("res://district.gdshader")
func finish(node,col,pattern):
	var key=col+str(pattern)
	if not mats.has(key):
		var mat=ShaderMaterial.new()
		mat.shader=Surface
		mat.set_shader_parameter("tint",Color(col))
		mat.set_shader_parameter("pattern",pattern)
		mats[key]=mat
	node.material_override=mats[key]

func signboard(a,at,msg,width,col):
	var sign=group(at,a)
	part(sign,Vector3.ZERO,Vector3(width,.76,.16),BRASS)
	part(sign,Vector3(0,0,.07),Vector3(width-.1,.66,.09),col)
	var l=Label3D.new()
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	l.font=font
	l.font_size=58
	l.outline_size=3
	l.pixel_size=.0066
	l.text=msg
	l.modulate=Color("ffdb91")
	sign.add_child(l)
	l.position.z=.13
	for j in [-1,1]:
		for k in [-1,1]:
			part(sign,Vector3((width*.5-.13)*j,k*.24,.127),Vector3.ONE*.064,BRASS,"ball")
	return sign

func drain(p):
	var a=group(p)
	cyl(a,0,.01,0,1.33,.03,BRASS)
	cyl(a,0,.03,0,1.24,.03,IRON)
	for i in range(12):
		var spoke=group(Vector3.ZERO,a)
		spoke.rotation.y=TAU*i/12
		part(spoke,Vector3(.39,.049,0),Vector3(.39,.021,.037),"766853")
	cyl(a,0,.056,0,.44,.057,"937251")

func pennant(x,z):
	var a=group(Vector3(x,0,z))
	cyl(a,0,1.57,0,.079,3.14,BRASS)
	cyl(a,0,3.14,0,.182,.15,GOLD)
	part(a,Vector3(.52,3,0),Vector3(1.32,.074,.08),BRASS)
	part(a,Vector3(.61,2.19,0),Vector3(.89,1.59,.046),"833828")
	for j in [-1,1]:
		part(a,Vector3(.61+j*.381,2.19,.026),Vector3(.034,1.59,.012),BRASS)
	var seal=group(Vector3(.61,2.28,.047),a)
	seal.rotation.x=PI/2
	ring(seal,.57,GOLD)
	for i in range(3): part(seal,Vector3((i-1)*.135,0,0),Vector3(.066,.04,.66 if i==1 else .43),GOLD)


func group(p,parent=self):
	var a=Node3D.new()
	parent.add_child(a)
	a.position=p
	return a

func part(parent,p,size,col,kind="box",lit=false):
	if not shapes.has(kind):
		var m
		if kind=="box": m=BoxMesh.new()
		elif kind=="ball":
			m=SphereMesh.new()
			m.radial_segments=12
			m.rings=6
		elif kind=="ring":
			m=TorusMesh.new()
			m.outer_radius=.5
			m.inner_radius=.437
			m.rings=24
			m.ring_segments=6
		else:
			m=CylinderMesh.new()
			m.height=1
			m.radial_segments=16
		shapes[kind]=m
	var key=col+str(lit)
	if not mats.has(key):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(col)
		if lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if col in [BRASS,IRON,COPPER]: mat.metallic=.32; mat.roughness=.36
		mats[key]=mat
	var mesh=MeshInstance3D.new()
	mesh.mesh=shapes[kind]
	mesh.material_override=mats[key]
	mesh.cast_shadow=0 if lit else 1
	parent.add_child(mesh)
	mesh.position=p
	mesh.scale=size
	return mesh

func cyl(a,x,y,z,d,h,c,lit=false):
	return part(a,Vector3(x,y,z),Vector3(d,h,d),c,"tube",lit)

func ring(a,d,col):
	return part(a,Vector3(0,.043,0),Vector3.ONE*d,col,"ring",true)

func pipe(a,p,length,d,axis=0):
	var root=group(p,a)
	if axis==0: root.rotation.z=PI/2
	if axis==2: root.rotation.x=PI/2
	finish(cyl(root,0,0,0,d,length,COPPER),"b6633b",3)
	for i in range(ceil(length/1.6)):
		cyl(root,0,-length/2+.2+i*1.6,0,d*1.25,.12,BRASS)
	return root

func lamp(p):
	var a=group(p)
	cyl(a,0,1,0,.1,2,IRON)
	cyl(a,0,.25,0,.24,.5,BRASS)
	for i in range(4):
		var angle=PI*i/2
		cyl(a,cos(angle)*.16,2.06,sin(angle)*.16,.032,.44,IRON)
	cyl(a,0,2.45,0,.23,.21,BRASS)
	for y in [1.8,2.32]: cyl(a,0,y,0,.46,.12,IRON)
	cyl(a,0,2.06,0,.31,.43,GOLD,true)
	var light=OmniLight3D.new()
	a.add_child(light)
	light.position.y=1.82
	light.light_color=Color("ff993c")
	light.light_energy=6.6
	light.omni_range=5.2

func tank(a,h=2.6):
	finish(cyl(a,0,h/2,0,1.6,h,"375159"),"43636b",3)
	for y in [.12,h*.63,h]: cyl(a,0,y,0,1.71,.13,BRASS)
	part(a,Vector3(0,h,0),Vector3(1.56,.65,1.56),COPPER,"ball")
	pipe(a,Vector3(0,h+.5,0),.7,.4,1)
	vents.append(a.position+Vector3.UP*(h+.94))
	pipe(a,Vector3(.66,h*.42,.62),h*.82,.16,1)
	for n in range(10):
		var angle=n*TAU/10
		part(a,Vector3(sin(angle)*.85,h*.63,cos(angle)*.85),Vector3.ONE*.105,IRON,"ball")
	var dial=group(Vector3(.35,h*.78,.76),a)
	dial.rotation_degrees=Vector3(68,26,0)
	cyl(dial,0,0,0,.52,.12,BRASS)
	cyl(dial,0,.07,0,.42,.015,"fff0bd",true)
	part(dial,Vector3(.06,.1,0),Vector3(.23,.02,.045),"932522").rotation.y=.55

func crate(a):
	part(a,Vector3(0,.4,0),Vector3(1.05,.8,.82),"764831")
	for x in [-.4,.4]: part(a,Vector3(x,.4,0),Vector3(.09,.85,.87),BRASS)
	part(a,Vector3(0,.67,0),Vector3(1.12,.07,.9),IRON)
	part(a,Vector3(0,.57,.46),Vector3(.2,.24,.07),GOLD)

func facade(x,h):
	var a=group(Vector3(x,0,-1.65))
	walls.append(a)
	finish(part(a,Vector3(0,h/2,0),Vector3(4.93,h,4),IRON),["834734","633b34","75463a"][rng.randi_range(0,2)],1)
	for i in [-2.3,2.3]: part(a,Vector3(i,h/2,2),Vector3(.28,h,.23),IRON)
	for j in range(int(h/2)):
		var y=1.08+j*2
		part(a,Vector3(0,y+.87,2),Vector3(5,.18,.47),"77716a")
		for i in [-1.46,0,1.46]:
			part(a,Vector3(i,y,2),Vector3(1.16,1.42,.27),IRON)
			var glow=rng.randf()>.38
			for k in [-.21,.21]:
				part(a,Vector3(i+k,y,2.15),Vector3(.32,1,.05),"efab58" if glow else "172834","box",glow)
			part(a,Vector3(i,y+.1,2.18),Vector3(1,.09,.07),IRON)
	part(a,Vector3(0,h,0),Vector3(5.14,.35,4.4),IRON)
	for i in [-1.5,1.4]:
		var n=rng.randf_range(1,4)
		cyl(a,i,h+n/2,-.6,.74,n,"482f2c")
		for y in [h+n,h+n-.35]: cyl(a,i,y,-.6,.88,.18,IRON)
	pipe(a,Vector3(2,h/2,2.3),h,.24,1)

func build(data,area):
	rng.seed=421
	var w=int(data.width)
	var h=int(data.height)
	var street=area in ["street","dock"]
	# Lower service level beneath the raised walkway.
	part(self,Vector3(w*.5,-3.6,h*.5),Vector3(96,.6,90),"172831")
	part(self,Vector3(w*.5,-1.74,h*.5),Vector3(w+.74,3.15,h+.78),"233039")
	for x in range(-7,w+14,3):
		for z in [-5,h+4,h+9]:
			var a=group(Vector3(x,-3.6,z))
			cyl(a,0,1,0,2.62,2,"233a41")
			cyl(a,0,2,0,2.8,.14,"665341")
			cyl(a,0,2.14,0,2.48,.15,"314550")
	for x in [-6,-4,-2,w+2,w+4]:
		pipe(self,Vector3(x,-2.3,h*.5),46,1.25,2)
	for x in range(0,w,3):
		part(self,Vector3(x,-1.5,h+.56),Vector3(.29,3.1,.32),IRON)
		part(self,Vector3(x+1.5,-.69,h+.43),Vector3(1.7,.15,.12),"bf783d","box",true)
	part(self,Vector3(w*.5,-.21,h*.5),Vector3(w+1,.32,h+1),IRON)
	var ground=part(self,Vector3(w*.5,-.06,h*.5),Vector3(w+1,.12,h+.5),IRON)
	finish(ground,"53616a" if street else "86553a" if area=="tent" else "849790",0 if street else 2 if area=="tent" else 4)
	if area=="dock": harbor(w,h)
	else:
		for x in range(2,w+3,5): facade(x,rng.randi_range(2,4)*2 if street else 4)
	pipe(self,Vector3(w*.5,.55,.72),w,.35)
	pipe(self,Vector3(w*.5,.24,h),w,.36)
	for x in range(1,w,6):
		lamp(Vector3(x,0,1.4))
		lamp(Vector3(x,0,h-.55))
	for x in [0,w]:
		pipe(self,Vector3(x,.4,h*.5),h,.44,2)
	if area=="street":
		signboard(self,Vector3(5,2.04,1.01),"第 七 充 气 站",3.67,"153f48").rotation.x=-.21
		signboard(self,Vector3(18,2.45,1.01),"铆 钉 街",2.92,"673524").rotation.x=-.21
		for x in [1,9,15,22,29]: pennant(x,1.9)
		for pos in [Vector3(5,0,10),Vector3(13,0,4),Vector3(19,0,9),Vector3(29,0,8)]: drain(pos)
		for x in [1.8,7.7,12.2,18.2,26.7,30.]:
			for i in range(3):
				var b=group(Vector3(x+i*.48,0,12.9-i%2*.5))
				cyl(b,0,.34,0,.46,.68,"783f29")
				for y in [.07,.55,.68]: cyl(b,0,y,0,.486,.052,IRON)
		gate=group(Vector3(10,0,7))
		if area=="dock": gate.hide()
		for y in [.42,1.16]:
			part(gate,Vector3(0,y,0),Vector3(.16,.16,1.52),IRON)
		for z in [-.5,-.25,0,.25,.5]:
			cyl(gate,0,.8,z,.082,1.6,BRASS)
		for x in [4,9,15,22,28]:
			for z in [5.4,8.6]:
				part(self,Vector3(x,.016,z),Vector3(1,.022,.49),IRON)
				for j in range(6):
					part(self,Vector3(x-.4+j*.16,.033,z),Vector3(.065,.025,.39),"596568")
		for z in [6.35,7.65]:
			part(self,Vector3(16,.017,z),Vector3(32,.035,.09),BRASS)
		for x in range(32):
			part(self,Vector3(x,.012,7),Vector3(.2,.021,1.9),"352f2a")
	for r in data.blocks:
		if area=="clinic" and r[0]==8 and r[1]==2: continue
		var a=group(Vector3(r[0]+(r[2]-1)*.5,0,r[1]+(r[3]-1)*.5))
		if r[2]==1:
			for y in [.28,.8,1.32]: pipe(a,Vector3(0,y,0),r[3],.46,2)
		elif area=="clinic":
			part(a,Vector3(0,.35,0),Vector3(1.5,.7,r[3]-.2),IRON)
			part(a,Vector3(0,.78,0),Vector3(1.48,.2,r[3]-.25),"c1ba98")
			part(a,Vector3(0,.96,-.55),Vector3(1,.22,.53),"ebe4c4")
		elif area=="dock":
			for j in [-1,1]:
				var bin=group(Vector3(j*.49,0,0),a)
				crate(bin)
				for n in 7: part(bin,Vector3(rng.randf_range(-.33,.33),.82,rng.randf_range(-.3,.3)),Vector3(.37,.31,.41),"232836","ball")
		elif street or r[0]==10:
			boilers.append(a)
			tank(a)
		else: crate(a)
	for origin in vents:
		for j in range(5):
			var puff=part(self,origin,Vector3.ONE*.2,"9aafb1","ball")
			var fog=StandardMaterial3D.new()
			fog.transparency=1
			puff.material_override=fog
			var tw=create_tween().set_loops()
			tw.tween_method(smoke.bind(puff,origin,fog),0.,1.,2.6).set_delay(.06)
			tw.custom_step(j*.5)

func smoke(t,puff,origin,fog):
	puff.position=origin+Vector3(t*t*1.3,t*2,.12*sin(t*6))
	puff.scale=Vector3.ONE*(.28+t)
	fog.albedo_color=Color(.77,.91,.94,.38*(1-t))

func hinged_case(a,id):
	var paint="416059" if id=="medicine" else "5c5140" if id=="locker" else "764831"
	part(a,Vector3(0,.31,0),Vector3(1.05,.62,.82),paint)
	part(a,Vector3(0,.63,0),Vector3(1.12,.07,.9),IRON)
	part(a,Vector3(0,.67,0),Vector3(.96,.018,.76),"191b22")
	for x in [-.4,.4]: part(a,Vector3(x,.34,0),Vector3(.09,.66,.87),BRASS)
	var lid=group(Vector3(0,.68,-.42),a)
	lid.name="Lid"
	part(lid,Vector3(0,.07,.42),Vector3(1.07,.14,.85),paint)
	for x in [-.4,.4]: part(lid,Vector3(x,.07,.42),Vector3(.09,.19,.88),BRASS)
	part(lid,Vector3(0,-.045,.89),Vector3(.2,.24,.07),GOLD)
	var goods=group(Vector3(0,.68,0),a)
	goods.name="Contents"
	for x in [-.3,-.1,.1,.3]:
		cyl(goods,x,.025,0,.15,.13,"57c3b8" if id=="medicine" else GOLD,true)
		cyl(goods,x,.1,0,.09,.036,COPPER)
	if id=="medicine":
		for i in 2: part(a,Vector3(0,.32,.42),Vector3(.31,.082,.035),"ffebda").rotation.z=i*PI/2

func prop(id,p):
	var a=group(p)
	if id in ["valve","pipe","steam","bypass","winch"]:
		cyl(a,0,.55,0,.54,1.1,IRON)
		var wheel=group(Vector3(0,1.2,0),a)
		wheel.name="Wheel"
		wheel.rotation.x=1.03
		ring(wheel,1.27,"ff632c")
		for i in range(3): part(wheel,Vector3.ZERO,Vector3(1.25,.09,.09),COPPER).rotation.y=i*PI/3
		cyl(wheel,0,0,0,.32,.3,BRASS)
	elif id in ["bridge","dock","exit"]:
		for side in [-1,1]:
			cyl(a,0,.62,side*.77,.23,1.24,IRON)
			cyl(a,0,1.33,side*.77,.21,.22,MINT,true)
		for k in range(3):
			part(a,Vector3((k-1)*.29,.039,0),Vector3(.11,.046,.57),GOLD).rotation.y=-.4
	elif id in ["clinic","tent"]:
		var col="266961" if id=="clinic" else "87452b"
		for x in [-1,1]: part(a,Vector3(x,1,-.3),Vector3(.18,2,.18),BRASS)
		part(a,Vector3(0,1,-.44),Vector3(2,2,.16),"14232a")
		part(a,Vector3(0,2.2,0),Vector3(2.7,.3,1.9),col).rotation.x=.21
		for x in range(-3,4): part(a,Vector3(.37*x,1.89,.9),Vector3(.36,.3,.1),col if x%2 else "dfb978")
		if id=="clinic":
			for i in range(2): part(a,Vector3(0,1.32,.1),Vector3(.2,.88,.1),MINT,"box",true).rotation.z=i*PI/2
	elif id in ["box","locker","medicine"]:
		hinged_case(a,id)
	elif id in ["notes","donations"]:
		part(a,Vector3(0,.35,0),Vector3(.97,.7,.74),"674832")
		part(a,Vector3(0,.71,0),Vector3(1.06,.06,.78),BRASS)
		part(a,Vector3(0,.765,0),Vector3(.77,.06,.53),"5b2621")
		var page=group(Vector3(0,.81,0),a)
		page.name="Page"
		for side in [-1,1]:
			part(page,Vector3(.18*side,0,0),Vector3(.34,.026,.49),"f1d99b")
			for row in 4: part(page,Vector3(.18*side,.015,.07*row-.14),Vector3(.23,.005,.016),"5c4034")
	elif id=="vent":
		part(a,Vector3(0,.055,0),Vector3(1.22,.11,1.22),IRON)
		var hatch=group(Vector3(0,.12,-.55),a)
		hatch.name="Lid"
		for i in 7: part(hatch,Vector3((i-3)*.16,.02,.55),Vector3(.084,.07,1.1),COPPER)
		for z in [.02,1.08]: part(hatch,Vector3(0,.035,z),Vector3(1.12,.06,.07),BRASS)
	elif id=="post":
		tank(a,1.65)
		var slip=group(Vector3(0,1.,.56),a)
		slip.name="Page"
		part(slip,Vector3(0,0,.16),Vector3(.3,.035,.39),"ffe5ae")
		for i in 3: part(slip,Vector3(0,.021,i*.06+.08),Vector3(.18,.01,.02),"3c2622")
	elif id.begins_with("dead"):
		var fallen=person(p,id.trim_prefix("dead_"))
		fallen.dead=true
		fallen.rotation=Vector3(0,0,PI/2)
		fallen.sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		fallen.sprite.rotation=Vector3.ZERO
		fallen.position+=Vector3(.72,.12,0)
	else: crate(a)
	return a

const Crew=preload("res://Runtime/CrewActor.cs")
func pixel_frame(role,step,low,aim,back,gun,hurt):
	return preload("res://sprites.gd").frame(role,step,low,aim,back,gun,hurt)

func person(p,id):
	var actor=Crew.new()
	add_child(actor)
	actor.position=p
	actor.dog=id.begins_with("dog")
	var role={"iron":"thug","hound":"thug","sniper":"rifle","arthur":"veteran","rub":"veteran","eth":"veteran","w1":"thug","c1":"thug"}.get(id,id)
	if role not in ["主角","greg","otto","finn","nurse","veteran","rifle","thug"]:
		role="thug" if id.begins_with("dog") or id.begins_with("rust") else "rifle"
	actor.construct(self,role)
	return actor
func harbor(w,h):
	part(self,Vector3(15,-.92,-6),Vector3(62,.16,16),"204458")
	part(self,Vector3(29,-.92,6),Vector3(18,.16,33),"204458")
	for i in 90:
		part(self,Vector3(rng.randf_range(-7.,32.),-.83,rng.randf_range(-12.,-.9)),Vector3(rng.randf_range(.25,1.64),.02,.052),"48758a")
	for x in [2,7,13,18]:
		cyl(self,x,.54,.4,.56,1.2,"433330")
		cyl(self,x,1.1,.4,.59,.13,BRASS)
	for x in [3,14]:
		var a=group(Vector3(x,0,-1))
		walls.append(a)
		for j in [-1,1]:
			part(a,Vector3(.54*j,2.6,0),Vector3(.23,6,.32),IRON)
			for n in 4: part(a,Vector3(0,n+1.,0),Vector3(1.47,.106,.14),COPPER).rotation.z=j*.72
		part(a,Vector3(1.5,5.4,0),Vector3(6,.44,.5),IRON)
		part(a,Vector3(3.9,3.84,0),Vector3(.055,3,.05),BRASS)
		part(a,Vector3(3.9,1.85,0),Vector3(1.36,1,1.22),"854c30")
	signboard(self,Vector3(8.2,1.8,.74),"煤 码 头   ·   04",4.28,"563430")
	for z in [5.6,8.4]:
		part(self,Vector3(w*.5,.024,z),Vector3(w,.04,.12),BRASS)
		for x in range(1,w,2):
			part(self,Vector3(x,.041,z),Vector3(.43,.05,.21),IRON)
	drawbridge=group(Vector3(w,.085,7))
	drawbridge.rotation.z=1.12
	for i in 14:
		part(drawbridge,Vector3(i*.46,0,0),Vector3(.425,.18,3.6),"81563e")
	for j in [-1,1]:
		part(drawbridge,Vector3(3,0,1.7*j),Vector3(6.5,.38,.17),IRON)
		cyl(self,w,1.55,7+j*2,.37,3.1,IRON)
		cyl(self,w,3.15,7+j*2,.32,.41,GOLD,true)
