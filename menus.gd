extends Node
var g
var u:
	get: return g.ui
var s:
	get: return g.s
var page=0
var vision
var exposed=false
var active_filter=-1
var selected=""
func tools():
	u.clear(u.tools)
	u.clear(u.navigation)
	u.navigation.visible=not g.battle
	u.clear(u.ribbon)
	u.button(u.ribbon,"日志 J",journal,g.busy)
	u.button(u.ribbon,"指南",g.help_page,g.busy)
	u.button(u.ribbon,"静音" if g.audio.muted else "音效",g.toggle_sound)
	u.scale_switch=u.button(u.ribbon,"标准 F2" if u.large else "放大 F2",u.toggle_scale)
	if g.battle:
		u.button(u.ribbon,"斜视 V" if g.pitch==g.OVERHEAD_PITCH else "俯视 V",g.toggle_view,g.busy)
		return
	u.button(u.navigation,"存档",g.save_game,g.busy)
	u.button(u.navigation,"读档",g.load_game,g.busy)
	var travel=MenuButton.new()
	travel.text="地点  ▾"
	travel.flat=false
	travel.add_theme_font_size_override("font_size",19)
	travel.add_theme_stylebox_override("normal",u.style("203843","4b696e"))
	u.navigation.add_child(travel)
	var places=travel.get_popup()
	places.add_theme_font_size_override("font_size",20)
	places.add_theme_constant_override("v_separation",15)
	var ids=[]
	for k in g.rules.runtime.Doors(s.area):
		if k in g.points and (s.flags.has("gate") or k=="exit"):
			places.add_item(g.data.objects[k][0],ids.size())
			ids.append(k)
	travel.disabled=ids.is_empty()
	travel.tooltip_text="开启街门后解锁" if ids.is_empty() else "自动寻路到所选地点"
	places.id_pressed.connect(func(n):g.order(ids[n]))
	u.button(u.tools,"全队 G" if g.solo else "单独行动 G",g.toggle_group)
	u.button(u.tools,"菱形 F" if g.column else "纵列 F",g.formation)
	u.button(u.tools,"维修  ×%d"%s.items.get("废零件",0),repair)
	u.button(u.tools,"跟随 C" if not g.follow else "固定镜头",g.track)
	u.button(u.tools,"继续" if g.paused else "暂停  空格",g.pause_game)
	u.combat.text="探索     /     "+s.party[g.lead]+"    ·    "+("单人" if g.solo else "全队")+"     /     "+("纵列" if g.column else "菱形")+"        WASD 平移    Q / E 旋转    C 回到队伍    Tab 标记"

func party():
	u.clear(u.roster)
	u.roster.add_theme_constant_override("separation",6)
	u.label(u.roster,"行动顺序" if g.battle else "同行队员",18,u.GOLD)
	for i in s.party.size():
		var m=s.member(i)
		var active=i==(g.tactics.idx if g.battle else g.lead)
		var line=u.row(u.roster)
		var portrait=TextureButton.new()
		portrait.texture_normal=preload("res://sprites.gd").portrait(g.team[i].role)
		portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.ignore_texture_size=true
		portrait.stretch_mode=TextureButton.STRETCH_SCALE
		portrait.custom_minimum_size=Vector2(68,68)
		line.add_child(portrait)
		portrait.pressed.connect(pick.bind(i))
		var col=VBoxContainer.new()
		col.add_theme_constant_override("separation",2)
		line.add_child(col)
		var b=u.button(col,("◆ " if active and not (g.battle and g.tactics.phase) else "")+s.party[i]+"  "+str(s.hp[i])+"/"+str(m.cap),pick.bind(i))
		b.custom_minimum_size.x=185
		b.add_theme_font_size_override("font_size",20)
		b.tooltip_text="点击选择，战斗中可指定注射血清"
		if active: b.add_theme_stylebox_override("normal",u.style("23514d","91dfbe"))
		u.health(col,s.hp[i],m.cap)
		var info=s.JOBS[m.job]+"  AC %d  义体 %d"%[s.ac(i),m.wear]
		if g.battle:
			if s.hp[i]<=0: info="倒地  ·  可救援"
			elif active and not g.tactics.phase:
				u.points(u.row(col),g.ammo_action,g.healing,g.steps,true)
				info=""
			elif i<g.tactics.idx or g.tactics.phase: info="已结束"
			else:
				u.points(u.row(col),true,true,5+s.stat(i,7),true)
				info=""
		if info: u.label(col,info,17,u.JADE if active else "bab5a4")

