extends Node
var kind="entry"
var surprise=false
var aim=false
var skill_page=0
var panel=0
var veterans={}
var rigged=[]
func roll(d): return rigged.pop_front() if rigged.size() else int(g.rules.ask("roll "+str(d)))
func preset(i): return rigged[i] if rigged.size()>i else 0
func consume(count):
	for i in min(count,rigged.size()): rigged.pop_front()
var g
var idx=0
var mode=0
var used={}
var stunned={}
var defended={}
var layer
var paths={}
var phase=false
var east=false
var canvas=preload("res://board_view.gd").new()
var snapshot
var destination=null
var aim_id=""
const NONE=Vector2i(-1,-1)

func ready_for_input():
	return g.battle and not g.busy and not phase and not g.ui.modal.visible

func pos(i):
	return g.tile(g.team[i].position)

func begin(second=false,stage="entry"):
	if g.battle: return
	g.ui.modal.hide()
	g.route=[]
	g.goal=""
	g.marker.hide()
	east=second
	surprise=g.hidden_team()
	g.paused=false
	g.solo=false
	g.lead=0
	g.treat=false
	kind="east" if second else stage
	veterans.clear()
	if stage=="workers":
		for id in g.story.VETS: veterans[id]=18
	if stage!="entry":
		for id in g.data.squad: g.enemies[id]=g.data.squad[id][3]
	elif second:
		for id in g.data.patrol:
			g.enemies[id]={"iron":30,"sniper":22,"hound":19}[id]
	else:
		g.grid.set_point_solid(Vector2i(10,7),false)
		g.art.gate.hide()
	snapshot=g.s.Checkpoint()
	g.battle=true
	g.stealth=false
	phase=false
	g.turn=1
	used.clear()
	stunned.clear()
	defended.clear()
	var arranged=g.rules.decode(g.rules.ask("formation %d %s %s"%[g.rules.key(g.s.pos),g.rules.pack(g.rules.solids(g)),g.rules.pack(occupied())]))
	for i in g.team.size(): g.team[i].position=g.xyz(arranged[i])
	g.pitch=g.BATTLE_PITCH

	g.record("首轮潜袭命中 +2" if surprise else "交战开始，点击目标预览，再点一次或按 Enter 确认。")
	select(0)

func select(i):
	skill_page=0
	idx=i
	mode=0
	panel=0
	g.treat=false
	aim=false
	g.steps=int(g.rules.ask("movement %d %d %d"%[g.s.stat(i,7),unit().wear,roll(20) if unit().wear<30 else 20]))
	g.ammo_action=true
	g.healing=true
	g.follow=true
	g.record("第 %d 轮  ·  %s 行动"%[g.turn,g.s.display_name(i)])
	g.refresh()

func unit():
	return g.s.member(idx)

func slot():
	if mode!=2: return mode
	return 1 if unit().job in [0,2,4] else 0

func magic():
	return mode==2 and unit().job in [3,6]

func weapon():
	return g.s.KIT[unit().gear[slot()]]

func spec():
	var name=g.s.SKILLS[unit().job] if mode==2 else unit().gear[mode]
	return [name,10 if magic() else weapon()[1],(13 if magic() else weapon()[2]+weapon()[3])+(5 if mode==2 else 0)]

func valid(p,q,r):
	return g.rules.ask("sight %d %d %s"%[g.rules.key(p),g.rules.key(q),r])=="1"

func occupied():
	var taken=[]
	for i in g.team.size(): taken.append(pos(i))
	return taken

func erase_layer():
	cancel_preview(false)
	if is_instance_valid(layer):
		layer.hide()
		layer.queue_free()
	layer=null
	canvas.previous=[]
	canvas.cells.clear()
	paths.clear()

func paint():
	erase_layer()
	layer=g.art.group(Vector3.ZERO)
	if ready_for_input(): paths=g.rules.reachable(g,pos(idx),g.steps,occupied())
	canvas.paint(self,layer)

func pending():
	return destination!=null or aim_id!=""

func cancel_preview(reset_hint=true):
	destination=null
	aim_id=""
	g.ui.guide.ResetGuide()
	if g.battle:
		g.ui.navigation.hide()
		if reset_hint:
			canvas.trace(self,NONE)
			g.ui.task.text=hint()

