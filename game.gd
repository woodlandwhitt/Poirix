extends Node3D
const Ink=preload("res://ink.gd")
const SAVE="user://harbor.cfg"
const GATE=Vector3(0,0,-22)
const PEOPLE=[Vector3(-4,0,-11),Vector3(4,0,-18)]
const NAMES=["Mara","Finn"]
const TIPS=["The bridge washed out! Draw a wide path across the channel.","The lamp is out. Fire at the red eyes before they swarm us!"]
var coast
var ui
var player=CharacterBody3D.new()
var camera=Camera3D.new()
var hand=Node3D.new()
var game_nodes=Node3D.new()
var mode=-1
var live=false
var playing=false
var hp=100
var wave=0
var kills=0
var record=0
var saved=0
var won=false
var people=[]
var enemies=[]
var hazards=[]
var made=[]
var shots=[]
var ammo=[]
var wings
var drone
var reload_time=0.0
var aim
var checkpoint=Vector3(0,1,13)
var move_id=-1
var view_id=-1
var stick=Vector2.ZERO
var walk=Vector2.ZERO
var clock=0.0
var cooldown=0.0
var msg_time=0.0
var invuln=0.0
var shake=0.0
var quality=0
var muted=false
var cues={}
var rng=RandomNumberGenerator.new()
var testing=false
var config=ConfigFile.new()
var red
var dark
var outline
var target=Vector3.ZERO
var sway=0.0

var avatar_height=1.56

func _ready():
	testing="--test" in OS.get_cmdline_user_args() or "--photo" in OS.get_cmdline_user_args()
	coast=preload("res://coast.gd").new()
	add_child(coast)
	coast.terrain()
	red=coast.material("ff4837",.33,.1,1.55)
	dark=coast.material("192530",.28,.32)
	outline=coast.material("ffd997",.32,.4,.37)
	add_child(player)
	player.add_child(camera)
	camera.current=true
	camera.near=.04
	camera.far=240
	camera.fov=71
	camera.position.y=avatar_height
	var col=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=.35
	col.shape.height=1.8
	col.position.y=.91
	player.add_child(col)
	player.floor_snap_length=.33
	player.position=checkpoint
	add_child(game_nodes)
	camera.add_child(hand)
	hand.rotation=Vector3(-1.1,0,.49)
	coast.cylinder(hand,Vector3.ZERO,.042,.052,.5,coast.metal)
	for i in 5:
		coast.cylinder(hand,Vector3.UP*(.11-i*.052),.052,.052,.014,outline)
	coast.cylinder(hand,Vector3.UP*.32,0,.057,.17,coast.ink)
	coast.cylinder(hand,Vector3.UP*.23,.057,.06,.048,outline)
	hand.hide()
	ui=preload("res://ui.gd").new()
	add_child(ui)
	ui.setup(self)
	setup_audio()
	if !testing: config.load(SAVE)
	record=config.get_value("stats","record",0)
	muted=config.get_value("stats","muted",false)
	quality=config.get_value("stats","quality",0)
	apply_settings()
	pause_game()
	if "--test" in OS.get_cmdline_user_args(): call_deferred("checks")
	if "--photo" in OS.get_cmdline_user_args(): call_deferred("photos")

func setup_audio():
	var score=AudioStreamPlayer.new()
	score.stream=preload("res://tide.ogg")
	score.volume_db=-10
	add_child(score)
	if !testing: score.play()
	for key in ["cast","shot","hit","crash","step","pulse"]:
		var data=PackedByteArray()
		var length={"cast":.56,"shot":.24,"hit":.22,"crash":.64,"step":.14,"pulse":.37}[key]
		var n=int(22050*length)
		data.resize(n*2)
		var filtered=0.0
		for i in n:
			var t=float(i)/n
			var sec=i/22050.0
			filtered=lerpf(filtered,rng.randf_range(-1,1),.32)
			var v=0.0
			match key:
				"cast": v=sin(TAU*sec*(220+330*t))*.34+sin(TAU*sec*660)*.23
				"shot": v=.8*filtered+sin(TAU*sec*(195-97*t))*.47
				"pulse": v=sin(TAU*sec*(110+36*t))*.47+filtered*.23
				"hit": v=filtered*1.4+sin(TAU*sec*77)*.44
				"step": v=filtered*.62+sin(TAU*sec*61)*.21
				"crash": v=filtered+sin(TAU*sec*(94-43*t))*.4
			data.encode_s16(i*2,int(clampf(v*minf(1,t*60)*pow(1-t,2),-1,1)*28900))
		var sound=AudioStreamWAV.new()
		sound.mix_rate=22050
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		sound.data=data
		cues[key]=sound

