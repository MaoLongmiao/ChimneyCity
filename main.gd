extends Node3D
const Art=preload("res://foundry.gd")
const Hud=preload("res://hud.gd")
const RECRUITS={"otto":"奥托","greg":"格雷戈","finn":"小芬恩"}
const GUNS={"铆钉手枪":[7,9],"双管霰弹枪":[4,16],"长管步枪":[10,12]}
var s
var art
var ui=Hud.new()
var profiles
var saves
var scenes
var scene_id=""
var highlight=false
var party_labels=[]
var markers={}
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var grid=AStarGrid2D.new()
var data
var actors={}
var points={}
var tags={}
var team=[]
var route=[]
var goal=""
var enemies={}
var story=preload("res://story.gd").new()
var menu=preload("res://menus.gd").new()
var creating=false
var lead=0
var solo=false
var fixed_camera=false
var column=false
var paused=false
var treat=false
var zones={}
var eyes
var practice=false
var battle=false
var tactics=preload("res://tactics.gd").new()
var busy=false
var stealth=false
var focus=Vector3.ZERO
var yaw=.56
const BATTLE_PITCH=1.12
const OVERHEAD_PITCH=1.39
var pitch=.862
var follow=true
var marker
var footsteps=0.
var audio=preload("res://sounds.gd").new()
var ammo_action=true
var steps=5
var healing=true
var turn=1
var test_mode=false

var stage
var rules=preload("res://logic.gd").new()

func _exit_tree():
	rules.stop()

