extends RefCounted
# Pixel costume layers. Feet at row 67, all poses share the same pivot.
static var atlas={}
const INK="141421"
const BRASS="bc712f"
const GOLD="ffd477"
const STEEL="8694aa"
const LEATHER="633529"
const DARK="302632"
const SKIN="ea9c66"
const COAT={
	"主角":["0e3a4c","116675","31aaa6","85e4ce"],
	"otto":["512b26","9b4f29","dc8537","ffc662"],
	"greg":["4b2533","7b363c","b85238","ed8952"],
	"finn":["1f3938","366649","6f9f51","bbe478"],
	"nurse":["574861","997f8f","e9cdb5","fff6d6"],
	"veteran":["393135","645441","918055","e8ba73"],
	"thug":["511d32","94243b","d94232","ff8557"],
	"rifle":["441d35","87273b","ca3740","ff775e"]
}

static func rect(im,x,y,w,h,col):
	im.fill_rect(Rect2i(x,y,w,h),Color(col))

# Tapered runs let limbs bend without rotating the pixels.
static func strip(im,x,y,w,end_x,end_y,end_w,col):
	for i in range(y,end_y+1):
		var f=float(i-y)/max(1,end_y-y)
		rect(im,roundi(lerpf(x,end_x,f)),i,roundi(lerpf(w,end_w,f)),1,col)

static func portrait(role):
	var key="portrait"+role
	if not atlas.has(key):
		atlas[key]=ImageTexture.create_from_image(frame(role).get_image().get_region(Rect2i(15,1,34,34)))
	return atlas[key]

