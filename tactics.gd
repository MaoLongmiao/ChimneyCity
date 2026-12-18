extends Node
var kind="entry"
var surprise=false
var aim=false
var skill_page=0
var panel=0
var veterans={}
var rigged=[]
func roll(d): return rigged.pop_front() if rigged.size() else randi_range(1,d)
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
var cursor
var cover={}
var snapshot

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
	snapshot={}
	for key in g.s.FIELDS: snapshot[key]=g.s.get(key)
	snapshot=snapshot.duplicate(true)
	g.battle=true
	g.stealth=false
	phase=false
	g.turn=1
	used.clear()
	stunned.clear()
	defended.clear()
	var taken=[]
	cover.clear()
	for r in g.data.blocks:
		for x in range(int(r[0]),int(r[0]+r[2])):
			for z in range(int(r[1]),int(r[1]+r[3])): cover[Vector2i(x,z)]=1
	for i in g.team.size():
		var best=g.s.pos
		var score=INF
		for x in range(g.s.pos.x-4,g.s.pos.x+5):
			for z in range(g.s.pos.y-4,g.s.pos.y+5):
				var p=Vector2i(x,z)
				if not g.grid.is_in_boundsv(p) or g.grid.is_point_solid(p) or p in taken: continue
				var cost=p.distance_to(g.s.pos)+.34*p.distance_to(pos(i))
				for other in taken:
					if other.distance_to(p)<2.: cost+=9
				if cost<score and not g.grid.get_id_path(g.s.pos,p).is_empty():
					best=p
					score=cost
		g.team[i].position=g.xyz(best)
		taken.append(best)
	g.camera.size=max(g.camera.size,11.)
	g.record("首轮潜袭命中 +2" if surprise else "交战开始，选择武器再点目标。")
	select(0)

func select(i):
	skill_page=0
	idx=i
	mode=0
	panel=0
	g.treat=false
	aim=false
	g.steps=2 if unit().wear<30 and roll(20)<6 else 5+g.s.stat(i,7)
	g.ammo_action=true
	g.healing=true
	g.follow=true
	g.record("第 %d 轮  ·  %s 行动"%[g.turn,g.s.party[i]])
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
	if p.distance_to(q)>r+.01: return false
	for j in range(1,32):
		var v=Vector2(p).lerp(Vector2(q),j/32.)
		if Vector2i(v.round()) in cover: return false
	return true

func reachable(from,limit,block):
	var all={from:[]}
	var queue=[from]
	while not queue.is_empty():
		var q=queue.pop_front()
		if all[q].size()>=limit: continue
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
			var p=q+d
			if p in all or p in block or not g.grid.is_in_boundsv(p) or g.grid.is_point_solid(p): continue
			all[p]=all[q]+[p]
			queue.append(p)
	return all

func occupied():
	var taken=[]
	for i in g.team.size(): taken.append(pos(i))
	return taken

func erase_layer():
	if is_instance_valid(layer):
		layer.hide()
		layer.queue_free()
	layer=null
	paths.clear()

func paint():
	erase_layer()
	if phase or g.busy: return
	layer=g.art.group(Vector3.ZERO)
	paths=reachable(pos(idx),g.steps,occupied())
	for p in paths:
		var tile=g.xyz(p)+Vector3.UP*.103
		if p==pos(idx):
			g.art.ring(g.art.group(tile,layer),1.29,"fcf08c")
			continue
		for j in [-1,1]:
			for k in [-1,1]:
				g.art.part(layer,tile+Vector3(j*.365,0,k*.365),Vector3(.085,.013,.085),"7be8db","box",true)
	for id in g.enemies:
		var ok=valid(pos(idx),g.points[id],spec()[1])
		if ok and g.ammo_action and not (slot()==0 and not magic() and (unit().jam or not unit().ammo)):
			g.art.ring(g.art.group(g.xyz(g.points[id])+Vector3.UP*.09,layer),1.25,"ff7356")
	cursor=g.art.group(Vector3.ZERO,layer)
	cursor.hide()
	g.art.ring(cursor,.78,"f4f9ff")

func hover(tile):
	if not is_instance_valid(layer): return
	cursor.visible=paths.has(tile) and tile!=pos(idx)
	if cursor.visible:
		cursor.position=g.xyz(tile)+Vector3.UP*.15
		g.ui.task.text="移动 %d 格   /   剩余 %d"%[paths[tile].size(),g.steps-paths[tile].size()]
	else: g.ui.task.text=hint()

func hint():
	if phase: return "敌方行动中"
	if not g.ammo_action: return "行动已用尽   /   可移动或交棒"
	var w=spec()
	return "%s    射程 %s    最高 %d"%w