func _ready():
	if not rules.launch():
		if DisplayServer.get_name()!="headless": OS.alert("请使用 Godot .NET 版，并运行 build.bat 查看编译信息。","C# 逻辑模块启动失败")
		get_tree().quit(1)
		return
	s=rules.runtime.NewState()
	print("Native C# runtime ready")
	test_mode="--smoke" in OS.get_cmdline_user_args()
	var world=WorldEnvironment.new()
	world.environment=Environment.new()
	var env=world.environment
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("172935")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b6d3eb")
	env.ambient_light_energy=.45
	env.fog_enabled=true
	env.fog_light_color=Color("28404e")
	env.fog_density=.006
	add_child(world)
	add_child(sun)
	sun.rotation_degrees=Vector3(-53,-36,0)
	sun.light_color=Color("c0d6ed")
	sun.light_energy=1.25
	sun.shadow_enabled=true
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=12.8
	camera.current=true
	ui.g=self
	menu.g=self
	story.g=self
	add_child(menu)
	add_child(story)
	practice="--layout" in OS.get_cmdline_user_args() or "--arena" in OS.get_cmdline_user_args() or "--battle" in OS.get_cmdline_user_args() or "--squad" in OS.get_cmdline_user_args()
	add_child(tactics)
	tactics.g=self
	add_child(audio)
	add_child(ui)
	profiles=load("res://Runtime/CharacterBook.cs").new()
	ui.modal.add_child(profiles)
	profiles.Attach(self,ui.modal.get_child(0))
	scenes=load("res://Runtime/WorldScene.cs").new()
	ui.modal.add_child(scenes)
	scenes.Attach(self)
	saves=load("res://Runtime/SaveBrowser.cs").new()
	ui.modal.add_child(saves)
	saves.Attach(self)
	build()
	if "--large" in OS.get_cmdline_user_args(): ui.toggle_scale()
	if "--barracks" in OS.get_cmdline_user_args():
		s.save_path="res://barracks.save"
		s.flags.gate="vent"
		for id in RECRUITS: recruit(id)
		change_area("tent")
		record("支线试玩。与任意一位老兵交谈，选择联手反击。此处独立存档。","剧情")
		if "--capture" in OS.get_cmdline_user_args():
			await shot("camp")
			get_tree().quit()
		return
	if OS.get_cmdline_user_args().is_empty() or "--title" in OS.get_cmdline_user_args(): story.title()
	for k in ["title","bag","dock","loot"]:
		if "--"+k in OS.get_cmdline_user_args():
			if k=="bag": menu.bag(0,0,"短管气步枪")
			if k=="loot": menu.loot("box")
			if k=="dock": change_area("dock")
			await get_tree().create_timer(.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://"+k+".png")
			get_tree().quit()
	if "--slots" in OS.get_cmdline_user_args(): slots_test.call_deferred()
	if "--guides" in OS.get_cmdline_user_args(): guide_test.call_deferred()
	if "--interactions" in OS.get_cmdline_user_args(): interaction_test.call_deferred()
	if "--profiles" in OS.get_cmdline_user_args(): profile_test.call_deferred()
	if "--longsave" in OS.get_cmdline_user_args(): longsave_test.call_deferred()
	if "--night" in OS.get_cmdline_user_args(): night_test.call_deferred()
	if "--controls" in OS.get_cmdline_user_args(): controls_test.call_deferred()
	if "--checks" in OS.get_cmdline_user_args(): extra_checks.call_deferred()
	if "--stable" in OS.get_cmdline_user_args(): stability_check.call_deferred()
	if "--layout" in OS.get_cmdline_user_args(): board_checks.call_deferred()
	if "--campaign" in OS.get_cmdline_user_args(): campaign_test.call_deferred()
	if test_mode: smoke_test.call_deferred()
	if "--squad" in OS.get_cmdline_user_args(): squad_test.call_deferred()
	if "--portraits" in OS.get_cmdline_user_args():
		for k in RECRUITS: recruit(k)
		for enemy in enemies: actors[enemy].hide()
		follow=false
		focus=Vector3(14.8,1.,6.55)
		camera.size=4.95
		yaw=.28
		pitch=.61
		ui.root.hide()
		for i in team.size():
			var a=team[i]
			a.position=Vector3(14.8,0,6.55)+Vector3(.96,0,-.276)*(i-1.5)*1.42
			a.last=a.position
			a.heading=.28
		await get_tree().create_timer(.65).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://party.png")
		get_tree().quit()
	if "--battle" in OS.get_cmdline_user_args() or "--arena" in OS.get_cmdline_user_args() or "--layout" in OS.get_cmdline_user_args():
		s.save_path="res://training.save"
		for k in RECRUITS: recruit(k)
		for id in enemies: remove_actor(id)
		enemies.clear()
		open_gate("vent")
		s.pos=Vector2i(22,7)
		for i in team.size(): team[i].position=xyz(s.pos+Vector2i(-i%2,i))
		tactics.begin(true)
		focus=Vector3(24,0,6)
		follow=false
		camera.size=11.
		if "--arena" in OS.get_cmdline_user_args() or "--layout" in OS.get_cmdline_user_args(): return
		await get_tree().create_timer(.7).timeout
		tactics.hover(Vector2i(23,4))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://battle.png")
		get_tree().quit()
	if "--preview" in OS.get_cmdline_user_args():
		await get_tree().create_timer(.75).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://preview.png")
		get_tree().quit()

func xyz(p):
	return Vector3(p.x,0,p.y)

func tile(p):
	return Vector2i(roundi(p.x),roundi(p.z))

func build():
	s.setup()
	ui.load_history()
	ui.latest()
	lead=0
	solo=false
	paused=false
	treat=false
	zones.clear()

	if art:
		remove_child(art)
		art.queue_free()
	art=Art.new()
	add_child(art)
	ui.clear(ui.tags)
	team.clear()
	party_labels.clear()
	markers.clear()
	highlight=false
	points.clear()
	tags.clear()
	actors.clear()
	enemies.clear()
	route=[]
	goal=""
	data=rules.runtime.LoadMap(s.area)
	grid=AStarGrid2D.new()
	grid.region=Rect2i(1,1,int(data.width)-1,int(data.height)-1)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for r in data.blocks: grid.fill_solid_region(Rect2i(r[0],r[1],r[2],r[3]))
	rules.board(self)
	art.build(data,s.area)
	if art.drawbridge and s.flags.has("ending"): art.drawbridge.rotation.z=0
	if art.gate: art.gate.visible=not s.flags.has("gate")
	if s.area=="street" and not s.flags.has("gate"):
		grid.set_point_solid(Vector2i(10,7))
		for id in data.enemies:
			enemies[id]=18 if id=="thug" else 14
			put(id,data.enemies[id])
	for id in data.objects:
		if id=="arthur" and s.flags.has("death") or id in story.VETS and s.flags.get("camp") in ["cut","rust","leave"]: continue
		if RECRUITS.get(id,"") not in s.party:
			put(id,data.objects[id])
			if id in s.flags.get("rivet.wounded",[]): actors[id].resting=true
	if s.area=="street":
		data.enemies.merge(data.patrol)
		if practice and not s.flags.has("patrol") and not s.flags.has("post"):
			for id in data.patrol: put(id,data.patrol[id])
	story.populate()
	for id in s.bodies:
		var entry=s.bodies[id]
		if (entry[3] if entry.size()>3 else "street")==s.area: put(id,entry)
	eyes=art.group(Vector3.ZERO)
	for i in s.party.size(): add_member(i)
	marker=art.ring(art,.66,Art.GOLD)
	marker.hide()
	focus=xyz(s.pos)
	follow=true
	update_camera()
	refresh()

func spawn_point(i):
	if i==0: return xyz(s.pos)
	var pick=s.pos
	var best=INF
	var offsets=[Vector2i.ZERO,Vector2i(-1,1),Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(0,2)]
	for dx in range(-3,4):
		for dz in range(-3,4):
			var p=s.pos+Vector2i(dx,dz)
			if not grid.is_in_boundsv(p) or grid.is_point_solid(p) or p in points.values(): continue
			var score=p.distance_to(s.pos+offsets[i%offsets.size()])+.2*p.distance_to(s.pos)
			for r in data.get("no_spawn",[]):
				if Rect2i(r[0],r[1],r[2],r[3]).has_point(p): score+=100
			for ally in team:
				if tile(ally.position).distance_to(p)<1.4: score+=20
			if score<best and not grid.get_id_path(s.pos,p).is_empty():
				pick=p
				best=score
	return xyz(pick)

func add_member(i):
	var a=art.person(spawn_point(i),s.member(i).id if i>0 else "主角")
	team.append(a)
	a.base_ring=art.ring(a,1.03,Art.MINT if i==0 else Art.GOLD)
	var nameplate=ui.tag(s.display_name(i),Hud.JADE,profile.bind(i))
	nameplate.hide()
	party_labels.append(nameplate)

func put(id,entry):
	var p=Vector2i(entry[1],entry[2])
	points[id]=p
	var hostile=id in enemies or id in data.get("patrol",{}) or id in data.get("squad",{})
	var human=hostile or id in RECRUITS or id in ["veteran","nurse","arthur","rub","eth"]
	if human:
		actors[id]=art.person(xyz(p),id)
		if id=="veteran" and s.flags.has("pipe"): actors[id].resting=true
		actors[id].base_ring=art.ring(actors[id],1.06,"ff583b" if hostile else Art.GOLD)
		grid.set_point_solid(p)
	elif id=="memorial":
		actors[id]=load("res://Runtime/Memorial.cs").new()
		art.add_child(actors[id])
		actors[id].position=xyz(p)
		grid.set_point_solid(p)
	else: actors[id]=art.prop(id,xyz(p))
	tags[id]=ui.tag(entry[0],"ffa18d" if hostile else Hud.GOLD,order.bind(id))
	if hostile:
		tags[id].mouse_entered.connect(tactics.hover_tag.bind(id))
		tags[id].mouse_exited.connect(tactics.hover.bind(tactics.NONE))

func remove_actor(id):
	if markers.has(id):
		markers[id].queue_free()
		markers.erase(id)
	grid.set_point_solid(points[id],false)
	actors[id].queue_free()
	tags[id].queue_free()
	actors.erase(id)
	tags.erase(id)
	points.erase(id)

func record(msg,kind=""):
	if kind=="": kind="战斗" if battle else "剧情"
	s.history.append(msg)
	s.flags.types.append(kind)
	ui.feed(msg)

func refresh():
	ui.title.text=data.title
	ui.task.text=rules.runtime.Objective("street",s.flags,s.party)
	if s.area=="dock": ui.task.text="转动吊桥绞盘" if s.flags.has("boss") else "靠近吊桥关卡"
	if s.area not in ["street","dock"]:
		ui.task.text=rules.runtime.Objective(s.area,s.flags,s.party)
		if ui.task.text=="": ui.task.text="搜索物资，返回铆钉街"
	if actors.has("memorial"):
		var named=s.flags.get("rivet.name")=="returned"
		actors.memorial.MarkNamed(named)
		tags.memorial.text="埃利斯的灵位" if named else "矿工灵位 · 四十七号"
	if s.flags.has("ending"): ui.task.text="零号死账   /   账目平讫"
	ui.finish.visible=battle
	ui.resources.visible=battle and not treat
	ui.combat.visible=not battle or treat
	profiles.RefreshRoster()
	ui.clear(ui.actions)
	ui.combat.text="左键移动与交互    ·    滚轮缩放    Q / E 旋转    右拖平移    C 跟随    Tab 显示标记    Esc 关闭"
	if not battle:

		ui.button(ui.actions,"解除潜行" if stealth else "潜行  H",sneak)
		ui.button(ui.actions,"人物与行囊  I",bag)
		ui.button(ui.actions,"血清 × "+str(s.items.get("凝血血清",0)),target_heal,not s.items.has("凝血血清"))
	menu.tools()
	ui.screen_copy.visible=paused
	ui.pause_filter.visible=paused
	art.process_mode=Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if paused: ui.combat.text="已暂停    /    空格继续"
	update_vision()

	for id in tags:
		if id in enemies:
			tags[id].text=data.enemies[id][0]+"  "+str(enemies[id])
			ui.enemy_health(tags[id],enemies[id])
		if id in s.boxes and s.flags.has("opened_"+id):
			var label=tags[id].text.split(" · 空")[0].split(" · 剩余")[0]
			tags[id].text=label+(" · 空" if s.boxes[id].is_empty() else " · 剩余 %d 项"%s.boxes[id].size())
		if id=="valve" and s.flags.has("gate"): tags[id].text="已泄压 · 街门开启" if s.flags.gate=="vent" else "街门已开"
		if id=="pipe" and s.flags.has("pipe"): tags[id].text="母管已泄压"
	if battle: tactics.draw_ui()
	for a in team: a.set_board(battle)
	for id in ["tent","clinic"]:
		if id in actors: actors[id].visible=not battle
	for id in actors:
		var actor=actors[id]
		if actor is Art.Crew: actor.set_board(battle)
	for member in team: member.crouch=stealth
	for i in team.size(): team[i].equip(s.member(i).gear[0])
	if treat: ui.combat.text="点击右侧队员头像注射血清   ·   Esc 取消"
	sun.light_energy=.14 if stealth else .55

func toggle_sound():
	audio.muted=not audio.muted
	refresh()

func toggle_view():
	if not battle or busy: return
	pitch=BATTLE_PITCH if pitch==OVERHEAD_PITCH else OVERHEAD_PITCH
	update_camera()
	tactics.hover(Vector2i(-1,-1))
	refresh()

func update_camera():
	var pivot=focus
	if battle: pivot+=Vector3(sin(yaw),0,cos(yaw))*camera.size*.064/sin(pitch)
	camera.position=pivot+Vector3(sin(yaw)*18,18*tan(pitch),cos(yaw)*18)
	camera.look_at(pivot)

func pan_camera(direction,dt):
	var right=Vector3(cos(yaw),0,-sin(yaw))
	var down=Vector3(sin(yaw),0,cos(yaw))
	var axis=direction.normalized()
	follow=false
	focus+=(right*axis.x+down*axis.y/sin(pitch))*camera.size*dt*.78
	focus.x=clamp(focus.x,0,data.width)
	focus.z=clamp(focus.z,0,data.height)

func _process(dt):
	if not art: return
	ui.minimap.queue_redraw()
	if stealth and not battle and not busy: show_intel()
	if not ui.modal.visible and not busy and not creating and get_window().has_focus():
		var keys=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		if keys!=Vector2.ZERO: pan_camera(keys,dt)
	if not ui.modal.visible and not busy and not paused:
		yaw+=(int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)))*dt*1.6
		if not route.is_empty(): walk(dt)
	if follow and not fixed_camera and not paused and not ui.modal.visible:
		var target=team[tactics.idx if battle else lead].position
		if battle: target=target.lerp(xyz(points[enemies.keys()[0]]),.34) if not enemies.is_empty() else target
		var frame=clamp((camera.size-6.)/6.8,0.,1.)
		target.x=clamp(target.x,7.2*frame,data.width-6.*frame)
		target.z=clamp(target.z,5.*frame,data.height-5.*frame)
		target.y=.84*(1.-frame)
		if focus.distance_to(target)>camera.size*.31: focus=target
		elif focus.distance_to(target)>camera.size*.215:
			focus=focus.move_toward(target,min(dt*5.4,focus.distance_to(target)-camera.size*.215))
	update_camera()
	var people=team.duplicate()
	for a in actors.values():
		if a is Art.Crew and a.visible: people.append(a)
	var unit_px=get_viewport().get_visible_rect().size.y/camera.size
	tactics.canvas.space_units(self,people,unit_px)
	for tank in art.boilers:
		var hide_top=false
		if battle:
			for actor in team+enemies.keys().map(func(k): return actors[k]):
				var gap=camera.unproject_position(actor.position)-camera.unproject_position(tank.position)
				var scale_unit=unit_px
				if abs(gap.x)<1.15*scale_unit and gap.y<0 and gap.y> -2.55*scale_unit:
					hide_top=true
					break
		if battle and not hide_top:
			for step in tactics.canvas.previous:
				var delta=camera.unproject_position(xyz(step))-camera.unproject_position(tank.position)
				if abs(delta.x)<unit_px and delta.y<0 and delta.y> -2.5*unit_px:
					hide_top=true
					break
		tank.scale.y=.17 if hide_top else 1.
	for facade in art.walls:
		facade.visible=camera.position.z>=facade.position.z or focus.z<facade.position.z
	var inspect=Input.is_key_pressed(KEY_TAB) and not busy and not ui.modal.visible
	if inspect!=highlight: set_highlights(inspect)
	for i in team.size():
		var b=party_labels[i]
		b.visible=highlight
		if highlight:
			b.text=s.display_name(i)
			b.position=team[i].screen_foot(camera,unit_px)-Vector2(b.size.x*.5,unit_px*team[i].screen_height()+b.size.y+4.)
	for id in tags:
		var b=tags[id]
		var p=actors[id].position
		var nearby=p.distance_to(team[lead].position)<4.2
		b.visible=(id in enemies or id=="steam" and not s.flags.has("exploded")) if battle else not busy and (highlight or nearby or id in enemies or id in ["exit","tent","clinic","post","dock","winch"])
		if highlight and actors[id].visible: b.visible=true
		var height=(actors[id].screen_height()/cos(pitch)) if actors[id] is Art.Crew else 1.95
		if id.begins_with("dead"): height=.68
		if id in ["post","clinic","tent","exit","memorial"]: height=2.84
		if id in s.boxes and not id.begins_with("dead"): height=1.23
		b.position=camera.unproject_position(p+Vector3.UP*height)-Vector2(b.size.x*.5,b.size.y+6.)

	tactics.canvas.place_labels(self,people,unit_px)