func confirm_controls(text):
	var row=g.ui.navigation
	g.ui.clear(row)
	g.ui.button(row,text+"   Enter",confirm)
	g.ui.button(row,"取消   Esc",cancel_preview)
	row.show()

func hover(tile,id=""):
	if not ready_for_input() or not is_instance_valid(layer) or pending(): return
	if id in g.enemies and g.ammo_action:
		target_preview(id,false)
		return
	canvas.trace(self,tile)
	if paths.has(tile) and tile!=pos(idx):
		g.ui.guide.Route(pos(idx),paths[tile],false)
		g.ui.task.text="移动 %d 格   /   剩余 %d   ·   点击规划"%[paths[tile].size(),g.steps-paths[tile].size()]
	else:
		g.ui.guide.ResetGuide()
		g.ui.task.text=hint()

func hover_tag(id):
	if id in g.enemies: hover(NONE,id)

func plan_move(tile):
	if not ready_for_input(): return
	if destination==tile and aim_id=="": return await confirm()
	cancel_preview()
	if not paths.has(tile) or tile==pos(idx):
		g.ui.task.text="该处不可达，请选择青色空格。"
		return
	destination=tile
	canvas.trace(self,tile)
	g.ui.guide.Route(pos(idx),paths[tile],true)
	g.ui.task.text="移动 %d 格，剩余 %d 格  ·  再点终点确认"%[paths[tile].size(),g.steps-paths[tile].size()]
	confirm_controls("确认移动")

func approach(q):
	var dst=null
	var best=100
	for p in paths:
		if paths[p].size()<best and valid(p,q,1.5):
			best=paths[p].size()
			dst=p
	return dst

func target_preview(id,lock):
	var q=g.points[id]
	var name=g.data.enemies[id][0]
	canvas.trace(self,NONE)
	if slot()==1:
		var dst=approach(q)
		if dst==null:
			g.ui.guide.ResetGuide()
			g.ui.task.text=name+"  ·  本回合无法接近"
			return false
		canvas.trace(self,dst)
		g.ui.guide.Route(pos(idx),paths[dst],lock)
		g.ui.task.text="%s   ·   接近 %d 格并近战"%[name,paths[dst].size()]
		return true
	var reason=""
	if not magic():
		if unit().jam: reason="武器卡壳"
		elif unit().ammo<=0: reason="弹匣已空"
	var status=g.ui.guide.AimAt(g.team[idx],g.actors[id],pos(idx),q,spec()[1],name,reason,lock)
	g.ui.task.text=name+"   ·   "+status+("   ·   再点确认" if lock and status=="可以射击" else "")
	return reason=="" and valid(pos(idx),q,spec()[1])

func plan_attack(id):
	if not ready_for_input() or id not in g.enemies: return
	if aim_id==id: return await confirm()
	cancel_preview()
	if not g.ammo_action:
		g.ui.task.text="行动已用完，无法攻击。"
		return
	if not target_preview(id,true): return
	aim_id=id
	confirm_controls("确认近战" if slot()==1 else "确认施放" if magic() else "确认射击")

func confirm():
	if not ready_for_input() or not pending(): return
	var target=aim_id
	var dest=destination
	cancel_preview()
	if target!="":
		if target in g.enemies: await attack(target)
	elif paths.has(dest):
		await move(dest)

func hint():
	if phase: return "敌方行动中"
	if not g.ammo_action: return "行动已用尽   /   可移动或交棒"
	var w=spec()
	return "%s    射程 %s    最高伤害 %d"%w

func action_button(parent,label,callback,reason="",detail="",on=false,command="attack"):
	var b=g.ui.button(parent,label,callback,reason!="")
	b.tooltip_text=reason if reason!="" else detail
	if parent==g.ui.actions and label.length()>2:
		var price=g.rules.costs[command]
		var quick=price=="Bonus"
		var col="707784" if reason else g.ui.BONUS if quick else g.ui.ACTION
		b.text=label+"\n"+("● 附赠" if quick else "◆ 行动")
		if price=="Free":
			b.text=label+"\n查看免费"
			col=g.ui.JADE
		b.add_theme_font_size_override("font_size",19)
		b.add_theme_color_override("font_color",Color(col))
		b.icon=g.ui.glyph(label,col)
		b.add_theme_constant_override("h_separation",9)
	if parent==g.ui.tools:
		b.add_theme_stylebox_override("normal",g.ui.style("23504f","79d7c7") if on else g.ui.style("12232f","38505a"))
	elif on and not reason: b.add_theme_stylebox_override("normal",g.ui.style("1e483c",g.ui.ACTION))
	return b