func action_button(parent,label,callback,reason="",detail="",on=false):
	var b=g.ui.button(parent,label,callback,reason!="")
	b.tooltip_text=reason if reason!="" else detail
	if parent==g.ui.actions and label.length()>2:
		var col="6c7676" if reason else "f7cd84" if on else "85cdc1"
		b.icon=g.ui.glyph(label,col)
		b.add_theme_constant_override("h_separation",9)
	if on and not reason: b.add_theme_stylebox_override("normal",g.ui.style("7a4528","ffd280"))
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
	ui.combat.text="第 %02d 轮     /     %s    ◆ 行动 %d    ● 附赠 %d    移动 %d    AC %d    弹药 %d/%d   %s %s"%[g.turn,"敌方" if phase else g.s.party[idx],int(g.ammo_action),int(g.healing),g.steps,g.s.ac(idx)+(3 if idx in defended else 0),m.ammo,g.s.KIT[m.gear[0]][4],jam,"潜袭 +2" if surprise and g.turn==1 else "瞄准 +3" if aim else ""]
	for p in 3:
		action_button(ui.tools,["武器与战技","战术动作","物品与装备"][p],switch_tab.bind(p),"正在行动" if lock else "","",panel==p)
	action_button(ui.tools,"结束回合    空格",advance,"正在行动" if lock else "","交给下一人",true)
	if kind=="boss" and not g.s.flags.has("exploded"): action_button(ui.tools,"引爆管线",explode,off,"范围 4 格，伤害 14")
	if panel==0:
		for k in 3:
			var is_gun=k==0 or k==2 and m.job in [1,7]
			var name=m.gear[k] if k<2 else g.s.SKILLS[m.job]
			var detail=g.s.describe(name) if k<2 else ["重击 +5","射击 +5","扳手 +5","以太溅射","重锤 +5","治疗最虚弱队友 15","溅射，有反噬风险","射击 +5"][m.job]
			action_button(ui.actions,str(k+1)+"  "+name,choose.bind(k),off if off else jam if is_gun else "",detail,mode==k)
		action_button(ui.actions,"排障 R" if m.jam else "装填 R",maneuver.bind(3),quick if quick else "弹匣已满" if not m.jam and m.ammo==g.s.KIT[m.gear[0]][4] else "","附赠动作")
	if panel==1:
		var choices=[[g.s.SKILLS[m.job],choose.bind(2),off if off else jam if m.job in [1,7] else "","职业战技"],["7 疾行  +5 移动",maneuver.bind(0),off,"行动"],["8 防守  +3 护甲",maneuver.bind(1),off,"行动"],["9 瞄准  +3 命中",maneuver.bind(2),quick,"附赠动作"]]
		var pages=ceili(choices.size()/6.)
		for action in choices.slice(skill_page*6,skill_page*6+6):
			action_button(ui.actions,action[0],action[1],action[2],action[3])
		if pages>1: action_button(ui.tools,"%d / %d  ›"%[skill_page+1,pages],next_page.bind(pages))
	if panel==2:
		action_button(ui.actions,"背包与换装  I",g.bag,"行动中" if lock else "")
		action_button(ui.actions,"排障 R" if m.jam else "装填 R",maneuver.bind(3),quick if quick else "弹匣已满" if not m.jam and m.ammo==g.s.KIT[m.gear[0]][4] else "")
	if panel!=1: action_button(ui.actions,"血清 × %d"%g.s.items.get("凝血血清",0),g.target_heal,quick if quick else "无血清" if not g.s.items.has("凝血血清") else "","附赠动作，点击队员头像")
	paint()
	for id in g.enemies:
		var status="眩晕" if id in stunned else "可攻击" if g.ammo_action and valid(pos(idx),g.points[id],spec()[1]) else ("过远" if pos(idx).distance_to(g.points[id])>spec()[1] else "遮挡") if g.ammo_action else ""
		if slot()==0 and not magic() and jam: status="待装填"
		g.tags[id].text=g.data.enemies[id][0]+"  "+str(g.enemies[id])+" HP  "+(status if not lock else "")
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
	if k<2:
		if not g.ammo_action: return
		g.ammo_action=false
		if k==0: g.steps+=5
		else: defended[idx]=true
	else:
		if not g.healing: return
		if k==2: aim=true
		else:
			if not m.jam and m.ammo==g.s.KIT[m.gear[0]][4]: return
			m.ammo=g.s.KIT[m.gear[0]][4]
			m.jam=false
			g.audio.cue("metal")
		g.healing=false
	g.treat=false
	g.record(g.s.party[idx]+" · "+["疾行","防守架势","屏息瞄准","装填排障"][k])
	g.refresh()