func set_highlights(active):
	highlight=active
	for id in tags:
		var human=actors[id] is Art.Crew
		var hostile=id in enemies or id in data.get("squad",{}) or id in data.get("patrol",{})
		var color="ff9679" if hostile else "8ee2c8" if human else "ffcf78" if id in s.boxes else "8bd5ff" if id in ["exit","tent","clinic","dock"] else "f2b1ef"
		var b=tags[id]
		b.add_theme_color_override("font_color",Color(color if active else "ffa18d" if hostile else Hud.GOLD))
		b.add_theme_stylebox_override("normal",ui.style("132736" if active else "0b151eee",color if active else "966842",7))
		if not human and not markers.has(id) and active:
			var ring=art.ring(art,2.45 if id in ["clinic","tent","dock"] else 1.45,color)
			ring.position=actors[id].position+Vector3.UP*.095
			markers[id]=ring
		if markers.has(id): markers[id].visible=active and actors[id].visible and not battle

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F2:
		ui.toggle_scale()
		return
	if busy:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_SPACE,KEY_ESCAPE]: story.skipped=true
		return
	if creating: return
	if e is InputEventKey and e.pressed and not e.echo:
		if profiles.visible:
			match e.keycode:
				KEY_P,KEY_ESCAPE: close()
				KEY_I: close()
				KEY_LEFT: profiles.Cycle(-1)
				KEY_RIGHT: profiles.Cycle(1)
			return
		if battle and not ui.modal.visible and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			tactics.confirm()
			return
		if battle and not ui.modal.visible and e.keycode==KEY_ESCAPE:
			tactics.cancel_preview()
			return
		if e.keycode==KEY_ESCAPE: close()
		elif ui.modal.visible and e.keycode in [KEY_I,KEY_J] and not get_viewport().gui_get_focus_owner() is LineEdit: close()
		elif not ui.modal.visible:
			match e.keycode:
				KEY_P: profile()
				KEY_I: bag()
				KEY_G: if not battle: toggle_group()
				KEY_F: if not battle: formation()
				KEY_R:
					if battle: tactics.maneuver(3)
					else: menu.repair()
				KEY_4: if battle: tactics.maneuver(3)
				KEY_5: target_heal()
				KEY_6: if battle: tactics.choose(1)
				KEY_7,KEY_8,KEY_9: if battle: tactics.maneuver(e.keycode-KEY_7)
				KEY_J: journal()
				KEY_H: if not battle: sneak()
				KEY_V: toggle_view()
				KEY_C:
					fixed_camera=false
					follow=true
					focus=team[tactics.idx if battle else lead].position
					refresh()
				KEY_SPACE:
					if battle: tactics.advance()
					else: pause_game()
				KEY_1,KEY_2,KEY_3: if battle: tactics.choose(e.keycode-KEY_1)
	if ui.modal.visible: return
	if battle and e is InputEventMouseMotion:
		var ground=Plane(Vector3.UP,tactics.canvas.SURFACE_Y if battle else 0.).intersects_ray(camera.project_ray_origin(e.position),camera.project_ray_normal(e.position))
		if ground!=null: tactics.hover(tile(ground),tactics.canvas.target_at(self,e.position,tile(ground)))
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		follow=false
		var right=camera.global_basis.x
		focus-=(right*e.relative.x+right.cross(Vector3.UP)*e.relative.y)*camera.size/get_viewport().size.y
		focus.x=clamp(focus.x,0,data.width)
		focus.z=clamp(focus.z,0,data.height)
	if e is InputEventMouseButton and e.pressed:
		if battle and e.button_index==MOUSE_BUTTON_RIGHT: tactics.cancel_preview()
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: camera.size=max(4.5,camera.size-1)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: camera.size=min(16 if battle else 24,camera.size+1)
		if e.button_index==MOUSE_BUTTON_LEFT:
			var pt=Plane(Vector3.UP,tactics.canvas.SURFACE_Y if battle else 0.).intersects_ray(camera.project_ray_origin(e.position),camera.project_ray_normal(e.position))
			if pt==null: return
			if battle:
				var selected=tactics.canvas.target_at(self,e.position,tile(pt))
				if selected!="": order(selected)
				else: tactics.plan_move(tile(pt))
				return
			for id in actors:
				if not actors[id].visible: continue
				if pt.distance_to(actors[id].position)<.65 or e.position.distance_to(camera.unproject_position(actors[id].position+Vector3.UP))<24:
					order(id)
					return

			move(tile(pt))

func order(id):
	if busy or paused or ui.modal.visible: return
	if battle:
		if id=="steam": tactics.explode()
		elif id in enemies: tactics.plan_attack(id)
		return

	if (id=="post" or id in data.get("patrol",{})) and not s.flags.has("gate"): return record("先从总阀打开街门。")
	if id in data.get("squad",{}): id={"tent":"pipe","clinic":"nurse","dock":"bridge"}[s.area]
	if id=="dock" and not s.flags.has("gate"): return record("先打开街门。","探索")
	if id in enemies: id="valve"
	if id in data.get("patrol",{}): id="post"
	move(points[id],id)

func move(p,id=""):
	if paused: return
	if s.area=="dock" and p.x>5 and not s.flags.has("boss"):
		id="bridge"
		p=points.bridge
	if battle and not route.is_empty(): return
	if not grid.is_in_boundsv(p): return
	var start=tile(team[lead].position)
	var best=[]
	var distance=INF
	var offsets=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN] if id!="" else [Vector2i.ZERO]
	if id in data.get("approach",{}):
		var at=data.approach[id]
		offsets=[Vector2i(int(at[0]),int(at[1]))-p]
	for offset in offsets:
		var dest=p+offset
		if not grid.is_in_boundsv(dest) or grid.is_point_solid(dest): continue
		var path=grid.get_id_path(start,dest)
		if path.size()>0 and path.size()<distance:
			best=path
			distance=path.size()
	if best.is_empty(): return record("道路不通，先检查街门或绕过障碍。")
	best.pop_front()
	route=best
	goal=id
	follow=not fixed_camera
	if route.is_empty(): arrive()
	else:
		marker.position=xyz(route.back())+Vector3.UP*.05
		marker.show()

func walk(dt):
	var a=team[lead]
	var dest=xyz(route.front())
	footsteps-=dt
	if footsteps<=0.:
		footsteps=.39 if stealth else .245
		audio.cue("boot",-31. if stealth else -20.,randf_range(.87,1.1))
	a.position=a.position.move_toward(dest,dt*(2.7 if stealth else 5.2))
	for i in range(1,team.size() if not solo else 1):
		var delta=team[i-1 if column or i==1 else 0].position-team[i].position
		if not column and i>=2: delta+=Vector3(-1 if i==2 else 1,0,1.1)
		var next=tile(team[i].position+delta.normalized()*.46)
		if not grid.is_in_boundsv(next) or grid.is_point_solid(next) or delta.length()>2.5:
			var path=grid.get_id_path(tile(team[i].position),tile(team[0].position))
			if path.size()<2: continue
			delta=xyz(path[1])-team[i].position
			team[i].position=team[i].position.move_toward(xyz(path[1]),dt*5.4)
			continue
		if delta.length()>.94 and s.hp[i]>0:
			team[i].position+=delta.normalized()*min(delta.length()-.94,dt*5.4)
	if a.position.is_equal_approx(dest):
		route.pop_front()
		s.pos=tile(team[0].position)
		if practice and s.area=="street" and actors.has("iron") and (goal=="" and s.pos.x>=28 and s.pos.y<=8 or goal=="post" and s.pos.x>=22 and s.pos.y>=3 and s.pos.y<=10):
			tactics.begin(true)
			return
		if not battle and not busy and not ui.modal.visible:
			var event=scenes.Nearby(goal)
			if not event.is_empty():
				route.clear()
				goal=""
				marker.hide()
				interact(event)
				return
		if route.is_empty(): arrive()