func sound_at(key,pos):
	if testing: return
	var stream=AudioStreamPlayer3D.new()
	add_child(stream)
	stream.stream=cues[key]
	stream.position=pos
	stream.unit_size=5
	stream.max_distance=40
	stream.volume_db=-9 if key=="step" else -3
	stream.pitch_scale=rng.randf_range(.91,1.08)
	stream.finished.connect(stream.queue_free)
	stream.play()

func say(s,duration=4.0,voice=-1):
	ui.caption.text=s
	msg_time=duration
	if voice>=0 and !muted and !testing:
		var voices=DisplayServer.tts_get_voices_for_language("en")
		if voices.size():
			DisplayServer.tts_stop()
			DisplayServer.tts_speak(s.get_slice(" — ",1),voices[voice%voices.size()],90,1.13 if voice==0 else .89,1.04)

func toggle_audio():
	muted=!muted
	if muted and !testing: DisplayServer.tts_stop()
	apply_settings()
	store_progress()

func toggle_quality():
	quality=(quality+1)%3
	apply_settings()
	store_progress()

func apply_settings():
	AudioServer.set_bus_mute(0,muted)
	ui.sound.text="Audio off" if muted else "Audio on"
	ui.quality.text=["Balanced","Detail","Battery"][quality]
	get_viewport().scaling_3d_scale=[.76,1.0,.62][quality]
	coast.sun.shadow_enabled=quality!=2
	Engine.max_fps=30 if quality==2 else 60

func reset_input():
	move_id=-1
	view_id=-1
	walk=Vector2.ZERO
	ui.nub.position=Vector2(60,60)

func pause_game():
	playing=false
	reset_input()
	ui.book.hide()
	ui.home.show()
	ui.hud.hide()
	ui.resume.visible=live or config.has_section("story")
	ui.resume.text="Resume" if live else "Continue story"
	ui.best.text="ARENA BEST   /   %d     •     BUILD 04"%record
	get_tree().paused=true
	process_mode=Node.PROCESS_MODE_ALWAYS
	game_nodes.process_mode=Node.PROCESS_MODE_PAUSABLE
	player.process_mode=Node.PROCESS_MODE_PAUSABLE
	if !live:
		player.position=Vector3(-4,4.3,16)
		player.rotation.y=.02
		camera.rotation.x=-.064
	else: store_progress()

func resume_game():
	if !live:
		begin(0,true)
		return
	ui.home.hide()
	ui.hud.show()
	playing=true
	get_tree().paused=false

func store_progress():
	if testing: return
	config.set_value("stats","muted",muted)
	config.set_value("stats","record",record)
	config.set_value("stats","quality",quality)
	if mode==0 and live:
		config.set_value("story","rescued",saved)
		config.set_value("story","won",won)
		config.set_value("story","checkpoint",checkpoint)
		config.set_value("story","ammo",ammo)
		var builds=[]
		for obj in made:
			if is_instance_valid(obj) and !obj.is_queued_for_deletion() and obj.has_meta("design"):
				builds.append([obj.get_meta("design"),obj.get_meta("role"),obj.transform])
		config.set_value("story","builds",builds)
	config.save(SAVE)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED and live:
		store_progress()
		pause_game()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and live:
		if ui.book.visible: close_book()
		else: pause_game()