func choose(k):
	if not ready_for_input() or not g.ammo_action: return
	g.treat=false
	mode=k
	panel=0
	if k==2 and unit().job==5:
		var target=0
		for i in g.team.size():
			if float(g.s.hp[i])/g.s.member(i).cap<float(g.s.hp[target])/g.s.member(target).cap: target=i
		if g.s.hp[target]>=g.s.member(target).cap: return g.record("全队生命已满。")
		g.ammo_action=false
		g.s.hp[target]=min(g.s.member(target).cap,g.s.hp[target]+15)
		g.team[target].resting=false
		pop(g.team[target],"+15","8affd4")
		burst(pos(target))
		g.record("凝血祷仪治愈 "+g.s.party[target])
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
		var dst=null
		var best=100
		for p in paths:
			if valid(p,q,1.5) and paths[p].size()<best:
				best=paths[p].size()
				dst=p
		if dst!=null: await move(dst)
	if not valid(pos(idx),q,spec()[1]): return g.record("距离不足或管道遮挡。")
	g.busy=true
	g.ammo_action=false
	g.treat=false
	if gun: m.ammo-=1
	var n=roll(20)
	var mod=7+(2 if surprise and g.turn==1 else 0)+(3 if skill else 0)+(0 if spell else w[5])
	if gun: mod+=g.s.KIT[m.gear[3]][5]+(3 if aim else 0)
	var armor=15 if id.begins_with("heavy") or id=="iron" else 12
	var hit=spell or n+mod>=armor
	var desc=g.s.party[idx]+" · "+spec()[0]+"   d20(%d) + %d / AC %d"%[n,mod,armor]
	g.refresh()
	if gun and n==1:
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
			var dmg=((roll(8)+5 if spell else roll(w[2])+w[3])+(5 if skill else 0))*(2 if n==20 else 1)
			if gun and armor==15: dmg=max(2,dmg-5)
			g.record(desc+("  暴击" if n==20 else "  命中"))
			pop(g.actors[id],"−"+str(dmg))
			g.hurt(id,dmg)
			if skill and (g.s.party[idx]=="格雷戈" or idx==0 and g.s.flags.origin==0): m.wear=max(0,m.wear-12)
			if spell:
				g.story.tick_clock([6])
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
	g.ammo_action=false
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
	for j in range(idx+1,g.team.size()):
		if g.s.hp[j]>0: return select(j)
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
		var options=reachable(current,4 if close else 3,occupied())
		var dest=current
		var victim=0
		var score=INF
		for p in options:
			for i in g.team.size():
				if g.s.hp[i]<=0: continue
				var cost=options[p].size()*.2+p.distance_to(pos(i))*.05+g.s.hp[i]*.01
				if not valid(p,pos(i),r): cost+=100+p.distance_to(pos(i))
				if cost<score:
					score=cost
					dest=p
					victim=i
		var a=g.actors[id]
		g.grid.set_point_solid(current,false)
		for p in options[dest]:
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
		var ac=g.s.ac(victim)+(3 if victim in defended else 0) if not ally else 13
		for obj in cover:
			if obj.distance_to(g.tile(target.position))<1.2:
				ac+=2
				break
		var d=roll(20)
		var hit=d+4>=ac
		await g.shoot(a,target,close,hit)
		var dmg=roll(5)+(4 if id=="captain" else 1) if hit else 0
		pop(target,"−"+str(dmg) if hit else "未命中","ff735d")
		g.record(g.data.enemies[id][0]+" → "+(g.s.party[victim] if not ally else g.data.objects[ally][0])+"   d20(%d) +4 / AC %d   "%[d,ac]+("−"+str(dmg) if hit else "闪避"))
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
				g.s.flags.outcome="老兵协助你击退回收队，赠予军用步枪。铁鸦收到了增援警报。"
				g.record(g.s.flags.outcome,"剧情")
				g.s.add("军用步枪")
				g.story.tick_clock([2])
			"rust": g.s.flags.camp="rust"
			"clinic": g.s.flags.clinic="protect"
			"boss":
				g.s.flags.boss=true
				g.record("铁鸦倒下了。前往桥头绞盘。","剧情")
		g.battle=false
		g.healing=true
		g.refresh()
	elif east:
		g.s.flags.patrol=true
		g.battle=false
		g.healing=true
		g.refresh()
	else: g.open_gate("battle")

func defeat():
	g.busy=false
	phase=false
	g.battle=false
	g.healing=true
	idx=0
	erase_layer()
	for key in snapshot: g.s.set(key,snapshot[key])
	g.build()
	g.record("小队倒下，回到交战前。")