func arrive():
	marker.hide()
	record(s.display_name(lead)+" 抵达 (%d, %d)"%[tile(team[lead].position).x,tile(team[lead].position).y],"探索")
	var id=goal
	goal=""
	if id!="": interact(id)

func dialogue_icon(role): return preload("res://sprites.gd").portrait(role)
func profile_icon(i): return preload("res://sprites.gd").portrait(team[i].role)

func profile_art(id,weapon):
	var role="主角" if id=="hero" else "veteran" if id in story.VETS else id
	return preload("res://sprites.gd").frame(role,0,false,false,false,weapon)

func profile(i=-1):
	if busy or creating: return
	profiles.OpenPage(i if i>=0 else tactics.idx if battle else lead)

func close():
	if busy or creating: return
	ui.replies.clear()
	treat=false
	profiles.Dismiss()
	ui.modal.hide()
	refresh()

func back():
	if scenes.Active: return
	ui.option("返回    Esc",close)

func help_page():
	if busy: return
	ui.show_page("雾港生存手册","左键点击地面行走，点金色名牌接近并交互。WASD 平移，Q / E 旋转，C 回到队伍。G 切换全队。F2 切换大号界面。按住 Tab 高亮地点、容器、机关和人物。靠近事件会触发对白，数字键选择，空格推进，Esc 离开。\n\n右键头像或按 P 看人物志。先搜铁柜，按 I 装备武器。找奥托后开阀，或按 H 潜行免检定。街门以东有两处室内场景，沿铁轨向东找到邮管。\n\n交战时点击格子预览路线，点击敌人预览射线。再点一次或按 Enter 确认，右键或 Esc 取消。每轮一次行动、一次附赠。R 装填，7 疾行，8 防守，9 瞄准。血清点右侧头像，I 可换装。按 1 射击、2 近战、3 战技，空格交给下一人。青格可移动，亮红格内敌人可攻击。V 切换俯视。战前记得存档。")
	back()

func journal(): menu.journal()

func save_game():
	if busy or battle or not route.is_empty(): return record("请在探索时停下再存档。")
	saves.Open(true)

func load_game():
	if busy or battle: return
	saves.Open(false)

func resume_slot(fresh,slot):
	s=fresh
	creating=false
	stealth=false
	fixed_camera=false
	build()
	record("第 %02d 格主存档异常，已恢复备份。"%slot if s.recovered else "已读取第 %02d 格。"%slot,"探索")

func sneak():
	if busy or battle: return
	stealth=not stealth
	record("潜行中  ·  避开视线可无声开阀。" if stealth else "恢复正常行走。","探索")
	refresh()

func spend(command):
	match rules.costs[command]:
		"Action": ammo_action=false
		"Bonus": healing=false

func target_heal():
	if busy or not s.items.has("凝血血清") or battle and not healing: return
	treat=not treat
	refresh()

func heal(i):
	var cap=s.member(i).cap
	if busy or not healing or not s.items.has("凝血血清") or s.hp[i]>=cap: return
	var result=rules.heal(s,i)
	s.hp[i]=result[1]
	team[i].resting=false
	s.add("凝血血清",-1)
	treat=false
	if battle: spend("serum")
	tactics.pop(team[i],"+"+str(result[2]),"9dffc5")
	record(s.display_name(i)+" 注射血清，生命恢复至 "+str(s.hp[i]),"物品")
	audio.cue("glass",-15.)
	if not battle: scenes.Aside(s.display_name(i),"针管里的淡红色液体缓缓退去。","恢复 "+str(result[2])+" 点生命。",team[i].role)
	refresh()

func bag(): menu.bag()
func equip(item): menu.change(0,item,0)
func loot(id): menu.loot(id)

func observation(line,motion=""):
	var title=tags[scene_id].text if tags.has(scene_id) else "铆钉街手记"
	ui.scene(title,line,motion)
	ui.reply("继续    空格",close,true)

func search_scene(id):
	var title=tags[id].text.split(" · 空")[0].split(" · 剩余")[0]
	var items=s.boxes[id]
	var found="里面空空如也。" if items.is_empty() else "我找到了"+"、".join(items.keys())+"。"
	if id=="notes" and not items.is_empty(): found="「北面亮绿灯的是医馆，南面是老兵营地。」"
	var motion="我又检查了一遍，连角落也没放过。" if s.flags.has("opened_"+id) else ""
	ui.scene(title,found,motion)
	ui.reply("查看物品    空格",loot.bind(id),true)

func passage(id):
	ui.scene(tags[id].text,"要去这里吗？")
	ui.option("前往"+tags[id].text.trim_prefix("返回").trim_suffix(" →"),change_area.bind(id))

func take_all(id):
	for item in s.boxes[id].keys():
		record("收入行囊  ·  "+item+" × "+str(s.boxes[id][item]),"物品")
		rules.transfer(s,id,item,true,s.boxes[id][item])
	menu.loot(id,s.display_name(lead)+" 把剩下的物品一一收进行囊。")

func interact(id):
	scene_id=id
	scenes.Mark(id)
	if story_event("talk."+id): return
	if id=="winch" and s.flags.has("boss") and not s.flags.has("ending"):
		ui.scene("吊桥绞盘","压下手柄，就能放下吊桥。")
		ui.option("放下吊桥",story.interact.bind("winch"))
		return
	if id in s.boxes: return search_scene(id)
	if id in RECRUITS:
		ui.scene(tags[id].text,"“"+story.prologue.RecruitmentLine(id)+"”")
		ui.option("一起走。",recruit.bind(id))
	elif id in rules.runtime.Doors(s.area):
		passage(id)
		return
	elif id=="valve":
		if s.flags.has("gate"): return observation("通往铆钉街的门已开启。")
		ui.scene("充气站   /   街门外的脚步","两支枪口正对着铁门。引导高压白汽冲向街道，可以逼退回收队。")
		ui.option("潜行开阀  ·  必定成功" if hidden_team() else "扳动总阀   ·   d20 + %d    难度 12"%(10 if "奥托" in s.party or s.flags.job==2 else 3),release)
		ui.option("破门迎战",start_fight)
	else:
		story.interact(id)
		return
	back()

func story_event(trigger):
	var key=rules.runtime.FindScene(s.area,trigger,s.flags,s.party)
	if key.is_empty(): return false
	if is_instance_valid(stage) and stage.Playing(): return false
	ui.modal.hide()
	stage=load("res://Runtime/StoryStage.cs").new()
	add_child(stage)
	stage.Begin(self,rules.runtime,key)
	return true

func change_area(id):
	if busy: return
	var door=rules.runtime.Destination(s.area,id)
	if door.is_empty(): return
	s.pos=door.pos
	s.area=door.area
	build()
	record("抵达 "+data.title,"探索")

func recruit(id):
	if RECRUITS[id] in s.party: return
	s.party.append(RECRUITS[id])
	s.hp.append(24)
	s.setup()
	add_member(s.party.size()-1)
	remove_actor(id)
	record(RECRUITS[id]+" 加入了队伍。")
	close()
	scenes.Aside(RECRUITS[id],"他收拾好随身的东西，走到我身旁。",RECRUITS[id]+" 加入了队伍。",id)

func steam(p):
	audio.cue("valve",-10.)
	for i in range(22):
		var puff=art.part(art,p,Vector3.ONE*.25,"d3e7ed","ball")
		var t=create_tween()
		t.tween_interval(i*.035)
		t.tween_property(puff,"position",p+Vector3(randf_range(1,4),randf_range(.6,2.6),randf_range(-1,1)),.62)
		t.parallel().tween_property(puff,"scale",Vector3.ONE*randf_range(.65,1.5),.45)
		t.tween_property(puff,"scale",Vector3.ONE*.01,.33)
		t.tween_callback(puff.queue_free)

func release():
	if not hidden_team():
		var roll=int(rules.ask("roll 20"))
		var mod=10 if "奥托" in s.party or s.flags.job==2 else 3
		record("机械手艺  ·  %d + %d 对抗 12"%[roll,mod],"检定")
		if roll+mod<12:
			record("阀杆卡住，回收队破门！")
			start_fight()
			return
	close()
	busy=true
	follow=false
	focus=Vector3(13,0,7)
	steam(Vector3(10,1,7))
	scenes.ShowScene("valve","街门开启","高压蒸汽迫使回收队撤退。","我扳下总阀，白汽冲过街门。",true)
	record("白汽冲过街门，回收队转身撤离。")
	await get_tree().create_timer(.48).timeout
	for id in enemies:
		var a=actors[id]
		a.heading=PI*.5
		var t=create_tween()
		t.tween_property(a,"position:x",22.,1.9)
		t.parallel().tween_property(a,"position:z",6. if id=="thug" else 7.,.7)

	for i in 40:
		if story.skipped: break
		await get_tree().create_timer(.05).timeout
	story.skipped=false
	ui.modal.hide()
	for id in enemies: remove_actor(id)
	enemies.clear()
	open_gate("vent")