func draw_ui():
	var ui=g.ui
	ui.title.text={"entry":"街门遭遇","east":"邮管伏击","clinic":"医馆夺尸","rust":"锈骸复苏","workers":"保卫工棚","boss":"煤码头决战"}[kind]
	ui.task.text=hint()
	var lock=g.busy or phase
	var off="正在执行动作" if lock else "行动已用尽" if not g.ammo_action else ""
	var quick="正在执行动作" if lock else "附赠动作已用尽" if not g.healing else ""
	var m=unit()
	var jam="武器卡壳，请排障" if m.jam else "弹匣已空，请装填" if not m.ammo else ""
	ui.clear(ui.resources)
	ui.label(ui.resources,"第 %02d 轮   /   %s"%[g.turn,"敌方" if phase else g.s.display_name(idx)],22,ui.GOLD)
	ui.points(ui.resources,g.ammo_action,g.healing,g.steps)
	ui.badge(ui.resources,"弹药 %d/%d"%[m.ammo,g.s.KIT[m.gear[0]][4]],ui.AMMO,m.ammo and not m.jam)
	ui.label(ui.resources,"护甲 %d"%(g.s.ac(idx)+(3 if idx in defended else 0)),19)
	var state=jam if jam else "潜袭 +2" if surprise and g.turn==1 else "瞄准 +3" if aim else ""
	if state: ui.label(ui.resources,state,18,"ff926c" if jam else ui.JADE)
	for p in 3:
		action_button(ui.tools,["武器与战技","战术动作","物品与装备"][p],switch_tab.bind(p),"正在行动" if lock else "","",panel==p)
	ui.finish.disabled=lock
	if kind=="boss" and not g.s.flags.has("exploded"): action_button(ui.tools,"◆ 引爆管线",explode,off,"范围 4 格，伤害 14")
	if panel==0:
		for k in 3:
			var is_gun=k==0 or k==2 and m.job in [1,7]
			var name=m.gear[k] if k<2 else g.s.SKILLS[m.job]
			var detail=g.s.describe(name) if k<2 else ["重击 +5","射击 +5","扳手 +5","以太溅射","重锤 +5","治疗最虚弱队友 15","溅射，有反噬风险","射击 +5"][m.job]
			action_button(ui.actions,str(k+1)+"  "+name,choose.bind(k),off if off else jam if is_gun else "",detail,mode==k,"skill" if k==2 else "attack")
		action_button(ui.actions,"排障 R" if m.jam else "装填 R",maneuver.bind(3),quick if quick else "弹匣已满" if not m.jam and m.ammo==g.s.KIT[m.gear[0]][4] else "","附赠动作",false,"reload")
	if panel==1:
		var choices=[[g.s.SKILLS[m.job],choose.bind(2),off if off else jam if m.job in [1,7] else "","职业战技","skill"],["7 疾行  +5 移动",maneuver.bind(0),off,"行动","sprint"],["8 防守  +3 护甲",maneuver.bind(1),off,"行动","guard"],["9 瞄准  +3 命中",maneuver.bind(2),quick,"附赠动作","aim"]]
		var pages=ceili(choices.size()/6.)
		for action in choices.slice(skill_page*6,skill_page*6+6):
			action_button(ui.actions,action[0],action[1],action[2],action[3],false,action[4])
		if pages>1: action_button(ui.tools,"%d / %d  ›"%[skill_page+1,pages],next_page.bind(pages))
	if panel==2:
		action_button(ui.actions,"背包与换装  I",g.bag,"行动中" if lock else "","",false,"inspect")
		action_button(ui.actions,"排障 R" if m.jam else "装填 R",maneuver.bind(3),quick if quick else "弹匣已满" if not m.jam and m.ammo==g.s.KIT[m.gear[0]][4] else "","附赠动作",false,"reload")
	if panel!=1: action_button(ui.actions,"血清 × %d"%g.s.items.get("凝血血清",0),g.target_heal,quick if quick else "无血清" if not g.s.items.has("凝血血清") else "","附赠动作，点击队员头像",false,"serum")
	paint()
	for id in g.enemies:
		var status="眩晕" if id in stunned else "可攻击" if g.ammo_action and valid(pos(idx),g.points[id],spec()[1]) else ("过远" if pos(idx).distance_to(g.points[id])>spec()[1] else "遮挡") if g.ammo_action else ""
		if slot()==0 and not magic() and jam: status="待装填"
		g.tags[id].text=g.data.enemies[id][0]+"  "+str(g.enemies[id])
		g.tags[id].add_theme_color_override("font_color",Color("ffdbc0" if status=="可攻击" else "eba79c"))
		g.tags[id].disabled=lock
		g.tags[id].tooltip_text="护甲 %d    ·    %s"%[15 if id.begins_with("heavy") or id=="iron" else 12,status]