func begin(which,restore=false):
	for obj in game_nodes.get_children():
		game_nodes.remove_child(obj)
		obj.queue_free()
	enemies.clear()
	hazards.clear()
	made.clear()
	people.clear()
	shots.clear()
	ammo.clear()
	wings=null
	drone=null
	ui.pad.undo(true)
	mode=which
	hp=100
	wave=0
	kills=0
	saved=0
	won=false
	checkpoint=Vector3(0,.3,13)
	cooldown=0
	invuln=1
	live=true
	reset_input()
	if restore:
		saved=config.get_value("story","rescued",0)
		won=config.get_value("story","won",false)
		checkpoint=config.get_value("story","checkpoint",checkpoint)
		ammo=config.get_value("story","ammo",[])
		for build in config.get_value("story","builds",[]):
			var obj=create_shape(build[0],build[1])
			obj.transform=build[2]
	player.position=checkpoint
	player.rotation=Vector3.ZERO
	player.velocity=Vector3.ZERO
	camera.rotation.x=-.06
	hand.show()
	coast.lantern.material_override=coast.amber if won else coast.ink
	resume_game()
	if mode==0:
		for i in 2:
			var human=person(PEOPLE[i],i)
			human.visible=!(saved & (1<<i))
			people.append(human)
		if !won:
			if saved==3: spawn_boss()
			else:
				enemy(Vector3(2,1.6,-7))
				enemy(Vector3(-3,1.6,-16))
			say("Mara — "+TIPS[0],5,0) if !restore else say("Checkpoint restored.")
		else: say("The beacon burns again. Explore freely.")
	elif mode==1: say("Drag to look. Left stick to walk. Draw anything.",6)
	else: next_wave()
	refresh()
	if !restore: store_progress()

func person(pos,i):
	var npc=Node3D.new()
	game_nodes.add_child(npc)
	npc.position=pos
	var fabric=coast.roof if i==0 else coast.metal
	var skin=coast.material("c98b60" if i==0 else "93624c")
	for side in [-1,1]:
		coast.cylinder(npc,Vector3(side*.14,.34,0),.11,.1,.68,dark)
		coast.cylinder(npc,Vector3(side*.31,1.01,0),.095,.09,.64,fabric).rotation.z=side*.21
	coast.cylinder(npc,Vector3(0,.96,0),.24,.3,.72,fabric)
	coast.cylinder(npc,Vector3(0,1.31,0),.27,.23,.13,outline)
	coast.mesh_at(npc,coast.rock,Vector3(0,1.57,0),skin).scale=Vector3(.18,.23,.18)
	coast.cylinder(npc,Vector3(0,1.76,0),.15,.21,.17,dark)
	for side in [-1,1]: coast.box(npc,Vector3(.07*side,1.59,.165),Vector3(.043,.032,.03),dark)
	var nameplate=Label3D.new()
	npc.add_child(nameplate)
	nameplate.text=NAMES[i]
	nameplate.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.position.y=2.28
	nameplate.pixel_size=.009
	return npc

func enemy(pos,boss=false):
	var e=StaticBody3D.new()
	game_nodes.add_child(e)
	e.position=pos
	var r=1.32 if boss else .71
	var shell=coast.mesh_at(e,coast.rock,Vector3.ZERO,dark)
	shell.scale=Vector3.ONE*r*.8
	var core=coast.mesh_at(e,coast.rock,Vector3(0,0,.64*r),red)
	core.scale=Vector3.ONE*r*.33
	var ring=TorusMesh.new()
	ring.inner_radius=r*.9
	ring.outer_radius=r
	ring.rings=20
	ring.ring_segments=8
	coast.mesh_at(e,ring,Vector3.ZERO,red).rotation.x=PI/2
	for i in 6:
		var a=TAU*i/6
		var thorn=coast.cylinder(e,Vector3(-sin(a),cos(a),0)*r,0,.2*r,r*.94,coast.metal,5)
		thorn.rotation.z=a
	var col=CollisionShape3D.new()
	col.shape=SphereShape3D.new()
	col.shape.radius=r
	e.add_child(col)
	e.set_meta("hp",9 if boss else 2+int(wave/4.0))
	e.set_meta("delay",rng.randf_range(.9,2.7))
	e.set_meta("boss",boss)
	e.set_meta("seed",rng.randf()*TAU)
	enemies.append(e)

func next_wave():
	wave+=1
	for i in mini(wave+1,9):
		var a=TAU*i/mini(wave+1,9)
		enemy(Vector3(sin(a)*11,1.6,20+cos(a)*11),wave%4==0 and i==0)
	say("Wave %d   •   Face a red eye and tap FIRE"%wave)
	hp=mini(100,hp+26)

func spawn_boss():
	for e in enemies: e.queue_free()
	enemies.clear()
	enemy(Vector3(0,2.45,-21),true)

