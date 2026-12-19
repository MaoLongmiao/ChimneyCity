extends Node3D
# Rigid costume pieces are attached to a shared articulated skeleton.
const COATS={"主角":"146975","otto":"be7835","greg":"673934","finn":"507a42","nurse":"e7dcc6","veteran":"6a6453","thug":"942f23","rifle":"6e2630"}
const GOLD="da9b44"
const DARK="1c242c"
const Pixel=preload("res://sprites.gd")
var sprite=Sprite3D.new()
var rig=Skeleton3D.new()
var art
var role
var joints={}
var weapon
var muzzle
var gun=""
var phase=0.
var clock=0.
var last
var crouch=false
var crouched=0.
var moving=0.
var aim=0.
var kick=0.
var hit=0.
var dog=false
const PIXEL=.022
const HEIGHT=1.46
var base_ring
var dead=false
var resting=false
var heading=.45

func bone(key,parent,pos):
	var i=rig.add_bone(key)
	if parent!="": rig.set_bone_parent(i,joints[parent])
	rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,pos))
	rig.set_bone_pose_position(i,pos)
	joints[key]=i
	var socket=BoneAttachment3D.new()
	rig.add_child(socket)
	socket.bone_idx=i
	return socket

func pose(key,x,y=0.,z=0.):
	rig.set_bone_pose_rotation(joints[key],Quaternion.from_euler(Vector3(x,y,z)))

func ball(a,x,y,z,w,h,d,col,lit=false):
	return art.part(a,Vector3(x,y,z),Vector3(w,h,d),col,"ball",lit)

func box(a,x,y,z,w,h,d,col):
	return art.part(a,Vector3(x,y,z),Vector3(w,h,d),col)

func tube(a,y,w,h,col):
	return art.cyl(a,0,y,0,w,h,col)

func construct(factory,id):
	art=factory
	role=id
	add_child(rig)
	last=position
	clock=position.x*1.7
	heading=-1.14 if id in ["thug","rifle"] else .45
	rotation.y=heading
	var c=COATS[id]
	var brass_arm=id in ["greg","veteran","thug"]
	var skin="b56f48" if brass_arm else "d99668"
	scale=Vector3.ONE*{"greg":1.06,"thug":1.045,"finn":.92,"otto":.98}.get(id,1.)
	var hip=bone("Pelvis","",Vector3(0,.84,0))
	ball(hip,0,-.015,0,.48,.32,.35,DARK)
	var body=bone("Spine","Pelvis",Vector3.ZERO)
	ball(body,0,.27,0,.61,.73,.43,c)
	tube(body,.09,.51,.12,"512e22")
	box(body,0,.09,.255,.14,.09,.035,GOLD)
	for j in [-1,1]:
		box(body,.175*j,.32,.17,.075,.47,.06,"583425").rotation.z=-j*.32
		box(body,.185*j,.07,.17,.13,.16,.12,"75442c")
		box(body,.185*j,.09,.235,.13,.025,.025,GOLD)
		if id in ["主角","rifle","nurse"]:
			box(hip,.19*j,-.13,-.13,.235,.52,.19,c).rotation.z=j*.18
	tube(body,.54,.48,.12,"ae3424" if id in ["主角","finn"] else DARK)
	var head=bone("Head","Spine",Vector3(0,.742,0))
	ball(head,0,0,.02,.426,.46,.392,skin)
	ball(head,0,.075,-.05,.45,.416,.37,"3f2821")
	ball(head,0,-.04,.205,.07,.103,.085,skin)
	for j in [-1,1]:
		ball(head,j*.092,.018,.203,.119,.116,.05,DARK)
		ball(head,j*.092,.02,.226,.077,.073,.03,"62f4e7" if id=="主角" else "ffc563",true)
	match id:
		"主角","rifle":
			tube(head,.138,.635,.05,DARK)
			tube(head,.265,.43,.24,c)
			tube(head,.196,.446,.067,GOLD)
			tube(head,.393,.461,.03,DARK)
			box(head,-.23,.35,0,.065,.32,.056,"ec8543").rotation.z=.46
		"otto":
			ball(head,0,-.143,.139,.38,.32,.245,"e6d2a2")
			ball(head,0,.15,0,.51,.32,.5,GOLD)
			tube(head,.13,.581,.047,"8d4b24")
			ball(head,0,.21,.247,.17,.17,.095,"ffe58a",true)
			for j in [-1,1]:
				art.cyl(body,.139*j,.33,-.261,.202,.62,"94542b")
				art.cyl(body,.139*j,.682,-.261,.1,.1,GOLD)
		"finn","nurse":
			ball(head,0,.065,-.052,.562,.551,.526,c)
			ball(head,0,.161,.072,.529,.25,.37,c)
			box(body,0,.27,-.23,.43,.41,.18,"81452c")
			box(body,0,.34,-.33,.46,.135,.05,GOLD)
			if id=="nurse":
				for j in [0,1]: box(head,0,.18,.26,.046,.158,.04,"a7392c").rotation.z=j*PI/2
		_:
			ball(head,0,.159,-.03,.46,.253,.44,"544538" if id=="greg" else DARK)
			box(head,0,-.128,.149,.365,.15,.15,GOLD if brass_arm else DARK)
			for j in [-1,1]: ball(head,j*.216,-.01,0,.096,.211,.17,GOLD)
	for j in [-1,1]:
		var k=str(j)
		var leg=bone("Hip"+k,"Pelvis",Vector3(.137*j,0,0))
		ball(leg,0,-.18,0,.23,.452,.249,"33303a")
		var shin=bone("Knee"+k,"Hip"+k,Vector3(0,-.373,0))
		tube(shin,-.162,.188,.351,"442e27")
		tube(shin,-.088,.215,.055,GOLD)
		var boot=bone("Foot"+k,"Knee"+k,Vector3(0,-.357,0))
		ball(boot,0,-.02,.053,.228,.184,.365,DARK)
		var arm=bone("Shoulder"+k,"Spine",Vector3(.315*j,.452,0))
		var metal=brass_arm and j==1
		ball(arm,0,-.012,0,.38 if metal else .253,.25,.308,GOLD if metal else c)
		tube(arm,-.17,.19,.254,DARK if metal else c)
		var fore=bone("Elbow"+k,"Shoulder"+k,Vector3(0,-.302,0))
		tube(fore,-.125,.24 if metal else .163,.26,"b0592c" if metal else "492e23")
		for y in [-.024,-.225]: tube(fore,y,.264 if metal else .18,.048,GOLD)
		ball(fore,0,-.305,0,.16,.18,.17,DARK)
		if j==1: weapon=art.group(Vector3(0,-.31,0),fore)
	equip("长管步枪" if id in ["rifle","greg"] else "铆钉手枪")
	weapon.visible=id not in ["nurse","veteran","thug"]
	animate(0.)
	rig.hide()
	add_child(sprite)
	sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size=PIXEL
	sprite.offset.y=31
	sprite.position.y=.054
	sprite.cast_shadow=0
	sprite.shaded=false
	sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
	art.cyl(self,0,.018,0,.81,.016,"19202d")
	draw_frame()