func open_gate(method):
	art.gate.hide()
	s.flags.gate=method
	if method=="vent": story.consequence("vent")
	grid.set_point_solid(Vector2i(10,7),false)
	battle=false
	busy=false
	follow=true
	healing=true
	stealth=false
	record("街门已开。沿铁轨往东走。")
	refresh()

func start_fight():
	tactics.begin()

func shoot(a,b,melee=false,hit=true):
	var diff=b.position-a.position
	a.heading=atan2(diff.x,diff.z)
	a.rotation.y=a.heading
	if melee or a.role=="thug":
		a.aim=1.
		var origin=a.position
		var swing=art.group(origin+Vector3.UP*.65)
		swing.rotation.y=a.heading
		var head=art.group(Vector3(0,0,.73),swing)
		art.part(head,Vector3.ZERO,Vector3(.11,.16,.78),"ffb052","box",true)
		art.part(head,Vector3(0,0,.34),Vector3(.42,.16,.18),"ffc775","box",true)
		swing.rotation.y-=1.1
		var trail=create_tween()
		trail.tween_property(swing,"rotation:y",a.heading+1.1,.25)
		trail.tween_callback(swing.queue_free)
		var t=create_tween()
		t.tween_property(a,"position",origin+diff*.45,.13)
		t.tween_property(a,"position",origin,.17)
		await get_tree().create_timer(.13).timeout
		audio.cue("impact")
		if hit: b.hit=1.
		await t.finished
		a.aim=0.
		a.heading=atan2(diff.x,diff.z)
		return
	await create_tween().tween_property(a,"aim",1.,.18).finished
	await get_tree().process_frame
	var start=a.position+Vector3.UP*.92*a.scale.y+diff.normalized()*.63
	var end=b.position+Vector3.UP*.88*b.scale.y+(Vector3.ZERO if hit else Vector3.UP*1.7)
	ui.guide.Fire(a,b,hit)
	audio.cue("blast" if a.gun=="双管霰弹枪" else "shot",-6.,.85 if a.gun=="长管步枪" else 1.)
	a.kick=1.
	var ray=art.part(art,(start+end)*.5,Vector3(.064,.064,start.distance_to(end)),Art.GOLD,"box",true)
	ray.look_at(end)
	var flash=art.part(art,start,Vector3.ONE*.4,"ffeb96","ball",true)
	var light=OmniLight3D.new()
	flash.add_child(light)
	light.light_color=Color("ffa540")
	light.light_energy=6
	light.omni_range=3
	for i in range(8):
		var spark=art.part(art,end,Vector3.ONE*.064,"ffc16a","ball",true)
		var tw=create_tween()
		tw.tween_property(spark,"position",end+Vector3(randf_range(-.6,.6),randf_range(-.24,.71),randf_range(-.6,.6)),.22)
		tw.parallel().tween_property(spark,"scale",Vector3.ONE*.002,.24)
		tw.tween_callback(spark.queue_free)
	if hit: b.hit=1.
	await get_tree().create_timer(.085).timeout
	ray.queue_free()
	flash.queue_free()
	await create_tween().tween_property(a,"aim",0.,.21).finished

func hurt(id,dmg):
	enemies[id]-=dmg
	record(data.enemies[id][0]+" 受伤 −"+str(dmg))
	if enemies[id]<=0:
		var corpse="dead_"+id
		var p=points[id]
		s.bodies[corpse]=[data.enemies[id][0]+("残骸" if id.begins_with("dog") else "的尸体"),p.x,p.y,s.area]
		s.boxes[corpse]={"克朗":3,"凝血血清":1,"废零件":1}
		if id.begins_with("dog") or id.begins_with("rust"): s.boxes[corpse]={"废零件":3}
		if id.begins_with("heavy") or id=="iron": s.boxes[corpse]["铆接胸甲"]=1
		if id=="captain": s.boxes[corpse]={"克朗":12,"军用步枪":1,"黄铜瞄镜":1}
		if "打手" in data.enemies[id][0]: s.boxes[corpse]["铆钉斧"]=1
		remove_actor(id)
		enemies.erase(id)
		put(corpse,s.bodies[corpse])
	refresh()

func travel_test(id):
	for retry in 12:
		order(id)
		while not route.is_empty(): walk(.4)
		if scene_id==id and scenes.Active:
			sheet_button("前往").pressed.emit()
			return
		if scenes.Active: close()
		elif is_instance_valid(stage) and stage.Playing(): stage.EndScene()
		await get_tree().process_frame
	assert(false,"Travel failed")

func interaction_test():
	await get_tree().process_frame
	story.start(0,0)
	assert(scenes.Active)
	await shot("opening_scene")
	close()
	move(Vector2i(6,4))
	while not route.is_empty(): walk(.4)
	assert(scenes.Active and scene_id=="otto")
	await shot("conversation")
	sheet_button("一起走").pressed.emit()
	assert(s.party.size()==2 and not scenes.Active)
	var key=InputEventKey.new()
	key.keycode=KEY_TAB
	key.pressed=true
	Input.parse_input_event(key)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(markers.has("box") and markers.box.visible and party_labels[1].visible)
	await shot("highlight")
	key.pressed=false
	Input.parse_input_event(key)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not markers.box.visible)
	order("box")
	while not route.is_empty(): walk(.4)
	assert(scenes.Active and not s.flags.has("opened_box"))
	await get_tree().create_timer(.6).timeout
	assert(actors.box.get_node("Lid").rotation.x<-.9)
	await shot("search_scene")
	# Number keys also activate the sole continue option.
	var confirm=InputEventKey.new()
	confirm.keycode=KEY_1
	confirm.pressed=true
	Input.parse_input_event(confirm)
	await get_tree().process_frame
	assert(ui.sheet.is_visible_in_tree() and s.flags.has("opened_box") and is_zero_approx(actors.box.get_node("Lid").rotation.x))
	confirm.pressed=false
	Input.parse_input_event(confirm)
	close()
	menu.pick(1)
	move(Vector2i(9,7))
	while not route.is_empty(): walk(.4)
	assert(scenes.Active and scene_id=="valve" and not s.flags.has("gate"))
	close()
	assert(scenes.Nearby("")=="")
	open_gate("vent")
	change_area("clinic")
	ui.toggle_scale()
	interact("nurse")
	assert(scenes.Active and not s.flags.has("clinic"))
	await shot("nurse_scene")
	close()
	order("memorial")
	while not route.is_empty(): walk(.4)
	assert(busy and stage.Playing())
	stage.EndScene()
	for id in ["medicine","donations"]:
		interact(id)
		assert(scenes.Active and sheet_button("查看物品")!=null)
		close()
	interact("nurse")
	sheet_button("默许拆卸").pressed.emit()
	await get_tree().process_frame
	assert(busy and story.movie)
	story.skipped=true
	while busy: await get_tree().process_frame
	assert(s.flags.clinic=="shortcut" and scenes.Active)
	close()
	interact("nurse")
	assert(s.flags["heard.nurse"].contains("袖口") and scenes.Active)
	close()
	change_area("exit")
	interact("box")
	sheet_button("查看物品").pressed.emit()
	sheet_button("全部拿取").pressed.emit()
	close()
	interact("box")
	assert(s.boxes.box.is_empty() and scenes.Active and not actors.box.get_node("Contents").visible)
	close()
	for id in ["notes","post","vent","greg","finn"]:
		interact(id)
		assert(scenes.Active)
		close()
	change_area("tent")
	for id in ["locker","bypass","rub","eth","veteran","pipe"]:
		interact(id)
		assert(scenes.Active)
		close()
	print("PASS: proximity, companion, dialogue, containers, highlight, departure, clinic, memorial and revisits")
	get_tree().quit()

func smoke_test():
	await get_tree().process_frame
	s.save_path="res://smoke.tmp"
	assert(team[0].rig.get_bone_count()==13)
	order("box")
	while not route.is_empty(): walk(.3)
	assert(scenes.Active)
	sheet_button("查看物品").pressed.emit()
	assert(ui.modal.visible)
	take_all("box")
	close()
	equip("双管霰弹枪")
	close()
	assert(grid.get_id_path(s.pos,Vector2i(21,4)).is_empty())
	recruit("otto")
	sneak()
	assert(team[0].gun==s.gun and team[1].crouch and tags.thug.get_node("Life").value==18)
	await get_tree().create_timer(.26).timeout
	assert(team[0].crouched>.8)
	await release()
	assert(s.flags.gate=="vent" and enemies.is_empty() and not team[0].crouch)
	for id in ["clinic","tent"]:
		await travel_test(id)
		assert(s.area==id)
		if id=="clinic":
			take_all("medicine")
			await story.clinic("pay")
		else:
			s.flags.bypass=true
			await story.camp("cut")
		close()
		change_area("exit")
	assert(s.write(s.save_path))
	s=rules.runtime.NewState()
	s.save_path="res://smoke.tmp"
	assert(s.read_save(s.save_path) and s.flags.debt and s.flags.pipe)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://smoke.tmp"))
	s=rules.runtime.NewState()
	build()
	order("valve")
	while not route.is_empty(): walk(.4)
	start_fight()
	tactics.rigged.assign([20,8,1,20,8])
	await tactics.attack("thug")
	await tactics.advance()
	await tactics.attack("rifle")
	assert(s.bodies.size()==2 and not battle)
	await get_tree().create_timer(.85).timeout
	print("PASS: exploration, loot, gear, recruitment, gate, interiors, save, battle, corpses")
	get_tree().quit()