func open_book():
	if !playing: return
	playing=false
	reset_input()
	ui.hud.hide()
	ui.book.show()
	ui.select(0 if mode==0 and player.position.z>0 else 2)
	get_tree().paused=true

func close_book():
	ui.pad.pen=-1
	ui.book.hide()
	ui.hud.show()
	playing=true
	get_tree().paused=false

func create_shape(paths,role):
	var obj=Ink.form(paths,role,[coast.wood,coast.metal,coast.ink,coast.stone,outline,coast.ink][role])
	game_nodes.add_child(obj)
	if role!=2:
		if role==4 and is_instance_valid(wings):
			made.erase(wings)
			wings.queue_free()
		if role==5 and is_instance_valid(drone):
			made.erase(drone)
			drone.queue_free()
		if made.size()>=20: made.pop_front().queue_free()
		made.append(obj)
		if role<2:
			obj.set_meta("role",role)
			obj.set_meta("design",paths)
	return obj

func cast():
	var paths=ui.pad.contours()
	if paths.is_empty():
		ui.tip.text="Draw a longer stroke or an outline."
		return
	var role=ui.role
	close_book()
	var f=-player.basis.z
	if role==2:
		ammo=paths
		cooldown=0
		shoot()
		say("Bolt equipped. Tap FIRE to cast it again.")
	else:
		var obj=create_shape(paths,role)
		if role==4:
			wings=obj
			player.velocity.y=5.5
			wings.position=player.position
			say("Look up and move forward to climb. Tap LAND to drop.",4)
		elif role==5:
			drone=obj
			drone.position=camera.global_position+player.basis.x*1.4
			say("Drone deployed. It will target nearby eyes.",3.5)
		elif role==0:
			var start=player.position
			if abs(start.x)<3.6 and start.z>4 and start.z<16.5:
				start=Vector3(0,0,10)
				f=Vector3.FORWARD
			obj.basis=Basis(f,f.cross(Vector3.UP),Vector3.DOWN)
			obj.position=start+f*7.45
			obj.position.y=-.097
			say("Span formed. Walk across your drawing.")
		elif role==1:
			obj.basis=player.basis
			obj.position=player.position+f*3+Vector3.UP*1.4
			say("Guard raised. It stops incoming fire.")
		else:
			obj.position=player.position+f*3+Vector3.UP*2.25
			obj.angular_velocity=Vector3(1,2,.2)
		sound_at("cast",camera.global_position)
	store_progress()

func erase():
	if made.size():
		made.pop_back().queue_free()
		store_progress()
		say("Last creation erased.",2)

func jump():
	if is_instance_valid(wings):
		made.erase(wings)
		wings.queue_free()
		wings=null
		player.velocity.y=0
	elif player.is_on_floor(): player.velocity.y=6.2

func shoot():
	if cooldown>0 or !playing: return
	cooldown=.29 if ammo.is_empty() else .43
	var f=-camera.global_basis.z
	var best=.884
	for e in enemies:
		var dir=(e.position-camera.global_position).normalized()
		if dir.dot(f)>best:
			best=dir.dot(f)
			f=dir if best>.995 else f
			aim=e
	if best>.884: f=(aim.position-camera.global_position).normalized()
	launch(camera.global_position+f*.77,f,!ammo.is_empty())
	sound_at("shot",camera.global_position)
	shake=.035

func launch(origin,f,custom):
	var ball
	if !custom:
		ball=RigidBody3D.new()
		game_nodes.add_child(ball)
		ball.continuous_cd=true
		ball.max_contacts_reported=2
		ball.contact_monitor=true
		coast.mesh_at(ball,coast.rock,Vector3.ZERO,coast.ink).scale=Vector3.ONE*.165
		var col=CollisionShape3D.new()
		col.shape=SphereShape3D.new()
		col.shape.radius=.18
		ball.add_child(col)
	else:
		ball=create_shape(ammo,2)
		ball.basis=camera.global_basis
	ball.position=origin
	ball.add_collision_exception_with(player)
	ball.gravity_scale=.025
	ball.linear_velocity=f*33
	ball.body_entered.connect(impact.bind(ball,3 if custom else 1))
	ball.set_meta("ttl",2.2)
	shots.append(ball)

