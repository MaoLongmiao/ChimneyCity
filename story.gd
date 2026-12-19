extends Node
var g
var s:
	get: return g.s
var u:
	get: return g.ui
var f:
	get: return s.flags
var skipped=false
var movie=false
const VETS=["veteran","rub","eth"]
var prologue
func _ready():
	prologue=load("res://Runtime/Prologue.cs").new()
	prologue.Attach(g)

func title(o=0,j=-1):
	g.creating=true
	if j<0: j=s.ALLOWED[o][0]
	u.show_page("千囱之城    /    零号死账","卡斯特维克，午夜前十三分钟。无人签署的打孔纸带上，出现了你的名字。")
	u.label(u.sheet,"01     选择出身    ·    "+prologue.Opening(o),16,u.GOLD)
	var list=GridContainer.new()
	list.columns=3
	u.sheet.add_child(list)
	for k in s.ORIGINS.size():
		var b=u.button(list,("◆ " if k==o else "")+s.ORIGINS[k],title.bind(k))
		b.custom_minimum_size.x=246
		if k==o: b.add_theme_stylebox_override("normal",u.style("734329",u.GOLD))
	u.label(u.sheet,"02     出身允许的职业",16,u.GOLD)
	var row=u.row(u.sheet)
	for k in s.ALLOWED[o]:
		u.button(row,("◆ " if k==j else "")+s.JOBS[k],title.bind(o,k))
	u.label(u.sheet,"战技  "+s.SKILLS[j]+"     /     "+g.rules.ask("recruit 主角 %d 铆钉手枪"%j).split(" ")[3]+"     /     生命 %d     护甲 %d"%[g.rules.stats(j)[0],g.rules.stats(j)[1]],18,u.JADE)
	u.option("进入充气站",start.bind(o,j))
	u.option("读取存档",g.load_game)

func start(o,j):
	g.s=g.rules.runtime.NewState()
	s.setup()
	f.origin=o
	f.job=j
	f.crew.clear()
	s.setup()
	s.hp[0]=s.member(0).cap
	g.creating=false
	g.practice=false
	g.stealth=false
	g.build()
	interact("arthur")

func consequence(choice):
	var result=g.rules.numbers("plot %s %d"%[choice,int(s.items.has("捐款回执"))])
	f.rep[1]+=result[0]
	f.rep[2]+=result[1]
	if result[2]: s.add("凝血血清",result[2])
	if result[3]: s.items.erase("克朗")
	if result[4]: f.debt=true
	for i in result.slice(5): f.clock[i]+=1

func check(name,bonus,dc):
	var result=g.rules.numbers("check %d %d"%[bonus,dc])
	var roll=result[0]
	g.record("%s   d20(%d) + %d 对抗 %d   %s"%[name,roll,bonus,dc,"成功" if roll+bonus>=dc else "失败"],"检定")
	return result[1]==1

func populate():
	var d=g.data
	if not d.has("squad"): return
	if s.area=="tent" and f.has("camp"):
		if f.camp!="leave": return
		d.squad={"rust1":["锈骸",8,4,16],"rust2":["锈骸",7,8,16],"rust3":["锈骸",6,5,16]}
	if s.area=="clinic" and f.has("clinic"): return
	if s.area=="dock":
		if f.has("boss"): return
		var ids=g.rules.ask("guards %s %s %s"%[f.get("post","-"),f.get("clinic","-"),f.get("camp","-")]).split(",")
		for k in d.squad.keys():
			if k not in ids: d.squad.erase(k)
	d.enemies=d.squad.duplicate()
	for id in d.squad:
		g.put(id,d.squad[id])
		if id.begins_with("rust"): g.actors[id].resting=true

func interact(id):
	g.scene_id=id
	g.scenes.Mark(id)
	if id=="vent":
		if f.has("gate"): return g.observation("街门已经畅通。")
		if not g.hidden_team(): return g.observation("先按 H 潜行，避开红色视野。")
		await depart("vent","你们钻进排风管。回收队搜遍空屋，转向下一条街。")
		return
	prologue.Interact(id)

func summary(): return prologue.Summary()

func encounter(kind):
	if kind=="rust": g.record("死去的老兵被铁臂拖着重新站起。")
	if kind=="boss":
		for i in s.party.size():
			var m=s.member(i)
			s.hp[i]=min(m.cap,s.hp[i]+8)
			m.ammo=s.KIT[m.gear[0]][4]
			m.jam=false
	for id in g.data.squad: g.actors[id].resting=false
	g.tactics.begin(false,kind)

func camp(choice):
	if choice=="cut":
		if not f.has("bypass") and not g.hidden_team() and not check("机械手艺",9 if "奥托" in s.party else 3,12): return encounter("workers")
		f.pipe=true
		g.steam(g.actors.pipe.position)
	consequence(choice)
	f.camp=choice
	f.outcome="母管已泄压。三名老兵失去了铁臂动力，活着被押往西门。" if choice=="cut" else "枪声过后，回收队离开了。倒地的老兵，铁指又动了一下。"
	await depart(choice,f.outcome)

func clinic(choice):
	var msg="执事核对了回执，收起拆卸锯。"
	if choice=="protect":
		consequence(choice)
		if not check("威吓",9 if f.job==0 or f.origin==1 else 4,13):
			g.record("威吓失败。修女递来两支血清，护卫拔枪。")
			return encounter("clinic")
		msg="执事退后一步，修女递来两支血清。"
	elif choice=="shortcut":
		consequence(choice)
		msg="执事交出钥匙，带走了义肢。"
		if "格雷戈" in s.party:
			f["saw.greg.shortcut"]=true
			msg+="格雷戈转过身。"
	else:
		if choice=="fake" and not check("伪造孔位",8,16): choice="pay"
		consequence(choice)
	f.clinic=choice
	await depart(choice,msg)

func depart(kind,msg):
	g.close()
	g.busy=true
	movie=true
	skipped=false
	g.follow=false
	var vent=kind=="vent"
	var keys=g.enemies.keys() if vent else g.data.squad.keys()
	g.focus=Vector3(11,0,7)
	g.scenes.ShowScene("",g.data.title,msg,"",true)
	g.record(msg)
	if kind in ["cut","leave"]:
		for id in VETS: g.actors[id].resting=true
		if kind=="cut": keys+=VETS
	if vent:
		for actor in g.team:
			var tw=create_tween()
			tw.tween_property(actor,"position",g.actors.vent.position,1.)
			tw.tween_callback(actor.hide)
	var starts={}
	for id in keys: starts[id]=g.actors[id].position
	var elapsed=0.
	var fired=0
	while elapsed<3.5 and not skipped:
		await get_tree().process_frame
		elapsed+=get_process_delta_time()
		if kind=="leave" and fired<3 and elapsed>.45+fired*.22:
			g.audio.cue("shot")
			g.actors[VETS[fired]].sprite.modulate=Color("bd6657")
			fired+=1
		for i in keys.size():
			var id=keys[i]
			var t=clamp((elapsed-.55-i*.09)/2.3,0.,1.)
			var actor=g.actors[id]
			actor.position=starts[id].lerp(Vector3(19 if vent else 1,0,6+i%3),t)
			if t>=1.: actor.hide()
	g.busy=false
	movie=false
	u.modal.hide()
	if vent:
		f.gate="duct"
		s.pos=Vector2i(13,9)
	g.build()
	if not vent:
		g.scene_id=""
		g.observation(msg,"脚步声渐渐远去。")