static func frame(role,step=0,low=false,aim=false,back=false,gun="",hurt=false):
	var key=str([role,step,low,aim,back,gun,hurt])
	if atlas.has(key): return atlas[key]
	var im=Image.create(64,72,false,Image.FORMAT_RGBA8)
	var c=COAT.get(role,COAT.thug)
	var metal=role in ["greg","thug","veteran"]
	var longcoat=role in ["主角","rifle","nurse"]
	var dip=(8 if low else 0)+(1 if step else 0)
	var x=31+(3 if low else 0)
	var y=36+dip
	var head=x+(3 if low else 1)
	if longcoat: strip(im,x-7,y-2,13,x-13,y+14,21,c[0])
	for j in [-1,1]:
		var foot=30+6*j+step*j*3
		var knee=foot+(6 if low and j>0 else -1)
		var bottom=66-(4 if step*j>0 else 0)
		var bend=bottom-14
		strip(im,x-4+3*j,y,8,knee-3,bend,6,INK)
		strip(im,x-3+3*j,y,6,knee-2,bend,4,"373549")
		strip(im,x-3+3*j,y+1,2,knee-2,bend-1,1,"59556a")
		strip(im,knee-3,bend,6,foot-2,bottom-2,5,DARK)
		strip(im,knee-2,bend,3,foot-2,bottom-2,2,"774334")
		rect(im,knee-3,bend,6,2,"9c5936")
		rect(im,knee-2,bend,2,1,GOLD)
		rect(im,foot-3,bottom-3,6,3,DARK)
		rect(im,foot-3,bottom-1,8,2,INK)
		rect(im,foot-2,bottom-2,6,1,"94604c")
		rect(im,foot-3,bottom-4,5,1,BRASS)
	if longcoat:
		strip(im,x-7,y,7,x-14,y+15,5,c[1])
		strip(im,x-7,y,2,x-14,y+14,2,c[2])
		rect(im,x-14,y+14,6,1,GOLD)
		strip(im,x+2,y,5,x+6,y+11,4,c[1])
		rect(im,x+6,y+11,4,1,BRASS)
	if role=="otto":
		rect(im,x-14,y-16,7,18,LEATHER)
		rect(im,x-13,y-17,3,18,BRASS)
		for t in [-15,-10,-2]: rect(im,x-14,y+t,7,1,GOLD)
	strip(im,x-9,y-16,18,x-6,y-2,13,c[0])
	strip(im,x-8,y-16,14,x-5,y,10,c[1])
	strip(im,x-7,y-16,6,x-5,y-3,3,c[2])
	strip(im,x-6,y-17,11,x+1,y-8,2,INK)
	strip(im,x-3,y-17,6,x+1,y-10,1,"efcf9c")
	strip(im,x-8,y-16,3,x-1,y-8,1,c[3])
	strip(im,x+6,y-15,3,x-6,y-2,3,LEATHER)
	strip(im,x+6,y-15,1,x-6,y-2,1,BRASS)
	for i in 3: rect(im,x+2,y-10+i*3,1,1,GOLD)
	rect(im,x-7,y-2,15,3,DARK)
	rect(im,x-7,y-2,15,1,"a45a33")
	rect(im,x,y-2,4,3,GOLD)
	rect(im,x+1,y-1,2,1,LEATHER)
	rect(im,x-7,y-1,5,5,LEATHER)
	rect(im,x-7,y-1,5,2,BRASS)
	rect(im,x-5,y,1,1,GOLD)
	if back:
		rect(im,x-6,y-16,12,13,LEATHER)
		rect(im,x-5,y-15,10,4,"a85a30")
		rect(im,x-6,y-12,12,1,GOLD)
		rect(im,x-1,y-12,2,4,BRASS)
	for j in [-1,1]:
		var shoulder=x+8*j
		var elbow=x+10*j-step*j
		var hand=x+j*(9+step*2)
		var lift=aim and j>0
		strip(im,shoulder-3,y-15,6,elbow-2,y-7,5,c[0])
		strip(im,shoulder-3,y-15,4,elbow-2,y-7,2,c[2])
		strip(im,shoulder-2,y-16,5,shoulder-4,y-12,8,BRASS if metal else c[1])
		rect(im,shoulder-2,y-16,4,1,GOLD if metal else c[3])
		rect(im,shoulder-4,y-12,8,1,GOLD if metal else c[2])
		if lift:
			hand=x+16
			rect(im,shoulder,y-13,9,5,c[1])
			rect(im,shoulder,y-13,9,1,c[3])
		else:
			strip(im,elbow-3,y-7,6,hand-2,y,4,LEATHER if not metal else BRASS)
			strip(im,elbow-2,y-7,2,hand-2,y,1,"a5633b" if not metal else GOLD)
			rect(im,hand-2,y-2,5,1,GOLD)
		var wrist=y-13 if lift else y
		rect(im,hand-2,wrist,5,4,DARK)
		rect(im,hand-1,wrist,3,1,SKIN if not metal else GOLD)
		if j==1 and role not in ["nurse","thug","veteran"]:
			var length=9 if gun=="铆钉手枪" or gun=="" else 15
			if lift:
				length=min(length,62-hand)
				rect(im,hand-2,wrist-2,length+2,3,INK)
				rect(im,hand-1,wrist-2,length,1,STEEL)
				rect(im,hand+length-2,wrist-2,1,3,GOLD)
			else:
				strip(im,hand,wrist,4,hand+4,wrist+length,3,INK)
				strip(im,hand,wrist,1,hand+4,wrist+length,1,STEEL)
				rect(im,hand,wrist+2,5,2,BRASS)
				rect(im,hand+3,wrist+length-2,4,1,GOLD)
	var neck=y-18
	var scarf="ca3827" if role in ["主角","finn"] else c[0]
	strip(im,x-6,neck,12,x-3,neck+3,8,scarf)
	rect(im,x-6,neck,11,1,"ff8143" if role in ["主角","finn"] else GOLD)
	if role in ["主角","finn"]:
		strip(im,x-7,neck+1,4,x-15,neck+6,5,scarf)
		rect(im,x-15,neck+5,5,1,"f46136")
	var h=neck-10
	rect(im,head-5,h,10,8,"552b29")
	strip(im,head-4,h+6,9,head-1,h+9,5,"994f36")
	if not back:
		rect(im,head-2,h+2,7,5,SKIN)
		rect(im,head+1,h+6,4,2,"ffca86")
		rect(im,head-5,h+3,10,3,INK)
		for lens in [-2,3]:
			rect(im,head+lens,h+3,3,2,"4ae5de" if role=="主角" else GOLD)
			rect(im,head+lens,h+3,1,1,"fff8d6")
		rect(im,head+1,h+7,3,1,LEATHER)
		rect(im,head-5,h+5,2,2,BRASS)
	match role:
		"主角","rifle":
			strip(im,head-6,h-6,11,head-5,h+1,10,"202534")
			rect(im,head-5,h-6,9,1,STEEL)
			rect(im,head-4,h-5,2,4,c[1])
			rect(im,head-5,h-1,10,2,BRASS)
			rect(im,head-4,h-1,7,1,GOLD)
			rect(im,head-8,h+1,17,2,INK)
			rect(im,head-7,h+1,14,1,STEEL)
			strip(im,head-8,h-5,2,head-6,h,1,"ff6531")
		"otto":
			strip(im,head-3,h-4,6,head-6,h+1,13,"d78025")
			rect(im,head-7,h+1,15,2,LEATHER)
			rect(im,head-3,h-3,5,1,GOLD)
			rect(im,head,h-2,5,5,BRASS)
			rect(im,head+1,h-1,3,3,"fff9bb")
			if not back:
				strip(im,head-4,h+6,10,head,h+13,3,"c29668")
				strip(im,head-3,h+7,8,head,h+11,3,"ffe4a9")
				rect(im,head+1,h+8,3,1,LEATHER)
		"finn","nurse":
			strip(im,head-3,h-4,6,head-7,h+1,13,c[2])
			rect(im,head-7,h+1,14,2,c[3])
			strip(im,head-7,h+1,4,head-8,h+10,6,c[1])
			if role=="nurse":
				rect(im,head,h-3,2,5,"bb3429")
				rect(im,head-2,h-1,6,1,"bb3429")
		_:
			strip(im,head-4,h-3,8,head-6,h+2,12,DARK)
			rect(im,head-4,h-2,7,1,STEEL)
			rect(im,head-6,h+1,13,2,c[2])
			if not back:
				strip(im,head-4,h+6,10,head-1,h+10,6,BRASS)
				rect(im,head-2,h+6,7,1,GOLD)
				for i in 3: rect(im,head+i*2,h+7,1,2,DARK)
	if role=="dog":
		var body=Image.create(32,32,false,Image.FORMAT_RGBA8)
		for j in [-1,1]:
			var leg=14+j*7
			rect(body,leg,21,3,7,STEEL)
			rect(body,leg+j*step,27,5,2,GOLD)
			rect(body,leg-1,22,5,2,"b46024")
		rect(body,6,15,18,8,DARK)
		rect(body,7,15,16,2,GOLD)
		rect(body,8,17,13,3,STEEL)
		rect(body,4,13,2,6,"da5925")
		rect(body,2,11,3,4,STEEL)
		rect(body,19,10,7,10,"ac5325")
		rect(body,18,7,3,7,STEEL)
		rect(body,24,8,2,5,GOLD)
		rect(body,20,12,7,2,"ff4a2d")
		rect(body,22,15,7,4,"cc7929")
		rect(body,25,16,4,2,INK)
		for j in 3: rect(body,10+j*3,16,1,5,INK)
		body.resize(64,64,Image.INTERPOLATE_NEAREST)
		im.blit_rect(body,Rect2i(0,0,64,64),Vector2i(0,8))
	var out=im.duplicate()
	for i in range(1,63):
		for j in range(1,71):
			if im.get_pixel(i,j).a==0.: continue
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if im.get_pixel(i+d.x,j+d.y).a==0.: out.set_pixel(i+d.x,j+d.y,Color(INK))
			if hurt: out.set_pixel(i,j,Color("ffe2bb"))
	atlas[key]=ImageTexture.create_from_image(out)
	return atlas[key]
