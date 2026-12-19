extends CanvasLayer
const GOLD="ffcf83"
const JADE="92dfce"
const INK="0c1822f5"
var root=Control.new()
var tags=Control.new()
var modal=ColorRect.new()
var title
var task
var roster
var actions
var history
var combat
var dialogue=""
var sheet
var g
var shade
var guide
var pause_filter
var screen_copy
var tools
var book
var minimap
const ACTION="67f692"
const BONUS="ffae50"
const MOVE="56ceff"
const AMMO="d4abff"
var resources
var navigation
var close_button
var ribbon
var footer
var finish
var dock
var large=false
var scale_switch
var expanded=false
var counter
var unread=0
var history_start=0

func style(bg,border="826543",margin=10):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(bg)
	s.border_color=Color(border)
	s.set_border_width_all(1)
	s.shadow_color=Color("00000061")
	s.shadow_size=3
	s.set_corner_radius_all(7)
	s.content_margin_left=margin
	s.content_margin_right=margin
	s.content_margin_top=margin*.65
	s.content_margin_bottom=margin*.65
	return s

func panel(parent,anchor,offset,width):
	var p=PanelContainer.new()
	parent.add_child(p)
	p.set_anchors_preset(anchor)
	p.offset_left=offset.x
	p.offset_top=offset.y
	p.offset_right=offset.x+width
	p.offset_bottom=offset.y
	p.custom_minimum_size.x=width
	p.add_theme_stylebox_override("panel",style(INK))
	var v=VBoxContainer.new()
	p.add_child(v)
	return v

func spacer(parent):
	var empty=Control.new()
	empty.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(empty)

func label(parent,msg,size=16,color="eee6cc"):
	var l=Label.new()
	l.text=msg
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	parent.add_child(l)
	return l

func button(parent,msg,fn,disabled=false):
	var b=Button.new()
	b.text=msg
	if parent==actions or parent==tools:
		b.custom_minimum_size.y=78 if parent==actions else 49
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape=Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	b.disabled=disabled
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",22 if parent==actions else 19 if parent==tools or parent==ribbon else 18)
	b.add_theme_color_override("font_color",Color("fff0ce"))
	b.add_theme_stylebox_override("normal",style("203843","4b696e"))
	b.add_theme_stylebox_override("hover",style("57432e",GOLD))
	b.add_theme_stylebox_override("pressed",style("845839"))
	b.add_theme_stylebox_override("disabled",style("151f28","2b3940"))
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func clear(parent):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	root.theme=Theme.new()
	root.theme.default_font=font
	shade=ColorRect.new()
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.material=ShaderMaterial.new()
	shade.material.shader=preload("res://sneak.gdshader")
	shade.hide()
	guide=load("res://Runtime/TacticalGuide.cs").new()
	root.add_child(guide)
	guide.Attach(g.camera,tags)
	root.add_child(tags)
	tags.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tags.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var header=panel(root,Control.PRESET_TOP_LEFT,Vector2(20,20),440)
	header.add_theme_constant_override("separation",8)
	title=label(header,"",27,GOLD)
	task=label(header,"",19,JADE)
	task.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ribbon=row(header)
	navigation=row(header)
	var mapbox=panel(root,Control.PRESET_TOP_RIGHT,Vector2(-304,20),284)
	minimap=Control.new()
	minimap.custom_minimum_size=Vector2(262,94)
	mapbox.add_child(minimap)
	minimap.draw.connect(draw_map)
	minimap.gui_input.connect(map_click)
	roster=panel(root,Control.PRESET_TOP_RIGHT,Vector2(-304,138),284)
	book=panel(root,Control.PRESET_BOTTOM_LEFT,Vector2(20,-402),324)
	var head=row(book)
	head.add_theme_constant_override("separation",5)
	counter=label(head,"记录",18,GOLD)
	counter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(head,"最新",latest)
	button(head,"展开",resize_book)
	button(head,"收起",fold)
	history=RichTextLabel.new()
	history.custom_minimum_size=Vector2(302,99)
	history.add_theme_font_size_override("normal_font_size",18)
	history.add_theme_color_override("default_color",Color("e7e0ca"))
	history.scroll_following=true
	book.add_child(history)
	history.get_v_scroll_bar().value_changed.connect(older_history)
	var base=panel(root,Control.PRESET_CENTER_BOTTOM,Vector2(-700,-226),1400)
	base.get_parent().add_theme_stylebox_override("panel",style(INK,"977344",13))
	dock=row(base)
	dock.add_theme_constant_override("separation",16)
	footer=VBoxContainer.new()
	footer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	footer.add_theme_constant_override("separation",9)
	dock.add_child(footer)
	combat=label(footer,"",21,JADE)
	resources=row(footer)
	resources.hide()
	tools=row(footer)
	actions=row(footer)
	finish=button(dock,"结束回合\n[ 空格 ]",func(): g.tactics.advance())
	finish.custom_minimum_size=Vector2(173,130)
	finish.add_theme_font_size_override("font_size",23)
	finish.add_theme_stylebox_override("normal",style("704325","efba6c",14))
	finish.add_theme_stylebox_override("hover",style("a86732","ffe2a5",14))
	finish.hide()
	screen_copy=BackBufferCopy.new()
	screen_copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	root.add_child(screen_copy)
	screen_copy.hide()
	pause_filter=ColorRect.new()
	root.add_child(pause_filter)
	pause_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_filter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pause_filter.material=ShaderMaterial.new()
	pause_filter.material.shader=preload("res://pause.gdshader")
	pause_filter.hide()
	root.add_child(modal)
	modal.color=Color("060e16b8")
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center=CenterContainer.new()
	modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame=PanelContainer.new()
	center.add_child(frame)
	frame.add_theme_stylebox_override("panel",style("112128fa","ba9156",26))
	var sc=ScrollContainer.new()
	sc.custom_minimum_size=Vector2(945,530)
	var contents=VBoxContainer.new()
	frame.add_child(contents)
	var top=row(contents)
	spacer(top)
	close_button=button(top,"关闭   ×",func():g.close())
	close_button.custom_minimum_size=Vector2(112,44)
	close_button.add_theme_font_size_override("font_size",21)
	close_button.add_theme_stylebox_override("normal",style("573032","cc8766"))
	contents.add_child(sc)
	sheet=VBoxContainer.new()
	sheet.custom_minimum_size.x=920
	sheet.add_theme_constant_override("separation",9)
	sc.add_child(sheet)
	modal.visibility_changed.connect(func():
		if modal.visible: sheet.get_parent().scroll_vertical=0)
	modal.hide()

