extends CanvasLayer
const Page=preload("res://ink.gd")
const GOLD=Color("ffdb97")
const PAPER=Color("f5f6ed")
const AQUA=Color("77f4dc")
const BASE=Color("071a26ee")
const DIM=Color("b4ccc9")
const ROLES=["Span","Guard","Bolt","Drop","Fly","Drone"]
const HELP=["Lay a 16 m path. Draw from left to right.","Raise a solid wall to block enemy fire.","Launch a solid shot. Tap FIRE to reuse it.","Drop a physical object into the world.","Ride your sketch. Look up and move to climb.","A flying ally that fires at nearby eyes."]
var game
var home
var hud
var book
var pad
var preview
var spin
var tip
var tag
var goal
var health
var caption
var reticle
var compass
var role=0
var knobs=[]
var nub
var wheel
var launch
var action
var controls=[]
var root
var mode_buttons=[]
var resume
var sound
var quality
var shape
var book_frame
var page_info
var best

func rect(parent,pos,s):
	var c=Control.new()
	parent.add_child(c)
	c.position=pos
	c.size=s
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return c

func fill(parent):
	var c=rect(parent,Vector2.ZERO,Vector2.ZERO)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

func skin(bg,edge=Color.TRANSPARENT,rounding=12):
	var box=StyleBoxFlat.new()
	box.bg_color=bg
	box.set_corner_radius_all(rounding)
	box.border_color=edge
	box.set_border_width_all(1)
	return box

func panel(parent,pos,s,bg=BASE,edge=Color("4f706e"),rounding=12):
	var p=Panel.new()
	parent.add_child(p)
	p.position=pos
	p.size=s
	p.add_theme_stylebox_override("panel",skin(bg,edge,rounding))
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return p

func label(parent,txt,pos,s,f=21,col=PAPER,align=0):
	var l=Label.new()
	parent.add_child(l)
	l.position=pos
	l.size=s
	l.text=txt
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",f)
	l.add_theme_color_override("font_color",col)
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,.64))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func button(parent,txt,pos,s,fn,accent=false,r=12):
	var b=Button.new()
	parent.add_child(b)
	b.position=pos
	b.size=s
	b.text=txt
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",21)
	b.add_theme_color_override("font_color",BASE if accent else PAPER)
	b.add_theme_color_override("font_hover_color",GOLD)
	b.add_theme_color_override("font_pressed_color",BASE)
	b.add_theme_stylebox_override("normal",skin(AQUA if accent else BASE,AQUA if accent else Color("668588"),r))
	b.add_theme_stylebox_override("hover",skin(Color("1f4a52"),AQUA,r))
	b.add_theme_stylebox_override("pressed",skin(GOLD,GOLD,r))
	b.pressed.connect(fn)
	return b