func next_page(count):
	skill_page=(skill_page+1)%count
	g.refresh()

func switch_tab(p):
	panel=p
	g.refresh()

func maneuver(k):
	if not ready_for_input(): return
	var m=unit()
	var answer=g.rules.ask("maneuver %d %d %d %d %d %d %d %d %d"%[k,int(g.ammo_action),int(g.healing),g.steps,m.ammo,g.s.KIT[m.gear[0]][4],int(m.jam),int(idx in defended),int(aim)])
	if answer=="-": return
	var fields=answer.split(",")
	g.ammo_action=fields[0]=="1"
	g.healing=fields[1]=="1"
	g.steps=int(fields[2])
	m.ammo=int(fields[3])
	m.jam=fields[4]=="1"
	if fields[5]=="1": defended[idx]=true
	aim=fields[6]=="1"
	if k==3: g.audio.cue("metal")
	g.treat=false
	g.record(g.s.display_name(idx)+" · "+["疾行","防守架势","屏息瞄准","装填排障"][k])
	g.refresh()

func choose(k):
	if not ready_for_input() or not g.ammo_action: return
	g.treat=false
	mode=k
	panel=0
	if k==2 and unit().job==5:
		var result=g.rules.heal(g.s,-1)
		var target=result[0]
		if not result[2]: return g.record("全队生命已满。")
		g.spend("skill")
		g.s.hp[target]=result[1]
		g.team[target].resting=false
		pop(g.team[target],"+"+str(result[2]),"8affd4")
		burst(pos(target))
		g.record("凝血祷仪治愈 "+g.s.display_name(target))
		mode=0
	g.refresh()

func move(p):
	if not ready_for_input(): return
	if not p in paths: return g.record("选一个青色标记的空格。")
	var path=paths[p]
	g.steps-=path.size()
	g.busy=true
	g.refresh()
	for q in path:
		await create_tween().tween_property(g.team[idx],"position",g.xyz(q),.16).finished
	g.s.pos=pos(0)
	g.busy=false
	g.refresh()

func pop(a,msg,col="ffb373"):
	var l=g.ui.label(g.ui.root,msg,26,col)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size",6)
	l.add_theme_color_override("font_outline_color",Color("140e1d"))
	l.position=g.camera.unproject_position(a.position+Vector3.UP*1.6)-Vector2(18,16)
	var t=create_tween()
	t.tween_property(l,"position:y",l.position.y-75,.72)
	t.parallel().tween_property(l,"modulate:a",0.,.42).set_delay(.37)
	t.tween_callback(l.queue_free)