func squad_test():
	await get_tree().process_frame
	order("otto")
	while not route.is_empty(): walk(.35)
	recruit("otto")
	sneak()
	await release()
	for k in ["greg","finn"]:
		order(k)
		while not route.is_empty(): walk(.35)
		recruit(k)
	order("post")
	while not route.is_empty(): walk(.35)
	assert(battle and tactics.east and team.size()==4)
	await fight_trial()
	assert(not battle and s.flags.has("patrol") and s.bodies.size()==3)
	order("post")
	while not route.is_empty(): walk(.35)
	story.interact("post")
	sheet_button("保留原始纸带").pressed.emit()
	close()
	assert(s.flags.has("post"))
	await get_tree().create_timer(.9).timeout
	print("PASS: squad, tactical movement, skills, aim, victory, post")
	get_tree().quit()

func fight_trial():
	for n in range(40):
		if not battle: break
		var i=tactics.idx
		var m=s.member(i)
		if m.jam or not m.ammo: tactics.maneuver(3)
		var target=""
		var dst=tactics.pos(i)
		var best=INF
		for k in [2,0]:
			if k==2 and m.job==5: continue
			tactics.choose(k)
			for p in tactics.paths:
				for id in enemies:
					if not tactics.valid(p,points[id],tactics.spec()[1]): continue
					var cost=tactics.paths[p].size()+enemies[id]*.08
					if cost<best:
						best=cost
						target=id
						dst=p
			if target!="": break
		if dst!=tactics.pos(i): await tactics.move(dst)
		tactics.maneuver(2)
		assert(not healing)
		if target!="":
			tactics.rigged.assign([20,6])
			await tactics.attack(target)
			assert(not ammo_action)
		if battle: await tactics.advance()
		assert(not battle or turn<10)

func toggle_group():
	if busy or battle: return
	solo=not solo
	if not solo: lead=0
	goal=""
	route=[]
	marker.hide()
	refresh()

func pause_game():
	if not battle and not busy:
		paused=not paused
		refresh()

func formation():
	if not battle and not busy:
		column=not column
		refresh()

func track():
	fixed_camera=follow and not fixed_camera
	follow=not fixed_camera
	if follow: focus=team[lead].position
	refresh()

func update_vision():
	ui.shade.visible=stealth and not battle
	ui.task.add_theme_color_override("font_color",Color(Hud.JADE))
	if not is_instance_valid(eyes): return
	ui.clear(eyes)
	zones.clear()
	if not stealth or battle: return
	var guards=[]
	for id in points:
		if id in enemies or id in data.get("squad",{}) or (practice and id in data.get("patrol",{})): guards.append(points[id])
	for p in rules.watch(self,guards):
		zones[p]=true
		var mark=art.part(eyes,xyz(p)+Vector3.UP*.09,Vector3(.91,.016,.91),"b63b32","box",true)
		mark.transparency=.57
	show_intel()

func hidden_team():
	if not stealth: return false
	for a in team:
		if zones.has(tile(a.position)): return false
	return true

func show_intel():
	ui.shade.material.set_shader_parameter("eye",camera.unproject_position(team[lead].position)/get_viewport().get_visible_rect().size)
	var seen=[]
	for i in team.size():
		if zones.has(tile(team[i].position)): seen.append(s.display_name(i))
	ui.task.text="隐蔽   /   首轮命中 +2，开阀免检定" if seen.is_empty() else "暴露   /   "+"、".join(seen)+" 在视野内"
	ui.task.add_theme_color_override("font_color",Color(Hud.JADE if seen.is_empty() else "ff876b"))

func campaign_test():
	await get_tree().process_frame
	story.start(4,3)
	assert(s.member(0).cap==24)
	close()
	sneak()
	await story.interact("vent")
	assert(s.flags.gate=="duct")
	for k in RECRUITS: recruit(k)
	menu.change(2,"衬钢背心",2)
	close()
	assert(s.ac(2)==16)
	s.member(2).wear=55
	menu.repair()
	assert(s.member(2).wear==100)
	change_area("tent")
	story.encounter("workers")
	await fight_trial()
	assert(s.flags.get("camp")=="fight" and s.items.has("军用步枪"))
	assert(stage.Playing())
	stage.EndScene()
	change_area("exit")
	change_area("clinic")
	story.encounter("clinic")
	await fight_trial()
	assert(s.flags.clinic=="protect")
	change_area("exit")
	story.interact("post")
	sheet_button("保留原始纸带").pressed.emit()
	close()
	await travel_test("dock")
	assert(s.area=="dock")
	story.interact("bridge")
	sheet_button("检查亚瑟").pressed.emit()
	close()
	story.interact("bridge")
	assert(sheet_button("检查亚瑟")==null)
	sheet_button("迎战铁鸦").pressed.emit()
	assert(s.member(3).job==6 and enemies.size()==7)
	tactics.explode()
	await tactics.advance()
	await fight_trial()
	assert(s.flags.has("boss") and not battle)
	order("winch")
	while not route.is_empty(): walk(.35)
	assert(scenes.Active and not s.flags.has("ending"))
	sheet_button("放下吊桥").pressed.emit()
	assert(s.flags.has("ending"))
	close()
	change_area("exit")
	change_area("dock")
	assert(not actors.has("captain") and actors.has("dead_captain"))
	interact("dead_captain")
	assert(scenes.Active and sheet_button("查看物品")!=null)
	sheet_button("查看物品").pressed.emit()
	assert(ui.sheet.is_visible_in_tree() and not s.boxes.dead_captain.is_empty())
	close()
	print("PASS: creation, duct, gear, veterans, clinic, reinforcement, awakening, pipe, boss, ending, corpse persistence")
	await get_tree().create_timer(1.).timeout
	get_tree().quit()
func extra_checks():
	await get_tree().process_frame
	var old=rules.runtime.NewState()
	old.save_path="res://legacy.tmp"
	old.flags={"gate":"vent","pipe":true}
	old.items={"克朗":16}
	assert(old.write(old.save_path))
	s.save_path=old.save_path
	assert(s.read_save(s.save_path) and s.flags.camp=="cut" and s.member(0).ammo==6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old.save_path))
	story.start(0,1)
	close()
	recruit("otto")
	order("valve")
	while not route.is_empty(): walk(.33)
	start_fight()
	tactics.rigged.assign([1])
	await tactics.attack("thug")
	assert(s.member(0).jam and not ammo_action)
	tactics.maneuver(3)
	assert(not s.member(0).jam and not healing and not ammo_action)
	await tactics.advance()
	s.hp[0]=0
	target_heal()
	menu.pick(0)
	assert(s.hp[0]==15 and not healing)
	tactics.defeat()
	assert(s.member(0).job==1)
	var check_label=RichTextLabel.new()
	ui.sheet.add_child(check_label)
	record("义体维修记录","物品")
	menu.filter_records("维修",check_label,"物品")
	assert(check_label.text.contains("义体维修记录"))
	journal()
	close()
	order("box")
	while not route.is_empty(): walk(.33)
	sheet_button("查看物品").pressed.emit()
	menu.transfer("box","凝血血清",true,false)
	assert(s.boxes.box["凝血血清"]==1)
	menu.transfer("box","凝血血清",false,true)
	assert(not s.items.has("凝血血清"))
	close()
	change_area("tent")
	await story.camp("leave")
	assert(actors.has("rust1"))
	close()
	story.encounter("rust")
	assert(enemies.size()==3)
	await fight_trial()
	assert(s.flags.camp=="rust" and stage.Playing())
	stage.EndScene()
	print("PASS: legacy, jam, reload, rescue, journal search, transfer, rust")
	await get_tree().create_timer(1.).timeout
	get_tree().quit()

func stability_check():
	await get_tree().create_timer(.5).timeout
	await RenderingServer.frame_post_draw
	var before=camera.global_transform
	var frames=0
	var start=team[0].position
	var screen=get_viewport().get_texture().get_image()
	var area=Rect2i(Vector2i(Vector2(screen.get_size())*Vector2(.32,.34)),Vector2i(40,36))
	var initial=screen.get_region(area)
	move(Vector2i(6,8))
	while not route.is_empty():
		await RenderingServer.frame_post_draw
		assert(camera.global_transform==before)
		frames+=1
	var after=get_viewport().get_texture().get_image().get_region(area)
	print("STABLE frames=",frames," distance=",team[0].position.distance_to(start)," unchanged=",initial.get_data()==after.get_data())
	get_tree().quit()
