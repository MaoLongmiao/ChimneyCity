extends RefCounted
# Hand-built 32 x 32 sprites. Shared by party portraits and world actors.
static var atlas={}
const INK="171323"
const HONEY="ffc35b"
const SKIN="ffa66d"
const STEEL="5c6581"
const STONE="353249"
const COAT={"主角":["147380","45c1bc"],"otto":["a7532e","ffb744"],"greg":["84373c","da6940"],"finn":["37724e","91d863"],"nurse":["aa94a0","ffeed6"],"veteran":["696649","c7a464"],"thug":["922647","ff4e36"],"rifle":["693047","e9444c"]}
static func rect(im,x,y,w,h,col):
	im.fill_rect(Rect2i(x,y,w,h),Color(col))

static func frame(role,step=0,low=false,aim=false,back=false,gun="",hurt=false):
	var key=str([role,step,low,aim,back,gun,hurt])
	if atlas.has(key): return atlas[key]
	var im=Image.create(32,32,false,Image.FORMAT_RGBA8)
	var color=COAT.get(role,COAT.thug)[0]
	var light=COAT.get(role,COAT.thug)[1]
	var y=(4 if low else 0)+(1 if step!=0 else 0)
	var x=14+(2 if low else 0)
	var armored=role in ["greg","thug","veteran"]
	for j in [-1,1]:
		var a=13+3*j+step*j*2
		var b=28-(2 if step*j>0 else 0)
		rect(im,a-1,21,3,b-19,STONE)
		rect(im,a-1,b-1,4,2,INK)
		rect(im,a-1,b-2,3,1,"ab5937")
		rect(im,a,b-1,3,1,STEEL)
	rect(im,x-5,14+y,10,9,color)
	rect(im,x-4,15+y,3,7,light)
	rect(im,x+3,15+y,2,7,STONE)
	rect(im,x-5,20+y,10,2,"532b2a")
	rect(im,x,20+y,2,2,HONEY)
	for j in [0,1,2]: rect(im,x,15+y+j*2,1,1,HONEY)
	if role in ["主角","rifle","nurse"]:
		rect(im,x-6,21+y,4,3,color)
		rect(im,x+3,21+y,3,3,color)
		rect(im,x-6,23+y,4,1,light)
	if role=="otto":
		rect(im,x-8,11+y,3,10,"894322")
		for i in [11,15,20]: rect(im,x-8,i+y,3,1,HONEY)
	rect(im,x-6,13+y,11,2,"c63732" if role in ["主角","finn"] else STONE)
	rect(im,x-8,14+y,4,2,"ff5938" if role in ["主角","finn"] else light)
	rect(im,x-7,16+y,3,5,color)
	rect(im,x-7,20+y,3,2,SKIN)
	var arm=14+y if aim else 16+y+step
	rect(im,x+4,arm,4,5,"c27427" if armored else color)
	rect(im,x+4,arm,4,1,HONEY if armored else light)
	rect(im,x+4,arm+4,4,2,SKIN)
	if armored:
		rect(im,x+3,14+y,6,4,"bc6721")
		rect(im,x+4,14+y,4,2,HONEY)
		rect(im,x+5,17+y,3,1,STONE)
	if role not in ["nurse","veteran","thug"]:
		var length=4 if gun=="铆钉手枪" else 7
		if aim:
			rect(im,x+4,arm+2,length+2,3,INK)
			rect(im,x+5,arm+2,length,1,STEEL)
			rect(im,x+4+length,arm+2,1,2,HONEY)
		else:
			rect(im,x+6,arm+4,2,length,INK)
			rect(im,x+6,arm+4,1,length-1,STEEL)
			rect(im,x+6,arm+5,2,1,HONEY)
	rect(im,x-5,6+y,10,6,"693536" if back else SKIN)
	rect(im,x-4,12+y,8,1,"874436")
	rect(im,x-5,6+y,2,6,"632d33")
	if not back:
		rect(im,x-4,8+y,9,3,INK)
		for j in [-2,3]:
			rect(im,x+j-1,8+y,3,2,"47e5dc" if role=="主角" else HONEY)
			rect(im,x+j-1,8+y,1,1,"ffffdc")
		rect(im,x,11+y,2,1,"ffe5ae")
	match role:
		"主角","rifle":
			rect(im,x-5,2+y,10,6,INK)
			rect(im,x-4,2+y,8,1,STEEL)
			rect(im,x-4,3+y,2,3,color)
			rect(im,x-5,6+y,10,1,HONEY)
			rect(im,x-7,7+y,14,1,INK)
			rect(im,x-6,3+y,2,3,"fa683a")
		"otto":
			rect(im,x-5,5+y,11,3,"df8326")
			rect(im,x-3,3+y,7,3,HONEY)
			rect(im,x-6,7+y,13,1,"9b461f")
			rect(im,x,5+y,3,3,"fff8b9")
			rect(im,x-3,12+y,8,3,"e4c18f")
			rect(im,x-2,13+y,5,3,"fff0c0")
		"finn","nurse":
			rect(im,x-6,5+y,12,3,color)
			rect(im,x-4,3+y,8,3,light)
			rect(im,x-6,6+y,2,7,light)
			rect(im,x-6,7+y,13,1,light)
			if role=="nurse":
				rect(im,x,4+y,1,3,"ce3629")
				rect(im,x-1,5+y,3,1,"ce3629")
		_:
			rect(im,x-5,5+y,10,3,STONE)
			rect(im,x-4,4+y,8,2,STEEL)
			rect(im,x-6,6+y,12,2,light)
			rect(im,x-5,11+y,9,3,"964823")
			rect(im,x-4,12+y,9,1,HONEY)
	if back:
		rect(im,x-4,15+y,8,6,"69362a")
		rect(im,x-3,16+y,6,1,HONEY)
	if role=="dog":
		im.fill(Color.TRANSPARENT)
		for j in [-1,1]:
			var leg=14+j*7
			rect(im,leg,21,3,7,STEEL)
			rect(im,leg+j*step,27,5,2,HONEY)
			rect(im,leg-1,22,5,2,"b46024")
		rect(im,6,15,18,8,STONE)
		rect(im,7,15,16,2,HONEY)
		rect(im,8,17,13,3,STEEL)
		rect(im,4,13,2,6,"da5925")
		rect(im,2,11,3,4,STEEL)
		rect(im,19,10,7,10,"ac5325")
		rect(im,18,7,3,7,STEEL)
		rect(im,24,8,2,5,HONEY)
		rect(im,20,12,7,2,"ff4a2d")
		rect(im,22,15,7,4,"cc7929")
		rect(im,25,16,4,2,INK)
		for j in 3: rect(im,10+j*3,16,1,5,INK)
	var out=im.duplicate()
	for i in range(1,31):
		for j in range(1,31):
			if im.get_pixel(i,j).a==0.: continue
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if im.get_pixel(i+d.x,j+d.y).a==0.: out.set_pixel(i+d.x,j+d.y,Color(INK))
			if hurt: out.set_pixel(i,j,Color("ffe2bb"))
	atlas[key]=ImageTexture.create_from_image(out)
	return atlas[key]