func attack(id):
	if not ready_for_input() or not g.ammo_action or id not in g.enemies: return
	var m=unit()
	var skill=mode==2
	var spell=magic()
	var gun=not spell and slot()==0
	var w=weapon()
	var q=g.points[id]
	if gun and (m.jam or m.ammo<=0): return g.record("请按 R 装填排障。")
	if slot()==1 and pos(idx).distance_to(q)>1.5:
		var dst=approach(q)
		if dst!=null: await move(dst)
	if not valid(pos(idx),q,spec()[1]): return g.record("距离不足或管道遮挡。")
	g.busy=true
	g.spend("skill" if skill else "attack")
	g.treat=false
	if gun: m.ammo-=1
	var result=g.rules.numbers("strike %d %d %d %d %d %d %d %d %d %d %d %d"%[int(skill),int(spell),int(gun),int(surprise and g.turn==1),w[5],g.s.KIT[m.gear[3]][5],int(aim),int(id.begins_with("heavy") or id=="iron"),w[2],w[3],preset(0),preset(1)])
	var n=result[0]
	var mod=result[1]
	var armor=result[2]
	var hit=result[3]!=0
	consume(2 if hit else 1)
	var desc=g.s.display_name(idx)+" · "+spec()[0]+" → "+g.data.enemies[id][0]+"   d20(%d) + %d / AC %d"%[n,mod,armor]
	g.refresh()
	if result[5]:
		m.jam=true
		g.record(desc+"  卡壳")
		pop(g.team[idx],"卡壳")
	else:
		if skill: burst(q)
		if spell:
			g.audio.cue("metal",-5.,.65)
			await get_tree().create_timer(.3).timeout
		else: await g.shoot(g.team[idx],g.actors[id],not gun,hit)
		if not hit:
			pop(g.actors[id],"未命中")
			g.record(desc+"  未命中")
		else:
			var dmg=result[4]
			g.record(desc+("  暴击" if n==20 else "  命中"))
			pop(g.actors[id],"−"+str(dmg))
			g.hurt(id,dmg)
			if skill and (m.id=="greg" or idx==0 and g.s.flags.origin==0): m.wear=max(0,m.wear-12)
			if spell:
				g.story.consequence("spell")
				for k in g.enemies.keys():
					if k!=id and g.points[k].distance_to(q)<2.5:
						burst(g.points[k])
						g.hurt(k,6)
				if m.job==6 and not g.story.check("以太过载",4,10):
					g.s.hp[idx]=max(1,g.s.hp[idx]-5)
					g.record("反噬 5 点。")
	mode=0
	g.busy=false
	if g.enemies.is_empty(): victory()
	else: g.refresh()

func explode():
	if not ready_for_input() or kind!="boss" or not g.ammo_action or g.s.flags.has("exploded"): return
	g.spend("explode")
	g.s.flags.exploded=true
	g.steam(g.actors.steam.position)
	g.record("高压管线炸裂，热浪席卷桥头。")
	for id in g.enemies.keys():
		if g.points[id].distance_to(g.points.steam)<4:
			pop(g.actors[id],"−14")
			g.hurt(id,14)
	if g.enemies.is_empty(): victory()
	else: g.refresh()

func burst(p):
	var ring=g.art.ring(g.art.group(g.xyz(p)),.38,"63efff")
	var tw=create_tween()
	tw.tween_property(ring,"scale",Vector3.ONE*2.5,.4)
	tw.tween_callback(ring.get_parent().queue_free)

