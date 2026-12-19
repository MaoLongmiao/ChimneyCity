extends RefCounted
var runtime
var stats_cache={}
var costs={}
func launch():
	runtime=load("res://Runtime/Campaign.cs").new()
	if not runtime or ask("hello")!="RIVET/1": return false
	for pair in ask("costs").split(";"):
		var parts=pair.split(",")
		costs[parts[0]]=parts[1]
	return true

func ask(msg):
	var result=runtime.ExecuteRule(msg)
	if not result or result.begins_with("ERROR"): push_error("C# "+msg+": "+str(result))
	return result

func stop():
	runtime=null

func key(p):
	return p.x+100*p.y

func cell(k):
	return Vector2i(k%100,k/100)

func pack(cells):
	var parts=PackedStringArray()
	for p in cells: parts.append(str(key(p)))
	return ",".join(parts) if parts.size() else "-"

func decode(text):
	var result=[]
	if text!="-":
		for k in text.split(",",false): result.append(cell(k.to_int()))
	return result

func numbers(cmd):
	var result=[]
	for field in ask(cmd).split(",",false): result.append(field.to_int())
	return result

func solids(g):
	var taken=[]
	for p in g.points.values():
		if g.grid.is_point_solid(p): taken.append(p)
	return taken

func board(g):
	var walls=[]
	for r in g.data.blocks:
		for x in range(int(r[0]),int(r[0]+r[2])):
			for y in range(int(r[1]),int(r[1]+r[3])): walls.append(Vector2i(x,y))
	ask("board %d %d %s"%[g.data.width,g.data.height,pack(walls)])

func reachable(g,p,steps,occupied):
	var result={}
	var raw=ask("move %d %d %s"%[key(p),steps,pack(solids(g)+occupied)])
	for entry in raw.split(";"):
		var index=entry.find(",")
		result[cell(entry.left(index).to_int())]=decode(entry.substr(index+1))
	return result

func plan(g,p,close,occupied):
	var result=numbers("ai %d %d %s %s %s"%[key(p),int(close),pack(occupied),",".join(g.s.hp.map(func(n):return str(n))),pack(solids(g))])
	return [result[0],cell(result[1]),result.slice(2).map(cell)]

func watch(g,guards):
	var blocks=[]
	for x in range(1,int(g.data.width)):
		for z in range(1,int(g.data.height)):
			if g.grid.is_point_solid(Vector2i(x,z)): blocks.append(Vector2i(x,z))
	return decode(ask("sneak "+pack(guards)+" "+pack(blocks)))

func transfer(state,id,item,take,n):
	var src=state.boxes[id] if take else state.items
	var dst=state.items if take else state.boxes[id]
	if not take and item in ["捐款回执","克朗","巡夜人手记"]: return
	var counts=numbers("loot %d %d %d"%[src.get(item,0),dst.get(item,0),n])
	if counts[0]: src[item]=counts[0]
	else: src.erase(item)
	if counts[1]: dst[item]=counts[1]
func stats(job,gear=[]):
	var code="stats "+str(job)
	for item in gear: code+=" "+(item if item else "-")
	if not stats_cache.has(code): stats_cache[code]=numbers(code)
	return stats_cache[code]

func heal(state,target):
	var health=",".join(state.hp.map(func(v):return str(v)))
	var cap=",".join(state.flags.crew.map(func(m):return str(m.cap)))
	return numbers("heal %s %s %d"%[health,cap,target])
