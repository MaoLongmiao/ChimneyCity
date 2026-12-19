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
const OPEN=["老兵，听见了吗？整条街的旧铁臂都卡死了。","你家的老管家是我哥哥。他托我带你离开。","小时候你总问我，人死了为什么还要还债。","把手腕的烙印藏起来。铁鸦就在附近。","你看得懂孔位，告诉我，为什么签字栏是空的？","你要找的采药人被送进了浓度室。我们得先活过今晚。"]
func title(o=0,j=-1):
	g.creating=true
	if j<0: j=s.ALLOWED[o][0]
	u.show_page("千囱之城    /    零号死账","卡斯特维克，午夜前十三分钟。无人签署的打孔纸带上，出现了你的名字。")
	u.label(u.sheet,"01     选择出身    ·    "+OPEN[o],16,u.GOLD)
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
	u.option("继续上次冒险",resume).disabled=not (FileAccess.file_exists(s.save_path) or FileAccess.file_exists(s.save_path+".bak"))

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

func resume():
	g.creating=false
	g.load_game()
	g.close()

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
	match id:
		"arthur":
			u.show_page("老烟枪 · 亚瑟",OPEN[f.origin]+"\n\n他递来一截沾着机油的纸带。\n0000-NULL    目标为亚瑟，以及你。物理抹除。\n“先找奥托，铁柜里还有血清。门口的回收队快进来了。”")
			u.option("谁签的命令？",reveal)
		"vent":
			if f.has("gate"): return g.record("街门已经畅通。")
			if not g.hidden_team(): return g.record("先按 H 潜行，避开红色视野。")
			await depart("vent","你们钻进排风管。回收队搜遍空屋，转向下一条街。")
			return
		"bypass":
			if f.has("camp"): return g.record("母管事件已经结束。")
			f.bypass=true
			g.record("西侧旁路已卸压，母管关断免检定。")
			if not g.hidden_team(): return
			u.show_page("西侧旁路","钢板遮住了你的动作。切断共振能阻止误伤，老兵也会无力抵抗抓捕。")
			u.option("无声切断母管",camp.bind("cut"))
		"pipe","veteran","rub","eth":
			if f.get("camp")=="leave": return encounter("rust")
			if f.has("camp"):
				u.show_page("老兵工棚",f.get("outcome","老兵收起了武器。"))
			else:
				u.show_page("工棚   /   失控的铁臂","三名老兵跪在泥水里。失控的铁指正抓向身边的孩子。回收队举起枪。\n切断母管能阻止误伤，却会让老兵无力抵抗抓捕。")
				u.option(("免检定" if f.has("bypass") or g.hidden_team() else "机械手艺  DC 12")+"   ·   切断供气母管",camp.bind("cut"))
				u.option("联手老兵反击回收队",encounter.bind("workers"))
				u.option("绕道离开",camp.bind("leave"))
		"nurse":
			if f.has("clinic"):
				u.show_page("守灵修女","“你拿走了钥匙，我还得给他缝好袖口。”" if f.clinic=="shortcut" else "“谢谢你。他的家人明早来接他。”")
			else:
				u.show_page("缄默医馆   /   夺尸","修女握紧铁锹。执事拿出拆卸锯。\n“最后三期还没还清。人死了，合同可没死。”")
				u.option("威吓执事，保护遗体    DC 13",clinic.bind("protect"))
				u.option("出示捐款回执" if s.items.has("捐款回执") else "支付全部 %d 克朗"%s.items.get("克朗",0),clinic.bind("pay"))
				if "奥托" in s.party: u.option("奥托伪造孔位    DC 16    失败则结清余款",clinic.bind("fake"))
				u.option("默许拆卸，交换旁门钥匙",clinic.bind("shortcut"))
		"post":
			if f.has("post"): return g.record("邮管已处理。前往东侧的煤码头。")
			u.show_page("气动邮管   /   幽灵指令","黄铜邮管不断吐出相同的纸带，每一份签字栏都空着。")
			u.option("保留原始纸带",post.bind("proof"))
			u.option("篡改坐标，把追兵引向黑街",post.bind("redirect"))
			u.option("炸毁邮管枢纽，截断增援",post.bind("boom"))
		"bridge":
			if f.has("boss"): return g.record("前往东侧绞盘放下吊桥。")
			if s.party.size()<4: return g.record("先找齐奥托、格雷戈和小芬恩。")
			u.show_page("煤码头   /   最后一班吊桥","水冷机枪横扫桥头。亚瑟推开你，冲向泄压总阀。白雾吞没机枪阵地。一声步枪轰鸣，老人倒下，手里还捏着那半截纸带。")
			u.option("检查亚瑟的伤口",awaken)
		"steam": return g.record("交战时消耗一次行动引爆，四格内敌人受到 14 点伤害。")
		"winch":
			if not f.has("boss"):
				interact("bridge")
				return
			f.ending=true
			if g.art.drawbridge: create_tween().tween_property(g.art.drawbridge,"rotation:z",0.,1.2)
			u.show_page("账目平讫","吊桥缓缓落下。自动回执邮筒吐出最后一张卡片。\n档案 0000-NULL  ·  零号死账已确认全部物理抹除。\n在这座城的大账本里，你已经是个死人了。差分机再也算不出你的下一步。\n\n"+summary())
			u.option("回顾旅程",g.journal)
			u.option("重新开始",title)
	g.back()

func summary():
	var a=[]
	for i in 8: a.append(s.CLOCK[i]+" "+str(f.clock[i]))
	return "   ".join(a)+"\n队友关系   奥托 %d   格雷戈 %d   芬恩 %d"%f.rep+"\n真死名单    "+("亚瑟" if f.has("death") else "无")

func reveal():
	u.show_page("老烟枪 · 亚瑟","“没人。差分机自己决定我们该死。”")
	u.option("那就让它算错一次。",g.close)

func post(choice):
	f.post=choice
	consequence(choice)
	if choice=="boom": g.steam(g.actors.post.position)
	g.record({"proof":"保留了无人签署的铁证。","redirect":"追兵转向黑街，巷子里传来惨叫。","boom":"地下邮管殉爆，增援指令中断。"}[choice])
	g.close()

func awaken():
	f.death=true
	s.member(s.party.find("小芬恩")).job=6
	g.steam(g.actors.bridge.position)
	g.record("亚瑟永久死亡。小芬恩觉醒为雾生者。")
	u.show_page("以太觉醒","胸腔贯通，真死。凡人的医术无法令死者复生。\n“别让它……替你签字。”\n芬恩的手指开始发光。周围每一枚铆钉都在震颤。")
	u.option("迎战铁鸦",encounter.bind("boss"))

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
		msg="执事交出钥匙，带走了义肢。格雷戈转过身。"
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
	u.caption.text=msg+"     [ 空格跳过 ]"
	u.caption.show()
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
	u.caption.hide()
	if vent:
		f.gate="duct"
		s.pos=Vector2i(13,9)
	g.build()
	if not vent:
		u.show_page("事后   /   "+g.data.title,msg)
		g.back()