func board_checks():
	await get_tree().process_frame
	assert(team.size()==4 and battle)
	for big in [false,true]:
		if ui.large!=big: ui.toggle_scale()
		for panel in 3:
			tactics.switch_tab(panel)
			for frame in 4: await get_tree().process_frame
			var bounds=ui.root.get_rect()
			for bar in [ui.actions,ui.tools,ui.finish,ui.roster,ui.book,ui.ribbon]:
				assert(bounds.encloses(bar.get_global_rect()))
			assert(not ui.roster.get_parent().get_global_rect().intersects(ui.dock.get_parent().get_parent().get_global_rect()))
			assert(not ui.actions.get_global_rect().intersects(ui.finish.get_global_rect()))
			assert(not ui.book.get_global_rect().intersects(ui.dock.get_global_rect()))
	ui.toggle_scale()
	tactics.switch_tab(0)
	var distinct={}
	for actor in team:
		assert(not distinct.has(tile(actor.position)))
		distinct[tile(actor.position)]=true
	team[0].position=xyz(Vector2i(22,7))
	team[1].position=xyz(Vector2i(23,7))
	team[2].position=xyz(Vector2i(22,8))
	team[3].position=xyz(Vector2i(23,8))
	refresh()
	for p in tactics.paths:
		assert(tactics.canvas.cells.has(p))
		if p!=tactics.pos(0): assert(not p in tactics.occupied())
	var to=Vector2i(21,6)
	tactics.hover(to)
	assert(tactics.canvas.previous.size()==2)
	assert(tactics.canvas.cells[to].material_override==tactics.canvas.materials[7])
	for setting in 6:
		pitch=BATTLE_PITCH if setting<3 else OVERHEAD_PITCH
		var zoom=[8.,11.,16.][setting%3]
		camera.size=zoom
		for step in 16:
			yaw=step*TAU/16.
			await get_tree().process_frame
			var boxes=[]
			var unit_px=get_viewport().get_visible_rect().size.y/camera.size
			for actor in team:
				assert(is_equal_approx(actor.sprite.pixel_size,.022))
				var foot=actor.screen_foot(camera,unit_px)
				var size=actor.screen_height()*unit_px
				# The head and upper torso must remain separately readable.
				var rect=Rect2(foot-Vector2(.19,1.)*size,Vector2(.38,.43)*size)
				for other in boxes: assert(not other.intersects(rect))
				boxes.append(rect)
			for id in enemies:
				var pt=camera.unproject_position(actors[id].position)
				assert(tactics.canvas.target_at(self,pt,points[id])==id)
	print("PASS: 96 camera settings, both UI sizes, fixed scale and adjacent upper bodies, route preview, target picking")
	get_tree().quit()

func sheet_button(token,parent=null):
	if parent==null: parent=scenes if scenes.Active else profiles if profiles.visible else ui.sheet
	for b in parent.find_children("*","Button",true,false):
		if token in b.text and not b.disabled: return b
	return null

func controls_test():
	await get_tree().process_frame
	var old=focus
	for angle in [0.,.75,PI/2.,PI]:
		yaw=angle
		for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2(1,1)]:
			focus=Vector3(9,0,7)
			var point=focus
			update_camera()
			var before=camera.unproject_position(point)
			pan_camera(axis,.06)
			update_camera()
			var diff=before-camera.unproject_position(point)
			assert(diff.normalized().dot(axis.normalized())>.999 and not follow)
	focus=old
	yaw=.56
	follow=true
	assert(ui.navigation.visible)
	menu.loot("box")
	assert(ui.close_button.is_visible_in_tree())
	ui.close_button.pressed.emit()
	assert(not ui.modal.visible)
	s.member(0).ammo=2
	bag()
	profiles.find_child("Gear0",true,false).pressed.emit()
	sheet_button("装备到").pressed.emit()
	assert(s.gun=="短管气步枪" and s.items.has("铆钉手枪") and s.member(0).ammo==4)
	profiles.find_child("Gear0",true,false).pressed.emit()
	sheet_button("装备到").pressed.emit()
	assert(s.gun=="铆钉手枪" and s.member(0).ammo==2)
	profiles.find_child("Gear1",true,false).pressed.emit()
	sheet_button("装备到").pressed.emit()
	assert(s.member(0).gear[1]=="铆钉斧" and s.items.has("链锯剑"))
	sheet_button("关闭").pressed.emit()
	order("valve")
	while not route.is_empty(): walk(.33)
	start_fight()
	assert(not ui.navigation.visible and ui.resources.visible)
	hurt("thug",4)
	var life=tags.thug.get_node("Life")
	assert(life.value==14 and life.max_value==18)
	bag()
	profiles.find_child("Gear0",true,false).pressed.emit()
	sheet_button("换装消耗").pressed.emit()
	assert(not healing and ammo_action and s.gun=="短管气步枪")
	assert(sheet_button("换装消耗")==null)
	close()
	tactics.maneuver(0)
	assert(not ammo_action and not healing and steps>=7)
	await get_tree().create_timer(.85).timeout
	print("PASS: camera directions, inventory buttons, ammo persistence, melee, combat costs, health bars")
	get_tree().quit()