func impact(other,ball,damage):
	if ball.is_queued_for_deletion(): return
	ball.queue_free()
	shots.erase(ball)
	sound_at("hit",ball.position)
	if enemies.has(other):
		other.set_meta("hp",other.get_meta("hp")-damage)
		other.position+=(other.position-player.position).normalized()*.45
		if other.get_meta("hp")<=0:
			kills+=1
			sound_at("crash",other.position)
			enemies.erase(other)
			other.queue_free()
			if mode==2:
				record=maxi(record,kills)
				if enemies.is_empty(): call_deferred("next_wave")
			else: say("Eye shattered",1.15)

func attack(e):
	var start=e.position
	var h=coast.mesh_at(game_nodes,coast.rock,start,red)
	h.scale=Vector3.ONE*.18
	h.set_meta("velocity",(camera.global_position-start).normalized()*(8.0 if e.get_meta("boss") else 6.0))
	hazards.append(h)
	sound_at("pulse",start)

func hurt(amount):
	if invuln>0 or mode==1: return
	hp-=amount
	shake=.175
	invuln=.63
	sound_at("hit",camera.global_position)
	if hp<=0:
		if mode==2:
			store_progress()
			pause_game()
			live=false
			ui.resume.visible=config.has_section("story")
			ui.resume.text="Continue story"
			ui.best.text="Defeated %d   /   Best %d"%[kills,record]
		else:
			player.position=checkpoint
			hp=100
			invuln=3
			say("The tide brought you back.")

func battle(dt):
	for e in enemies:
		var boss=e.get_meta("boss")
		var delta=player.position-e.position
		delta.y=0
		var dist=delta.length()
		if dist>.02: e.look_at(e.position+delta,Vector3.UP,true)
		e.position.y=(2.45 if boss else 1.53)+sin(clock*2.2+e.get_meta("seed"))*.36
		if dist>(19 if mode==2 else 14) or (mode==0 and player.position.z>2.4): continue
		if dist>4: e.position+=delta.normalized()*dt*(1.5 if boss else 1.04+minf(1,wave*.12))
		var delay=e.get_meta("delay")-dt
		if delay<=0:
			attack(e)
			delay=1.15 if boss else 2.75
		e.set_meta("delay",delay)
	for h in hazards.duplicate():
		var step=h.get_meta("velocity")*dt
		var query=PhysicsRayQueryParameters3D.create(h.position,h.position+step)
		var except:Array[RID]=[]
		for e in enemies: except.append(e.get_rid())
		query.exclude=except
		var ray=get_world_3d().direct_space_state.intersect_ray(query)
		h.position+=step
		if !ray.is_empty() or h.position.distance_to(player.position)>28:
			if ray.get("collider")==player: hurt(14)
			hazards.erase(h)
			h.queue_free()
	for b in shots.duplicate():
		b.set_meta("ttl",b.get_meta("ttl")-dt)
		if b.get_meta("ttl")<0:
			shots.erase(b)
			b.queue_free()

func nearest():
	var i=-1
	for j in 2:
		if !(saved & (1<<j)) and (i==-1 or player.position.distance_to(PEOPLE[j])<player.position.distance_to(PEOPLE[i])): i=j
	return i

func interact():
	if mode!=0 or won: return
	var i=nearest()
	if i>=0 and player.position.distance_to(PEOPLE[i])<3.6:
		people[i].hide()
		saved|=1<<i
		hp=mini(100,hp+30)
		checkpoint=Vector3(0,.3,-5)
		say(NAMES[i]+" — "+("The tide keeper is waking! Strike its eye!" if saved==3 else TIPS[1]),4.8,i)
		if saved==3: spawn_boss()
	elif saved==3 and enemies.is_empty() and player.position.distance_to(GATE)<4.1:
		won=true
		coast.lantern.material_override=coast.amber
		sound_at("cast",GATE)
		say("Mara — The boats can see the light. You brought them home.",7,0)
	refresh()
	store_progress()