func equip(item):
	if gun==item: return
	gun=item
	for old in weapon.get_children(): old.queue_free()
	var long_gun=item=="长管步枪"
	var double=item=="双管霰弹枪"
	var length=.81 if long_gun else .51 if double else .31
	box(weapon,0,-.058,.046,.138,.297,.134,"854326")
	for j in ([-1,1] if double else [0]):
		art.cyl(weapon,.052*j,-.145-length*.5,.096,.095,length,DARK)
		art.cyl(weapon,.052*j,-.13-length,.096,.108,.052,GOLD)
	if long_gun: art.cyl(weapon,0,-.32,.192,.079,.28,GOLD)
	muzzle=art.group(Vector3(0,-.16-length,.096),weapon)

func _process(dt):
	var delta=position-last
	last=position
	if dead:
		sprite.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		sprite.rotation=Vector3.ZERO
		return
	if delta.length_squared()>.000001:
		heading=atan2(delta.x,delta.z)
		phase+=min(delta.length(),.24)*4.3
	rotation.y=lerp_angle(rotation.y,heading,min(1.,dt*17.))
	moving=move_toward(moving,1. if delta.length_squared()>.000001 else 0.,dt*8)
	crouched=move_toward(crouched,1. if crouch or resting else 0.,dt*5)
	clock+=dt
	animate(dt)
	draw_frame()

func animate(dt):
	var low=crouched
	var sway=sin(phase)*moving
	var dip=.277*low+.038*abs(sway)
	rig.set_bone_pose_position(0,Vector3(0,.84-dip,-.13*low))
	pose("Spine",.5*low+.105*moving+.024*sin(clock*2)-kick*.23-hit*.42,.09*sway,-hit*.31)
	pose("Head",-.32*low+.05*sin(clock*2.4),.11*sin(clock*1.5)*(1.-moving))
	for j in [-1,1]:
		var k=str(j)
		var swing=sway*j
		var bend=.082+.83*low+.46*max(0.,-cos(phase)*moving*j)
		var step_angle=.53*swing*(1.-low*.4)
		pose("Hip"+k,-bend-step_angle)
		pose("Knee"+k,2*bend)
		pose("Foot"+k,step_angle-bend)
		var lift=aim if j==1 else aim*.76
		pose("Shoulder"+k,lerp(.36*swing-.23*low,-1.12-.15*kick,lift),-j*.36*lift,j*.09)
		var hold=1.17 if j==1 and weapon.visible and gun!="铆钉手枪" else .34
		pose("Elbow"+k,lerp(-hold-.36*low,-.45,lift))
	kick=max(0.,kick-dt*4.)
	hit=max(0.,hit-dt*4.)
func draw_frame():
	var cam=get_viewport().get_camera_3d()
	var angle=rotation.y-(cam.rotation.y if cam else 0.)
	var step=roundi(sin(phase)*moving)
	sprite.flip_h=sin(angle)<-.08
	sprite.texture=Pixel.frame("dog" if dog else role,step,crouched>.48,aim>.52,cos(angle)<-.42,gun,hit>.56)
	sprite.position.y=.054+.06*kick
	if resting and not crouch: sprite.modulate=Color("a3968c")
	else: sprite.modulate=Color.WHITE
func set_board(active):
	if dead: return
	if base_ring: base_ring.visible=not active
	sprite.no_depth_test=active

func screen_height():
	return HEIGHT*scale.y

func screen_foot(cam,px):
	return cam.unproject_position(position)+Vector2(sprite.offset.x*PIXEL*scale.y*px,0)