func toggle_scale():
	large=not large
	get_window().content_scale_size=Vector2i(1248,780) if large else Vector2i(1440,900)
	var bar=dock.get_parent().get_parent()
	var width=1208 if large else 1400
	bar.custom_minimum_size.x=width
	bar.offset_left=-width/2.
	bar.offset_right=width/2.
	finish.custom_minimum_size.x=155 if large else 173
	if is_instance_valid(scale_switch): scale_switch.text="标准 F2" if large else "放大 F2"

var replies=[]
func reply(title,callback,advance):
	replies.append(callback)
	return g.scenes.Choice(title,replies.size()-1,advance)

func select_reply(index):
	var callback=replies[index]
	replies.clear()
	g.close()
	callback.call()

func scene(heading,body,motion=""):
	replies.clear()
	dialogue=heading+"    "+motion+"    "+body
	g.scenes.ShowScene(g.scene_id,heading,body,motion,false)

func show_page(heading,body):
	dialogue="" if heading.begins_with("装备") or heading.begins_with("搜索") or heading.begins_with("调查") or heading.begins_with("千囱") or heading.begins_with("雾港") else heading+"    "+body
	close_button.get_parent().visible=heading.begins_with("装备") or heading.begins_with("搜索")
	sheet.get_parent().custom_minimum_size.y=656 if heading.begins_with("装备") or heading.begins_with("搜索") or heading.begins_with("调查") else 500 if heading.begins_with("千囱") else 385
	modal.show()
	clear(sheet)
	sheet.get_parent().scroll_vertical=0
	if not close_button.get_parent().visible: label(sheet,"R I V E T    S T R E E T     /     零 号 死 账",13,GOLD)
	label(sheet,heading,27)
	var desc=label(sheet,body,20,JADE)
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(HSeparator.new())

func option(msg,fn):
	if g.scenes.Active: return reply(msg,choose.bind(msg,fn,dialogue),false)
	return button(sheet,msg,choose.bind(msg,fn,dialogue))

func choose(msg,fn,text):
	if not text.is_empty() and not g.creating:
		g.record(text+"\n› "+msg,"剧情")
	fn.call()

func health(parent,hp,cap,enemy=false):
	var bar=ProgressBar.new()
	parent.add_child(bar)
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.max_value=max(1,cap)
	bar.value=hp
	bar.show_percentage=false
	bar.custom_minimum_size.y=9 if enemy else 14
	bar.add_theme_stylebox_override("background",style("330f20","632332",0))
	bar.add_theme_stylebox_override("fill",style("ff304f" if enemy else "ff3759","ff8c83",0))
	return bar

func enemy_health(tag,hp):
	var bar=tag.get_node_or_null("Life")
	if bar==null:
		bar=health(tag,hp,hp,true)
		bar.name="Life"
		tag.custom_minimum_size=Vector2(118,42)
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_left=4
		bar.offset_right=-4
		bar.offset_top=-11
		bar.offset_bottom=-2
		for state in ["normal","hover","pressed","disabled"]:
			var box=style("321620" if state!="hover" else "793932","a95350",7)
			box.content_margin_bottom=14
			tag.add_theme_stylebox_override(state,box)
	bar.value=hp

func badge(parent,msg,col,available,small=false):
	var l=label(parent,msg,16 if small else 21,col if available else "90959a")
	var bg=style("0d2129" if available else "151b23",col if available else "35414c",3 if small else 8)
	bg.content_margin_top=1 if small else 4
	bg.content_margin_bottom=1 if small else 4
	l.add_theme_stylebox_override("normal",bg)
	return l