func pick(i):
	if g.busy: return
	if g.treat: return g.heal(i)
	if g.battle: return bag(i)
	g.lead=i
	g.solo=true
	g.goal=""
	g.route=[]
	g.follow=true
	g.refresh()

func repair():
	if g.busy or not s.items.has("废零件") or "奥托" not in s.party: return g.record("维修需要奥托和废零件。")
	for i in s.party.size():
		if s.member(i).wear<100:
			s.member(i).wear=100
			s.add("废零件",-1)
			g.record(s.party[i]+" 的义体已修复。")
			return g.refresh()
	g.record("义体完好，无须维修。")

func journal(category="任务"):
	if g.busy: return
	u.show_page("调查日志    /    "+category,s.ORIGINS[s.flags.origin]+"     ·     "+s.JOBS[s.flags.job]+"     ·     %d 克朗\n"%s.items.get("克朗",0)+g.story.summary())
	var row=u.row(u.sheet)
	for k in ["任务","全部","剧情","战斗","检定","物品","探索"]: u.button(row,k,journal.bind(k))
	u.button(row,"队伍与后果",journal.bind("队伍与后果"))
	u.button(row,"关闭",g.close)
	var strip=u.row(u.sheet)
	var search=LineEdit.new()
	search.placeholder_text="输入角色、武器、检定或任意关键词"
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	strip.add_child(search)
	var log=RichTextLabel.new()
	log.custom_minimum_size=Vector2(766,292)
	log.add_theme_font_size_override("normal_font_size",19)
	u.sheet.add_child(log)
	if category=="任务":
		search.text_changed.connect(filter_records.bind(log,category))
		filter_records("",log,category)
		return
	var pager={"offset":0}
	var older=u.button(strip,"更早",func():pass)
	var newer=u.button(strip,"更新",func():pass)
	var render=func():
		older.disabled=not filter_records(search.text,log,category,pager.offset)
		newer.disabled=pager.offset==0
	older.pressed.connect(func():
		pager.offset+=100
		render.call())
	newer.pressed.connect(func():
		pager.offset=max(0,pager.offset-100)
		render.call())
	search.text_changed.connect(func(_q):
		pager.offset=0
		render.call())
	render.call()

func filter_records(query,log,category,offset=0):
	if category=="任务":
		log.text=g.rules.runtime.Journal(s.flags,s.party,query.strip_edges())
		return
	var records=[]
	if category=="队伍与后果":
		for k in s.party.size():
			var m=s.member(k)
			records.append("%s  %s   HP %d/%d   义体 %d%%   %s   %s"%[s.party[k],s.JOBS[m.job],s.hp[k],m.cap,m.wear,m.gear[0],m.gear[1]])
	var result=s.JournalPage(category,query,offset)
	if result.text: records.append(result.text)
	log.text="\n\n".join(records) if records else "暂无匹配记录"
	log.call_deferred("scroll_to_line",max(0,log.get_line_count()-1))
	return result.older

func select_slot(i,slot):
	var choice=""
	for item in s.items:
		if item in s.KIT and s.KIT[item][0]==slot and item!=s.member(i).gear[slot]:
			choice=item
			break
	bag(i,slot,choice)