func advance():
	if not ready_for_input(): return
	g.treat=false
	g.ammo_action=false
	g.healing=false
	g.steps=0
	var next=int(g.rules.ask("turn "+",".join(g.s.hp.map(func(n):return str(n)))+" "+str(idx)))
	if next>=0: return select(next)
	g.busy=true
	phase=true
	g.refresh()
	for ally in veterans:
		if veterans[ally]<=0: continue
		var id=g.enemies.keys()[0]
		await g.shoot(g.actors[ally],g.actors[id])
		g.record(g.data.objects[ally][0]+" 掩护射击")
		g.hurt(id,roll(4)+2)
		if g.enemies.is_empty(): return victory()
	for id in g.enemies:
		if id in stunned:
			pop(g.actors[id],"眩晕","89ddec")
			g.record(g.data.enemies[id][0]+" 眩晕，跳过行动。")
			continue
		var close=id in ["thug","iron","hound"] or "打手" in g.data.enemies[id][0] or id.begins_with("dog") or id.begins_with("rust")
		var r=1.5 if close else 8.
		var current=g.points[id]
		var plan=g.rules.plan(g,current,close,occupied())
		var victim=plan[0]
		var dest=plan[1]
		var a=g.actors[id]
		g.grid.set_point_solid(current,false)
		for p in plan[2]:
			await create_tween().tween_property(a,"position",g.xyz(p),.13).finished
		g.grid.set_point_solid(dest)
		g.points[id]=dest
		if not valid(dest,pos(victim),r): continue
		var target=g.team[victim]
		var near=dest.distance_to(pos(victim))
		var ally=""
		for v in veterans:
			if veterans[v]>0 and dest.distance_to(g.points[v])<near and valid(dest,g.points[v],r):
				target=g.actors[v]
				near=dest.distance_to(g.points[v])
				ally=v
		var defense=g.rules.numbers("defend %d %d %d %d %d %d"%[g.s.ac(victim) if not ally else 13,int(not ally and victim in defended),g.rules.key(g.tile(target.position)),int(id=="captain"),preset(0),preset(1)])
		var ac=defense[0]
		var d=defense[1]
		var dmg=defense[2]
		var hit=dmg>0
		consume(2 if hit else 1)
		await g.shoot(a,target,close,hit)
		pop(target,"−"+str(dmg) if hit else "未命中","ff735d")
		g.record(g.data.enemies[id][0]+" → "+(g.s.display_name(victim) if not ally else g.data.objects[ally][0])+"   d20(%d) +4 / AC %d   "%[d,ac]+("−"+str(dmg) if hit else "闪避"))
		if ally:
			veterans[ally]-=dmg
			target.resting=veterans[ally]<=0
			continue
		g.s.hp[victim]=max(0,g.s.hp[victim]-dmg)
		if d==20: g.s.member(victim).wear=max(0,g.s.member(victim).wear-15)
		if g.s.hp[victim]==0:
			g.team[victim].resting=true
			if g.s.hp.max()==0: return defeat()
		g.refresh()
	g.busy=false
	phase=false
	defended.clear()
	stunned.clear()
	g.turn+=1
	for i in g.team.size():
		if g.s.hp[i]>0: return select(i)

func victory():
	snapshot=null
	g.pitch=.862
	phase=false
	g.busy=false
	g.treat=false
	erase_layer()
	for i in g.team.size():
		var m=g.s.member(i)
		if g.s.hp[i]<=0:
			g.s.hp[i]=5
			m.wear=max(0,m.wear-15)
		m.ammo=g.s.KIT[m.gear[0]][4]
		m.jam=false
		g.team[i].resting=false
	g.s.pos=pos(0)
	idx=0
	g.record("战斗胜利。点击尸体搜索战利品。")
	if kind not in ["entry","east"]:
		match kind:
			"workers":
				g.s.flags.camp="fight"
				g.s.flags["rivet.wounded"]=veterans.keys().filter(func(k):return veterans[k]<=0)
				g.s.flags.outcome="老兵协助你击退回收队，赠予军用步枪。铁鸦收到了增援警报。"
				g.record(g.s.flags.outcome,"剧情")
				g.s.add("军用步枪",1)
				g.story.consequence("alarm")
			"rust":
				g.s.flags.camp="rust"
				g.s.flags.outcome="最后一只铁臂也停了。工棚里再没有人应声。"
			"clinic": g.s.flags.clinic="protect"
			"boss":
				g.s.flags.boss=true
				g.record("铁鸦倒下了。前往桥头绞盘。","剧情")
		g.battle=false
		g.healing=true
		g.refresh()
		if not g.story_event("won."+kind):
			if kind=="clinic": g.scenes.Aside("缄默医馆","修女把拆卸锯踢到床底，重新盖好白布。","“他女儿明早过来。让她再牵一回他的手吧。”","nurse")
			if kind=="boss": g.scenes.Aside("煤码头","最后一挺机枪哑了。雾里只剩铁链晃动的声音。","铁鸦已经倒下。去东侧绞盘放下吊桥。","主角")
	elif east:
		g.s.flags.patrol=true
		g.battle=false
		g.healing=true
		g.refresh()
		g.scenes.Aside("气动邮管","伏兵的脚步声终于停下。","管口还在往外吐纸带。","主角")
	else:
		g.open_gate("battle")
		g.scenes.Aside("铆钉街","我推开布满弹孔的铁门。","街门已开，回收队的枪声停了。","主角")

func defeat():
	g.pitch=.862
	g.busy=false
	phase=false
	g.battle=false
	g.healing=true
	idx=0
	erase_layer()
	g.s.Restore(snapshot)
	snapshot=null
	g.build()
	g.record("小队倒下，回到交战前。")