func setup(g):
	game=g
	root=Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	home=fill(root)
	var card=panel(home,Vector2(68,47),Vector2(468,626),Color("061923ed"),Color("5a817a"),24)
	label(card,"T H E   U N M A K I N G     /     0 1",Vector2(37,30),Vector2(395,38),18,GOLD)
	label(card,"POIRIX",Vector2(30,56),Vector2(400,121),100)
	label(card,"Draw a way across the sea.",Vector2(38,173),Vector2(402,36),23,DIM)
	resume=button(card,"Continue",Vector2(36,235),Vector2(395,65),game.resume_game,true)
	for i in 3:
		mode_buttons.append(button(card,["Story   /   The broken crossing","Creative   /   Free build","Arena   /   Endless tide"][i],Vector2(36,311+72*i),Vector2(395,61),game.begin.bind(i)))
	sound=button(card,"Audio on",Vector2(36,536),Vector2(170,56),game.toggle_audio)
	quality=button(card,"Balanced",Vector2(216,536),Vector2(215,56),game.toggle_quality)
	best=label(home,"",Vector2.ZERO,Vector2(400,44),19,GOLD,2)
	hud=fill(root)
	var info=panel(hud,Vector2(54,25),Vector2(498,94))
	tag=label(info,"",Vector2(20,8),Vector2(465,30),17,AQUA)
	goal=label(info,"",Vector2(20,40),Vector2(465,40),22)
	health=label(hud,"",Vector2(64,125),Vector2(480,40),22,GOLD)
	reticle=label(hud,"+",Vector2.ZERO,Vector2(44,44),29,PAPER,1)
	compass=label(hud,"",Vector2.ZERO,Vector2(220,55),19,GOLD,1)
	compass.add_theme_constant_override("outline_size",5)
	caption=label(hud,"",Vector2.ZERO,Vector2(538,94),21,PAPER,1)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_constant_override("outline_size",6)
	caption.add_theme_color_override("font_outline_color",Color("09111b"))
	wheel=panel(hud,Vector2.ZERO,Vector2(188,188),Color("071a2677"),Color("eafdf59a"),94)
	nub=panel(wheel,Vector2(60,60),Vector2(68,68),Color("ebfff4a0"),PAPER,34)
	controls.append(button(hud,"II",Vector2.ZERO,Vector2(72,64),game.pause_game))
	controls.append(button(hud,"JUMP",Vector2.ZERO,Vector2(104,94),game.jump,false,48))
	launch=button(hud,"FIRE",Vector2.ZERO,Vector2(116,116),game.shoot,false,58)
	controls.append(launch)
	controls.append(button(hud,"DRAW",Vector2.ZERO,Vector2(142,142),game.open_book,true,71))
	action=button(hud,"",Vector2.ZERO,Vector2(244,62),game.interact,true)
	controls.append(action)
	controls.append(button(hud,"Undo",Vector2.ZERO,Vector2(114,60),game.erase))
	book=fill(root)
	var veil=panel(book,Vector2.ZERO,Vector2.ZERO,Color("03131ccf"),Color.TRANSPARENT,0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter=Control.MOUSE_FILTER_STOP
	book_frame=panel(book,Vector2.ZERO,Vector2(1160,654),BASE,Color("658e89"),20)
	var f=book_frame
	label(f,"O R I G I N    /    SKETCHBOOK",Vector2(30,18),Vector2(645,57),24,GOLD)
	button(f,"Close",Vector2(1000,19),Vector2(131,55),game.close_book)
	pad=Page.new()
	f.add_child(pad)
	pad.position=Vector2(28,93)
	pad.size=Vector2(704,434)
	pad.changed.connect(update_preview)
	for i in 6:
		knobs.append(button(f,ROLES[i],Vector2(753+(i%3)*128,93+floor(i/3.0)*73),Vector2(119,63),select.bind(i)))
	var holder=SubViewportContainer.new()
	f.add_child(holder)
	holder.position=Vector2(754,250)
	holder.size=Vector2(375,193)
	holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
	preview=SubViewport.new()
	preview.size=Vector2i(375,193)
	preview.transparent_bg=true
	preview.own_world_3d=true
	holder.add_child(preview)
	var camera=Camera3D.new()
	preview.add_child(camera)
	camera.position.z=5
	camera.fov=43
	var lamp=DirectionalLight3D.new()
	preview.add_child(lamp)
	lamp.rotation_degrees=Vector3(-25,-30,0)
	lamp.light_energy=2
	spin=Node3D.new()
	preview.add_child(spin)
	tip=label(f,"",Vector2(755,440),Vector2(372,88),21,DIM,1)
	tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button(f,"Undo",Vector2(29,555),Vector2(138,68),pad.undo)
	button(f,"Clear",Vector2(179,555),Vector2(138,68),pad.undo.bind(true))
	button(f,"Auto detect",Vector2(331,555),Vector2(190,68),auto_role)
	page_info=label(f,"",Vector2(530,552),Vector2(197,72),18,GOLD,1)
	button(f,"Materialize",Vector2(754,552),Vector2(375,72),game.cast,true)
	root.resized.connect(layout)
	layout()
	hud.hide()
	book.hide()

func layout():
	var s=root.size
	home.get_child(0).position.y=(s.y-626)/2
	best.position=s-Vector2(456,74)
	reticle.position=s/2-Vector2(22,22)
	caption.position=Vector2((s.x-538)/2,s.y-190)
	wheel.position=Vector2(78,s.y-246)
	controls[0].position=Vector2(s.x-122,28)
	controls[1].position=s-Vector2(171,293)
	controls[2].position=s-Vector2(343,154)
	controls[3].position=s-Vector2(195,177)
	controls[4].position=Vector2((s.x-244)/2,s.y-84)
	controls[5].position=Vector2(s.x-252,30)
	book_frame.position=(s-book_frame.size)/2

func auto_role():
	var paths=pad.contours()
	if paths.is_empty(): return
	var bounds=Rect2()
	for path in paths:
		for p in path: bounds=bounds.expand(p)
	select(0 if bounds.size.x>bounds.size.y*1.7 else (1 if bounds.size.y>bounds.size.x*1.35 else 2))

func select(i):
	role=i
	for j in 6:
		knobs[j].add_theme_stylebox_override("normal",skin(Color("23635e") if i==j else BASE,AQUA if i==j else Color("537272")))
	tip.text=HELP[i]
	update_preview()

func update_preview():
	if is_instance_valid(shape): shape.queue_free()
	shape=null
	var paths=pad.contours()
	page_info.text="%d / 12 strokes"%pad.lines.size()
	if paths.is_empty(): return
	shape=Page.form(paths,role,game.coast.ink,true)
	spin.add_child(shape)
	shape.scale=Vector3.ONE*[.35,.89,3.6,1.8,.78,2.5][role]

func _process(delta):
	if book and book.visible: spin.rotation.y=sin(Time.get_ticks_msec()*.0015)*.91