func bag(i=-1,filter_id=-1,chosen=""):
	if g.busy: return
	if i<0: i=g.tactics.idx if g.battle else g.lead
	var m=s.member(i)
	u.show_page("装备工坊    /    "+s.party[i],"%s    HP %d/%d    护甲 %d    移动 %d    义体 %d%%    余额 %d 克朗"%[s.JOBS[m.job],s.hp[i],m.cap,s.ac(i),5+s.stat(i,7),m.wear,s.items.get("克朗",0)])
	var row=u.row(u.sheet)
	for j in s.party.size(): u.button(row,s.party[j],bag.bind(j))
	var lock=g.battle and (i!=g.tactics.idx or not g.healing or g.tactics.phase)
	var columns=u.row(u.sheet)
	var worn=VBoxContainer.new()
	worn.custom_minimum_size.x=370
	columns.add_child(worn)
	for k in 4:
		var name=m.gear[k]
		var title=u.row(worn)
		u.label(title,s.SLOTS[k],17,u.GOLD)
		if k>1 and name:
			u.spacer(title)
			var drop=u.button(title,"卸下",change.bind(i,"",k),lock)
			drop.add_theme_font_size_override("font_size",15)
			drop.add_theme_stylebox_override("normal",u.style("192a34","476171",3))
		var b=u.button(worn,(name if name else "空槽")+"     ›  更换",select_slot.bind(i,k))
		b.tooltip_text="查看可替换的"+s.SLOTS[k]
		if filter_id==k: b.add_theme_stylebox_override("normal",u.style("24534d",u.JADE))
		u.label(worn,s.describe(name),16)
	var inv=VBoxContainer.new()
	columns.add_child(inv)
	var filters=u.row(inv)
	for j in range(-1,4): u.button(filters,"全部" if j<0 else s.SLOTS[j],bag.bind(i,j))
	var sc=ScrollContainer.new()
	sc.custom_minimum_size=Vector2(510,196)
	inv.add_child(sc)
	var rows=VBoxContainer.new()
	sc.add_child(rows)
	for key in s.items:
		if filter_id!=-1 and (not key in s.KIT or s.KIT[key][0]!=filter_id): continue
		var b=u.button(rows,key+"    × "+str(s.items[key]),bag.bind(i,filter_id,key))
		b.custom_minimum_size.x=480
		if chosen==key: b.add_theme_stylebox_override("normal",u.style("28534e",u.JADE))
	if not rows.get_child_count(): u.label(rows,"背包里没有可替换的"+s.SLOTS[filter_id],18,u.GOLD)
	if chosen!="":
		u.label(inv,chosen+"   "+s.describe(chosen),17,u.JADE)
		if chosen in s.KIT:
			var k=s.KIT[chosen][0]
			u.label(inv,"当前  "+m.gear[k]+"   "+s.describe(m.gear[k]),17)
			u.button(inv,"换装消耗一次附赠" if g.battle else "装备到 "+s.party[i],change.bind(i,chosen,k),lock or chosen==m.gear[k])
	u.label(u.sheet,("仅当前行动者能换装" if i!=g.tactics.idx else "附赠动作已用完，下回合可换装") if lock else "战斗中换装消耗一次附赠动作。" if g.battle else "点击左侧装备查看替换品。换下的武器回到背包，保留原弹药。",17,u.GOLD if lock else u.JADE)

func change(i,item,slot):
	if g.busy or g.battle and (not g.healing or g.tactics.phase or i!=g.tactics.idx): return
	if s.swap(i,item,slot):
		if g.battle:
			g.spend("equip")
			g.tactics.mode=0
		g.audio.cue("metal")
		g.record(s.party[i]+"  "+("装备 "+item if item else "卸下"+s.SLOTS[slot]),"物品")
		g.refresh()
	bag(i,slot)

func loot(id):
	var store=s.boxes[id]
	var title=g.tags[id].text.split(" · 空")[0].split(" · 剩余")[0]
	if not s.flags.has("opened_"+id): g.record("搜索 "+title+"    "+"、".join(store.keys()),"物品")
	s.flags["opened_"+id]=true
	u.show_page("搜索    /    "+title,"选择拿取或放回，双击物品名转移整组。钱袋与文书随队保管。")
	var tools_row=u.row(u.sheet)
	u.button(tools_row,"全部拿取",g.take_all.bind(id),store.is_empty())
	u.button(tools_row,"管理装备",bag)
	var row=u.row(u.sheet)
	for take in [true,false]:
		var col=VBoxContainer.new()
		row.add_child(col)
		var src=store if take else s.items
		u.label(col,("容器" if take else "共享背包")+"    /    %d 项"%src.size(),18,u.GOLD)
		var sc=ScrollContainer.new()
		sc.custom_minimum_size=Vector2(447,321)
		col.add_child(sc)
		var list=VBoxContainer.new()
		sc.add_child(list)
		if src.is_empty(): u.label(list,"空")
		for key in src:
			var r=u.row(list)
			var lock=not take and key in ["捐款回执","巡夜人手记","克朗"]
			var b=u.label(r,key+" ×"+str(src[key]),16)
			b.custom_minimum_size.x=172
			b.mouse_filter=Control.MOUSE_FILTER_STOP
			if not lock: b.gui_input.connect(double.bind(id,key,take))
			u.button(r,"拿取 →" if take else "← 放回",transfer.bind(id,key,take,false),lock)
			if src[key]>1 and not lock: u.button(r,"整组",transfer.bind(id,key,take,true))
			u.label(list,s.describe(key),16,u.JADE)
			list.add_child(HSeparator.new())

func double(e,id,key,take):
	if e is InputEventMouseButton and e.double_click and e.pressed: transfer(id,key,take,true)

func transfer(id,key,take,stack):
	var n=(s.boxes[id] if take else s.items).get(key,0) if stack else 1
	g.rules.transfer(s,id,key,take,n)
	g.record(("拿取 " if take else "放回 ")+key+" ×"+str(n),"物品")
	loot(id)
