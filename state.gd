extends RefCounted

var save_path = "res://rivet_1.save" if OS.has_feature("editor") else "user://rivet_1.save"
var area = "street"
var party = ["主角"]
var hp = [36]
var pos = Vector2i(5,8)
var flags = {}
var items = {"凝血血清":3,"克朗":18,"废零件":2,"短管气步枪":1,"铆钉斧":1,"衬钢背心":1,"黄铜瞄镜":1}
var gun = "铆钉手枪"
var boxes = {"box":{"双管霰弹枪":1,"凝血血清":2,"废零件":3},"medicine":{"发条足环":1,"凝血血清":2},"donations":{"捐款回执":1},"notes":{"巡夜人手记":1},"locker":{"锅炉重锤":1,"铆接胸甲":1,"废零件":3}}
var bodies = {}
var history = ["亚瑟的纸条  ·  去铆钉街东端，截住零号死账。"]
const FIELDS = ["area","party","hp","pos","flags","items","gun","boxes","bodies","history"]

func transfer(id, item, take):
	var src = boxes[id] if take else items
	var dst = items if take else boxes[id]
	if src.get(item,0) < 1 or (not take and item in ["捐款回执","克朗","巡夜人手记"]): return
	dst[item] = dst.get(item,0)+1
	src[item] -= 1
	if not src[item]: src.erase(item)

func write(path=save_path):
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	var data = {}
	for k in FIELDS: data[k]=get(k)
	f.store_var(data)
	f.flush()
	return f.get_error()==OK

func read_save(path=save_path):
	var f = FileAccess.open(path,FileAccess.READ)
	if not f: return false
	var data = f.get_var()
	if not data is Dictionary or not data.has_all(FIELDS): return false
	if data.area not in ["street","tent","clinic","dock"]: return false
	for k in FIELDS: set(k,data[k])
	setup()
	return true
const ORIGINS=["负债的粗改老兵","破产的旧贵族后裔","缄默医馆孤儿","逃亡的雾生者","清算所底层账房","灰林寻踪来客"]
const JOBS=["斗士","街头人","机工师","以太学者","圣堂骑士","旧教神甫","雾生者","灰林行者"]
const ALLOWED=[[0,1,2],[3,4,0,1,5],[5,6,1,0,2],[6,1,0],[3,2,1,4],[7,0,6]]
const SKILLS=["气压重击","破绽射击","电弧扳手","谐振咒卡","圣堂冲击","凝血祷仪","雾潮爆发","荆棘弹"]
const HANDS=["链锯剑","折刃短刀","气压扳手","黄铜短杖","圣堂重锤","铁头手杖","防身匕首","灰林猎刀"]
const CLOCK=["债务","恐惧","愤怒","机械","复古","荒野","雾","绝望"]
const SLOTS=["枪械","随身兵器","护甲","饰品"]
# slot, reach, die, base, magazine, accuracy, AC, steps
const KIT={
 "铆钉手枪":[0,8,8,5,6,0,0,0],"旧式转轮枪":[0,8,8,5,6,0,0,0],"短管气步枪":[0,9,10,4,4,1,0,0],"双管霰弹枪":[0,4,12,9,2,0,0,0],"长管步枪":[0,10,10,6,6,1,0,0],"军用步枪":[0,10,10,6,6,1,0,0],
 "链锯剑":[1,1.5,10,7,0,0,0,0],"折刃短刀":[1,1.5,6,7,0,0,0,0],"气压扳手":[1,1.5,8,7,0,0,0,0],"黄铜短杖":[1,1.5,6,5,0,0,0,0],"圣堂重锤":[1,1.5,10,8,0,0,0,0],"铁头手杖":[1,1.5,6,6,0,0,0,0],"防身匕首":[1,1.5,6,5,0,0,0,0],"灰林猎刀":[1,1.5,8,6,0,0,0,0],"铆钉斧":[1,1.5,8,8,0,0,0,0],"锅炉重锤":[1,1.5,12,8,0,-1,0,0],
 "旧皮外套":[2,0,0,0,0,0,0,0],"铆接胸甲":[2,0,0,0,0,0,3,-1],"衬钢背心":[2,0,0,0,0,0,1,0],"黄铜瞄镜":[3,0,0,0,0,1,0,0],"发条足环":[3,0,0,0,0,0,0,1],"":[3,0,0,0,0,0,0,0]}

func setup():
	if not flags.has("crew"):
		flags.merge({"crew":[],"origin":0,"job":0,"rep":[0,0,0],"clock":[0,0,0,0,0,0,0,0],"spares":{},"types":[]})
		if flags.has("pipe"): flags.camp="cut"
		if flags.has("debt"): flags.clinic="pay"
		if flags.get("post")==true: flags.post="proof"
		if not boxes.has("notes"): boxes.notes={"巡夜人手记":1}
		if not boxes.has("donations"): boxes.donations={} if items.has("捐款回执") or boxes.medicine.has("捐款回执") or flags.has("debt") else {"捐款回执":1}
	while flags.types.size()<history.size(): flags.types.append("剧情")
	while flags.crew.size()<party.size():
		var i=flags.crew.size()
		var j=[flags.job,2,0,1][["主角","奥托","格雷戈","小芬恩"].find(party[i])]
		var w=gun if not i else {"格雷戈":"军用步枪","小芬恩":"旧式转轮枪"}.get(party[i],"铆钉手枪")
		var cap=[36,28,30,24,38,28,24,30][j] if not i else {"奥托":30,"格雷戈":40,"小芬恩":24}[party[i]]
		flags.crew.append({"job":j,"gear":[w,HANDS[j],"旧皮外套",""],"ammo":KIT[w][4],"jam":false,"wear":100,"cap":cap})
		if i and hp[i]==24: hp[i]=cap

func member(i):
	return flags.crew[i]

func stat(i,n):
	var total=0
	for w in member(i).gear: total+=KIT[w][n]
	return total

func ac(i):
	return [15,14,14,12,17,13,12,14][member(i).job]+stat(i,6)

func add(item,n=1):
	items[item]=items.get(item,0)+n
	if items[item]<=0: items.erase(item)

func swap(i,item,slot):
	var m=member(i)
	var old=m.gear[slot]
	if item==old or (item!="" and not items.has(item)) or (item=="" and slot<2): return false
	if old!="": add(old)
	if item!="": add(item,-1)
	if slot==0:
		if not flags.spares.has(old): flags.spares[old]=[]
		flags.spares[old].append([m.ammo,m.jam])
		var store=flags.spares.get(item,[])
		var info=store.pop_front() if store.size() else [KIT[item][4],false]
		m.ammo=info[0]
		m.jam=info[1]
		if i==0: gun=item
	m.gear[slot]=item
	return true

func describe(item):
	if not item in KIT: return {"凝血血清":"回复 15 生命，可救起倒地队友","废零件":"奥托可用来修复义体","捐款回执":"向守灵修女出示可结清欠款","巡夜人手记":"北面亮绿灯的是医馆，南面是老兵营地。","克朗":"城市通货"}.get(item,"")
	var v=KIT[item]
	if not item: return "空槽"
	var info="伤害 %d–%d  射程 %s"%[v[3]+1,v[3]+v[2],v[1]] if v[0]<2 else "护甲 %+d  移动 %+d"%[v[6],v[7]]
	if v[5]: info+="  命中 %+d"%v[5]
	if v[4]: info+="  弹匣 %d"%v[4]
	return info