func points(parent,act,bonus,steps,small=false):
	parent.add_theme_constant_override("separation",4 if small else 10)
	badge(parent,("◆ " if small else "◆ 行动 ")+str(int(act)),ACTION,act,small)
	badge(parent,("● " if small else "● 附赠 ")+str(int(bonus)),BONUS,bonus,small)
	badge(parent,("移动 " if small else "移动 ")+str(steps)+("格" if small else " 格"),MOVE,steps>0,small)

func tag(msg,col,fn):
	var b=button(tags,msg,fn)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_color_override("font_color",Color(col))
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",style("0b151eee","966842",7))
	return b
func row(parent):
	var box=HBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	parent.add_child(box)
	return box

func load_history():
	history_start=max(0,g.s.history.size()-200)
	history.text="\n".join(g.s.history.slice(history_start))

func older_history(value):
	if value>1 or history_start<=0 or not history.visible or history.get_v_scroll_bar().max_value<=history.size.y: return
	history.scroll_following=false
	var bottom=history.get_v_scroll_bar().max_value
	history_start=max(0,history_start-200)
	history.text="\n".join(g.s.history.slice(history_start))
	var bar=history.get_v_scroll_bar()
	bar.set_deferred("value",max(2,bar.max_value-bottom))

func latest():
	history.show()
	book.get_parent().offset_top=-568 if expanded else -402
	book.get_child(0).get_child(3).text="收起"
	history.scroll_following=true
	history.scroll_to_line(max(0,history.get_line_count()-1))
	unread=0
	counter.text="记录"

func feed(msg):
	var bar=history.get_v_scroll_bar()
	var near=bar.value+bar.page>=bar.max_value-8 and history.visible
	history.scroll_following=near
	if near and g.s.history.size()-history_start>400: load_history()
	else: history.add_text("\n"+msg)
	if near: unread=0
	else: unread+=1
	counter.text="记录"+("  +%d"%unread if unread else "")

func resize_book():
	book.get_child(0).get_child(3).text="收起"
	expanded=not expanded
	book.get_parent().custom_minimum_size.x=475 if expanded else 324
	history.custom_minimum_size.x=453 if expanded else 302
	history.show()
	history.custom_minimum_size.y=265 if expanded else 99
	book.get_parent().offset_top=-568 if expanded else -402
	book.get_parent().reset_size()
	book.get_child(0).get_child(2).text="缩小" if expanded else "展开"

func fold():
	history.visible=not history.visible
	book.get_child(0).get_child(3).text="收起" if history.visible else "打开"
	book.get_parent().offset_top=(-568 if expanded else -402) if history.visible else -300
	book.get_parent().reset_size()

func draw_map():
	if not g or not g.data: return
	var unit=minimap.size/Vector2(g.data.width,g.data.height)
	minimap.draw_rect(Rect2(Vector2.ZERO,minimap.size),Color("192f37"))
	for b in g.data.blocks: minimap.draw_rect(Rect2((Vector2(b[0],b[1])-Vector2(.5,.5))*unit,Vector2(b[2],b[3])*unit),Color("0a141e"))
	for id in g.points:
		var c="edc582"
		if id in g.enemies or id in g.data.get("squad",{}): c="fa654a"
		elif id in ["dock","tent","clinic","exit"]: c="50c6ff"
		elif id.begins_with("dead"): c="927264"
		minimap.draw_circle(Vector2(g.points[id])*unit,2.6,Color(c))
	for a in g.team: minimap.draw_circle(Vector2(a.position.x,a.position.z)*unit,3.1,Color(JADE))
	minimap.draw_arc(Vector2(g.focus.x,g.focus.z)*unit,10,0,TAU,24,Color.WHITE,1.)

func map_click(e):
	if e is InputEventMouseButton and e.pressed and not g.busy:
		var p=e.position/minimap.size
		g.focus=Vector3(p.x*g.data.width,0,p.y*g.data.height)
		g.follow=false
func glyph(msg,col):
	var im=Image.create(24,24,false,Image.FORMAT_RGBA8)
	var color=Color(col)
	var pixels=[]
	if "血清" in msg:
		pixels=["  ##  ","  ##  ","######","######","  ##  ","  ##  "]
	elif msg.begins_with("1 "):
		pixels=["  #   ","######","##### "," # #  "," ##   ","##    "]
	elif msg.begins_with("2 "):
		pixels=["     #","    ##","   ## ","# ##  "," ##   ","#  #  "]
	elif "装填" in msg or "排障" in msg:
		pixels=[" #  # "," #  # ","## ## ","## ## ","## ## ","## ## "]
	elif "防守" in msg:
		pixels=["  ##  ","######","##  ##","##  ##"," #### ","  ##  "]
	else:
		pixels=["   #  ","  ##  "," #### ","####  ","  #   "," #    "]
	for y in pixels.size():
		for x in 6:
			if pixels[y][x]=="#": im.fill_rect(Rect2i(3+3*x,3+3*y,3,3),color)
	return ImageTexture.create_from_image(im)