func refresh():
	ui.controls[5].visible=!made.is_empty()
	ui.health.text="LIFE   %d     /     %s"%[hp,"INK" if ammo.is_empty() else "DRAWN BOLT"]
	ui.health.modulate=Color("ff8068") if hp<36 else Color.WHITE
	ui.action.hide()
	ui.compass.hide()
	if mode==1:
		ui.tag.text="CREATIVE    /    BREAKWATER"
		ui.goal.text="Free build   •   %d / 20 objects"%made.size()
		ui.health.text="Drag to look    /    Left stick to walk"
		return
	if mode==2:
		ui.tag.text="ENDLESS TIDE    /    WAVE %02d"%wave
		ui.goal.text="%d eyes left    •    %d defeated"%[enemies.size(),kills]
		if enemies.is_empty(): return
		target=enemies[0].position
	else:
		ui.tag.text="01    /    THE BROKEN CROSSING"
		if won:
			ui.goal.text="Beacon restored   •   Free exploration"
			return
		var i=nearest()
		if i!=-1:
			target=PEOPLE[i]+Vector3.UP*2.9
			ui.goal.text="Reach "+NAMES[i]+"    /    %d of 2 safe"%int(saved>0)
			if player.position.z>4 and made.is_empty():
				ui.goal.text="DRAW a span or fly across the water"
				target=Vector3(0,1,5)
			if player.position.distance_to(PEOPLE[i])<3.6:
				ui.action.text="Rescue "+NAMES[i]
				ui.action.show()
		elif enemies.size():
			target=enemies[0].position
			ui.goal.text="Defeat the Tide Keeper    /    %d HP"%enemies[0].get_meta("hp")
		else:
			ui.goal.text="Relight the lighthouse"
			target=GATE+Vector3.UP*2.7
			if player.position.distance_to(GATE)<4.1:
				ui.action.text="Light beacon"
				ui.action.show()
	var pos=camera.unproject_position(target)
	var size=ui.root.size
	var dist=int(player.position.distance_to(target))
	var arrow="◆  "
	if camera.is_position_behind(target):
		pos=Vector2(size.x if camera.to_local(target).x>0 else 0.0,size.y/2)
	if pos.x<100: arrow="<   "
	if pos.x>size.x-100: arrow=">   "
	ui.compass.position=(pos-Vector2(110,78)).clamp(Vector2(2,118),size-Vector2(222,200))
	ui.compass.text=arrow+str(dist)+" m"
	ui.compass.visible=!ui.action.visible

func _input(e):
	if e is InputEventKey and e.pressed and !e.echo:
		if e.keycode==KEY_ESCAPE:
			if ui.book.visible: close_book()
			elif playing: pause_game()
			elif live: resume_game()
		elif playing:
			match e.keycode:
				KEY_TAB: open_book()
				KEY_SPACE: jump()
				KEY_E: interact()
				KEY_F: shoot()
	if !playing: return
	if e is InputEventScreenTouch:
		if !e.pressed:
			if e.index==move_id:
				walk=Vector2.ZERO
				ui.nub.position=Vector2(60,60)
				move_id=-1
			if e.index==view_id: view_id=-1
			return
		for b in ui.controls:
			if b.visible and b.get_global_rect().has_point(e.position): return
		if e.position.x<ui.root.size.x*.38 and e.position.y>ui.root.size.y*.45 and move_id==-1:
			move_id=e.index
			stick=ui.wheel.position+Vector2(94,94)
			if e.position.distance_to(stick)>112: stick=e.position
			steer(e.position)
		elif view_id==-1: view_id=e.index
	elif e is InputEventScreenDrag:
		if e.index==move_id: steer(e.position)
		elif e.index==view_id:
			player.rotation.y-=e.relative.x*.004
			camera.rotation.x=clampf(camera.rotation.x-e.relative.y*.0034,-1.37,1.37)

func steer(p):
	walk=((p-stick)/72.0).limit_length()
	ui.nub.position=Vector2(60,60)+walk*56