func shot(name):
	if "--capture" not in OS.get_cmdline_user_args(): return
	await get_tree().create_timer(1.1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://"+name+".png")

func profile_test():
	await get_tree().process_frame
	story.start(4,3)
	sheet_button("谁签的命令").pressed.emit()
	assert(s.flags["heard.arthur"].contains("差分机"))
	sheet_button("那就让它").pressed.emit()
	s.member(0).erase("id")
	s.setup()
	assert(s.member(0).id=="hero")
	profile()
	assert("清算所" in profiles.Biography and "我从战场" not in profiles.Biography)
	assert(profiles.visible and not ui.sheet.is_visible_in_tree())
	var sign=sheet_button("主角  ·  署名",profiles)
	sign.pressed.emit()
	var input=profiles.find_child("Signature",true,false)
	input.text_submitted.emit("伊芙琳")
	assert(s.display_name(0)=="伊芙琳" and s.party[0]=="主角")
	var file="res://.godot/signature-%d.tmp"%OS.get_process_id()
	assert(s.write(file))
	var restored=rules.runtime.NewState()
	assert(restored.read_save(file) and restored.display_name(0)=="伊芙琳")
	assert(restored.member(0).id=="hero" and restored.flags["heard.arthur"].contains("差分机"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	close()
	for id in ["finn","greg","otto"]: recruit(id)
	await get_tree().process_frame
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_RIGHT
	click.pressed=true
	ui.roster.get_child(2).get_child(0).gui_input.emit(click)
	assert(profiles.Subject=="finn" and "雾生者" not in profiles.Biography)
	assert(lead==0)
	await shot("profile")
	profiles.Cycle(1)
	assert(profiles.Subject=="greg")
	profiles.Equipment()
	assert(profiles.visible and profiles.Subject=="greg" and profiles.find_child("Gear1",true,false)!=null)
	close()
	s.flags["met.memorial"]=true
	profile(5)
	assert(profiles.DisplayName=="北井四十七号" and "埃利斯" not in profiles.Biography)
	s.flags["rivet.name"]="returned"
	profile(5)
	assert(profiles.DisplayName=="埃利斯")
	s.flags.camp="fight"
	s.flags.clinic="protect"
	s.flags.death=true
	s.member(1).job=6
	ui.toggle_scale()
	for i in 10:
		profile(i)
		for frame in 4: await get_tree().process_frame
		assert(ui.root.get_rect().encloses(profiles.get_child(0).get_global_rect()))
		if i==1:
			assert("雾生者" in profiles.Biography)
			await shot("finn_page")
		if i==9: await shot("contact_page")
	close()
	tactics.begin()
	ammo_action=false
	steps=2
	refresh()
	profile()
	assert(profiles.Subject=="hero")
	await shot("character_battle")
	close()
	assert(battle and not ammo_action and steps==2 and not ui.modal.visible)
	print("PASS: profiles - identity, order, biography, contacts, gear, layout, combat")
	get_tree().quit()

func night_test():
	await get_tree().process_frame
	print(rules.runtime.AuditContent())
	var path="res://.godot/night-%d.tmp"%OS.get_process_id()
	s.flags.gate="vent"
	for k in RECRUITS: recruit(k)
	change_area("tent")
	story.encounter("workers")
	await fight_trial()
	assert(stage.Playing() and busy and not ui.root.visible)
	assert(s.items.get("军用步枪",0)==1)
	assert(not s.flags.has("learned.miner"))
	for i in 4: stage.Advance()
	assert(s.flags.has("learned.miner") and s.flags.has("heard.greg"))
	await shot("barracks")
	stage.SelectAnswer(0)
	assert(not busy and ui.root.visible and s.flags.get("rivet.name")=="carrying")
	assert(s.write(path))
	assert(s.write(path))
	assert(FileAccess.file_exists(path+".bak"))
	var bad=FileAccess.open(path,FileAccess.WRITE)
	bad.store_8(0)
	bad.close()
	s=rules.runtime.NewState()
	assert(s.read_save(path) and s.recovered and s.flags["rivet.name"]=="carrying")
	build()
	assert(not actors.has("w1") and actors.has("dead_w1"))
	change_area("exit")
	change_area("clinic")
	await shot("clinic")
	order("memorial")
	while not route.is_empty(): walk(.45)
	assert(busy and stage.Playing())
	stage.Advance()
	stage.Advance()
	await shot("memorial")
	var before=s.flags.rep[1]
	stage.SelectAnswer(0)
	assert(not busy and s.flags["rivet.name"]=="returned" and s.flags.rep[1]==before+1)
	assert(s.write(path))
	s=rules.runtime.NewState()
	assert(s.read_save(path) and not s.recovered)
	build()
	assert("埃利斯" in tags.memorial.text)
	profile(2)
	assert("点了一下头" in profiles.Biography and "尖哨" in profiles.Biography)
	profile(9)
	assert(profiles.DisplayName=="埃利斯" and "爸爸" in profiles.Biography)
	close()
	interact("memorial")
	stage.Advance()
	await shot("named")
	stage.EndScene()
	assert(rules.runtime.Resolve("rivet.memorial",0,s.flags,s.party)=="")
	assert(s.flags.rep[1]==before+1 and s.items.get("军用步枪",0)==1)
	assert("埃利斯" in rules.runtime.Journal(s.flags,s.party,"夜班"))
	journal()
	await shot("quests")
	close()
	change_area("exit")
	change_area("tent")
	interact("veteran")
	assert(not busy and s.items["军用步枪"]==1)
	close()
	var f={"camp":"fight","rep":[0,0,0]}
	rules.runtime.Resolve("rivet.victory",1,f,s.party)
	assert(f.get("rivet.name")=="refused")
	assert(rules.runtime.Resolve("rivet.victory",0,f,s.party)=="")
	assert(rules.runtime.Resolve("rivet.memorial",0,f,s.party)=="")
	var absent={"rivet.name":"carrying","rep":[0,0,0]}
	var result=rules.runtime.Resolve("rivet.memorial",0,absent,["主角","小芬恩"])
	assert(absent["rivet.name"]=="returned" and absent.rep[1]==0)
	assert("格雷戈" not in result and not absent.has("witness.rivet.memorial.returned"))
	for file in [path,path+".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PASS: campaign graph, veteran dialogue, memorial, choices, backup recovery, reward idempotence")
	get_tree().quit()

func longsave_test():
	await get_tree().process_frame
	var file="res://.godot/long-%d.tmp"%OS.get_process_id()
	for i in 50000:
		s.history.append("换班记录 %d · 回收队经过闸门"%i)
		s.flags.types.append("探索")
	for i in 5000: s.flags["test."+str(i)]=i
	var before=Time.get_ticks_msec()
	assert(s.write(file))
	var written=Time.get_ticks_msec()
	s=rules.runtime.NewState()
	assert(s.read_save(file))
	var loaded=Time.get_ticks_msec()
	assert(s.flags["test.4999"]==4999 and s.history.size()==50001)
	var entry=s.JournalPage("全部","",100)
	assert(entry.older and "换班记录 49899 " in entry.text and not "换班记录 49900 " in entry.text)
	assert("换班记录 0 " in s.JournalPage("探索","换班记录 0 ",0).text)
	var snapshot=s.Checkpoint()
	assert(not snapshot.has("history") and not snapshot.flags.has("types"))
	s.history.append("战斗")
	s.flags.types.append("战斗")
	s.hp[0]=0
	s.flags["test.4999"]=0
	s.Restore(snapshot)
	assert(s.hp[0]>0 and s.history.size()==s.flags.types.size() and s.history.size()==50001 and s.flags["test.4999"]==4999)
	build()
	await get_tree().process_frame
	assert(ui.history_start>49000 and ui.history.text.contains("换班记录 49999 "))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PASS: 50001 records / 5000 flags / checkpoint / paging / write %d ms, load %d ms"%[written-before,loaded-written])
	get_tree().quit()

func slots_test():
	await get_tree().process_frame
	assert(not ui.actions.get_children().any(func(b):return "破门" in b.text))
	var base="res://.godot/slots-%d"%OS.get_process_id()
	s.save_path=base+".save"
	s.flags["hero.name"]="伊芙琳"
	assert(s.write(s.save_path))
	recruit("otto")
	save_game()
	assert(saves.visible and not ui.sheet.is_visible_in_tree())
	saves.find_child("Slot2",true,false).pressed.emit()
	sheet_button("保存到此处",saves).pressed.emit()
	assert(FileAccess.file_exists(base+".slot02.save"))
	saves.CloseBrowser()
	open_gate("vent")
	change_area("clinic")
	save_game()
	saves.SelectSlot(1)
	saves.ApplySelection()
	assert(not FileAccess.file_exists(base+".slot02.save.bak"))
	sheet_button("确认覆盖",saves).pressed.emit()
	assert(FileAccess.file_exists(base+".slot02.save.bak"))
	saves.SelectSlot(8)
	saves.ApplySelection()
	ui.toggle_scale()
	for i in 4: await get_tree().process_frame
	assert(ui.root.get_rect().encloses(saves.get_child(0).get_global_rect()))
	await shot("save_slots")
	saves.CloseBrowser()
	load_game()
	saves.SelectSlot(0)
	saves.ApplySelection()
	assert(s.area=="clinic" and s.party.size()==2)
	saves.ApplySelection()
	assert(s.party.size()==1 and s.area=="street" and not saves.visible)
	story.title()
	sheet_button("读取存档").pressed.emit()
	assert(creating and saves.visible)
	saves.CloseBrowser()
	assert(creating and ui.sheet.is_visible_in_tree())
	var broken=FileAccess.open(base+".slot02.save",FileAccess.WRITE)
	broken.store_8(0)
	broken.close()
	load_game()
	saves.SelectSlot(1)
	saves.ApplySelection()
	assert(not creating and s.recovered and s.area=="street" and s.party.size()==2)
	for suffix in [".save",".slot02.save",".slot02.save.bak",".slot09.save"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(base+suffix))
	pause_game()
	assert(paused and ui.pause_filter.visible)
	await shot("pause_gray")
	pause_game()
	assert(not paused and not ui.pause_filter.visible)
	follow=false
	focus=actors.arthur.position
	update_camera()
	var start=camera.global_transform
	var zoom=camera.size
	interact("arthur")
	for i in 24: await get_tree().process_frame
	assert(start.is_equal_approx(camera.global_transform) and camera.size==zoom)
	close()
	focus=Vector3(22,0,8)
	update_camera()
	interact("arthur")
	for i in 64: await get_tree().process_frame
	var pt=camera.unproject_position(actors.arthur.position)
	assert(pt.x>0 and pt.x<ui.root.size.x and pt.y>0 and pt.y<ui.root.size.y-200)
	assert(camera.size==zoom and start.basis.is_equal_approx(camera.global_basis))
	await shot("talk_framing")
	close()
	print("PASS: nine slots, overwrite, legacy, separate load, title, backup, pause and camera bounds")
	get_tree().quit()

func guide_test():
	await get_tree().process_frame
	assert(battle and tactics.idx==0)
	var src=tactics.pos(0)
	var budget=steps
	var ammo=s.member(0).ammo
	var dst=Vector2i(23,4)
	assert(tactics.paths.has(dst))
	var cost=tactics.paths[dst].size()
	await tactics.plan_move(dst)
	assert(tactics.destination==dst and ui.guide.Steps==cost and steps==budget and tactics.pos(0)==src)
	tactics.hover(Vector2i(22,6))
	assert(tactics.destination==dst and ui.guide.Steps==cost)
	await shot("route_confirm")
	var key=InputEventKey.new()
	key.keycode=KEY_ESCAPE
	key.pressed=true
	_unhandled_input(key)
	assert(not tactics.pending() and steps==budget and tactics.pos(0)==src)
	order("iron")
	assert(not tactics.pending() and ui.guide.Status.contains("遮挡") and ammo_action)
	await shot("blocked_aim")
	var far=ui.guide.AimAt(team[0],actors.hound,src,points.hound,1.,"追债打手","",false)
	assert(far.contains("超") and not tactics.valid(src,points.hound,1.))
	await tactics.plan_move(dst)
	await tactics.plan_move(dst)
	assert(tactics.pos(0)==dst and steps==budget-cost and not tactics.pending())
	tags.sniper.pressed.emit()
	assert(tactics.aim_id=="sniper" and ui.guide.Status=="可以射击" and s.member(0).ammo==ammo and ammo_action)
	await shot("gun_aim")
	tactics.cancel_preview()
	assert(steps==budget-cost and s.member(0).ammo==ammo and ammo_action)
	tactics.rigged.assign([15,3])
	order("sniper")
	sheet_button("确认射击",ui.navigation).pressed.emit()
	while busy: await get_tree().process_frame
	assert(not ammo_action and s.member(0).ammo==ammo-1 and not tactics.pending())
	assert(s.history.any(func(line):return "→ 铁鸦步枪手" in line))
	print("PASS: preview, cancellation, movement cost, blocked line, range, target lock, ammo and report")
	get_tree().quit()