func _physics_process(dt):
	if !playing: return
	clock+=dt
	cooldown=maxf(0,cooldown-dt)
	shake=move_toward(shake,0,dt*.69)
	invuln-=dt
	msg_time-=dt
	if msg_time<0: ui.caption.text=""
	var key=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	var drive=(walk+key).limit_length()
	var vel=player.basis*Vector3(drive.x,0,drive.y)*5.1
	player.velocity.x=move_toward(player.velocity.x,vel.x,dt*28)
	player.velocity.z=move_toward(player.velocity.z,vel.z,dt*28)
	ui.controls[1].text="LAND" if is_instance_valid(wings) else "JUMP"
	if is_instance_valid(wings):
		var climb=-drive.y*sin(camera.rotation.x)*8.0
		var lift=clampf(3.0-player.position.y,0.,2.)*2.2
		player.velocity.y=move_toward(player.velocity.y,clampf(climb+lift,-player.position.y,16-player.position.y),dt*14)
		if Vector2(player.position.x,player.position.z).length()>40:
			player.velocity.x=-player.position.x*.16
			player.velocity.z=-player.position.z*.16
		wings.position=player.position+Vector3.DOWN*.06
		wings.basis=player.basis*Basis(Vector3.RIGHT,-PI/2)
	else: player.velocity.y-=dt*15
	player.move_and_slide()
	if is_instance_valid(drone):
		var pos=camera.global_position+player.basis*Vector3(1.63,.53+sin(clock*3)*.18,-1.62)
		drone.position=drone.position.lerp(pos,minf(dt*5.2,1.))
		drone.basis=player.basis*Basis(Vector3.UP,clock)
		reload_time-=dt
		if reload_time<=0:
			var enemy_target=null
			var distance=13.
			for e in enemies:
				if e.position.distance_to(drone.position)<distance:
					distance=e.position.distance_to(drone.position)
					enemy_target=e
			if enemy_target:
				launch(drone.position,drone.position.direction_to(enemy_target.position),false)
				sound_at("shot",drone.position)
				reload_time=1.42
	if player.position.y<-.95:
		player.position=checkpoint
		player.velocity=Vector3.ZERO
		say("Back on shore. Try a wider span.",2.6)
	if player.is_on_floor() and drive.length()>.1:
		var old=sway
		sway+=dt*drive.length()*10.5
		if floor(sway/PI)>floor(old/PI): sound_at("step",player.position)
	camera.position.y=avatar_height+.024*sin(sway)+rng.randf_range(-shake,shake)
	hand.position=Vector3(.41+sin(sway*.5)*.018,-.355+cos(sway)*.014,-.48+cooldown*.2)
	battle(dt)
	for npc in people:
		if npc.visible and npc.position.distance_to(player.position)>.2:
			npc.look_at(Vector3(player.position.x,1e-4,player.position.z),Vector3.UP,true)
	refresh()

func scribble():
	ui.pad.lines=[PackedVector2Array([Vector2(40,140),Vector2(540,140),Vector2(540,367),Vector2(40,367),Vector2(41,140)])]
	ui.pad.changed.emit()
	ui.pad.queue_redraw()

func photos():
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/home.jpg",.85)
	begin(0)
	await get_tree().create_timer(.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/play.jpg",.85)
	open_book()
	scribble()
	await get_tree().create_timer(.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/book.jpg",.85)
	get_tree().quit()

func checks():
	begin(0)
	open_book()
	scribble()
	cast()
	if made.size()!=1 or !made[0].get_child(0) is CollisionShape3D: return fail("mesh")
	for i in 10: await get_tree().physics_frame
	walk=Vector2.UP
	for i in 231: await get_tree().physics_frame
	walk=Vector2.ZERO
	if player.position.z>-4: return fail("crossing "+str(player.position))
	for p in PEOPLE:
		player.position=p+Vector3.BACK
		interact()
	if saved!=3 or enemies.size()!=1: return fail("rescue")
	player.position=Vector3(0,.1,-16)
	camera.rotation.x=.12
	for i in 3:
		open_book()
		scribble()
		ui.select(2)
		cast()
		for j in 34: await get_tree().physics_frame
	if enemies.size(): return fail("boss")
	player.position=GATE
	interact()
	if !won: return fail("beacon")
	begin(1)
	open_book()
	ui.pad.lines=[PackedVector2Array([Vector2(236,344),Vector2(371,344),Vector2(623,345),Vector2(661,345)])]
	ui.select(0)
	cast()
	if !made[0].get_child(0).shape is ConcavePolygonShape3D: return fail("swipe")
	erase()
	for i in [1,3,4,5]:
		open_book()
		scribble()
		ui.select(i)
		cast()
	for j in 45: await get_tree().physics_frame
	if made.size()!=4 or player.position.y<1.0: return fail("flight")
	jump()
	if wings!=null or made.size()!=3: return fail("landing")
	begin(2)
	if wave!=1 or enemies.size()!=2: return fail("arena")
	print("POIRIX PASS")
	get_tree().quit()

func fail(reason):
	print("FAILED ",reason)
	get_tree().quit(1)
