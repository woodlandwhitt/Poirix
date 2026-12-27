extends Node3D
var rng=RandomNumberGenerator.new()
var land_mat
var pine_mesh
var grass_mesh
var grain:NoiseTexture2D
var sun
var lantern
var groups={}
var stone
var ink
var metal
var amber
var wood
var sand
var roof
var wall
var rock
var sky_env
var light_house=Vector3(0,0,-26)

func material(col,rough=.74,metallic=0.0,lit=0.0,scale_uv=0.0):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(col)
	mat.roughness=rough
	mat.metallic=metallic
	if lit>0:
		mat.emission_enabled=true
		mat.emission=Color(col)
		mat.emission_energy_multiplier=lit
	if scale_uv>0:
		mat.albedo_texture=grain
		mat.uv1_triplanar=true
		mat.uv1_scale=Vector3.ONE*scale_uv
		mat.uv1_world_triplanar=true
		mat.normal_enabled=true
		mat.normal_texture=normal_map
		mat.normal_scale=.26
	return mat

var normal_map
func terrain():
	rng.seed=11502
	grain=NoiseTexture2D.new()
	var noise=FastNoiseLite.new()
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=.024
	noise.fractal_octaves=6
	grain.noise=noise
	grain.seamless=true
	grain.color_ramp=Gradient.new()
	grain.color_ramp.colors=PackedColorArray([Color(.34,.34,.34),Color(.96,.96,.96)])
	normal_map=NoiseTexture2D.new()
	normal_map.noise=noise
	normal_map.seamless=true
	normal_map.as_normal_map=true
	normal_map.bump_strength=5
	sky_env=Environment.new()
	sky_env.background_mode=Environment.BG_SKY
	sky_env.sky=Sky.new()
	var shader=ShaderMaterial.new()
	shader.shader=preload("res://sky.gdshader")
	shader.set_shader_parameter("grain",grain)
	sky_env.sky.sky_material=shader
	sky_env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	sky_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky_env.ambient_light_color=Color("b2ccf3")
	sky_env.ambient_light_energy=.44
	sky_env.fog_enabled=true
	sky_env.fog_sky_affect=.05
	sky_env.fog_density=.0074
	sky_env.fog_light_color=Color("94b4c5")
	sky_env.fog_sun_scatter=.06
	var env=WorldEnvironment.new()
	env.environment=sky_env
	add_child(env)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-22,-29,0)
	sun.light_color=Color("ffdeb2")
	sun.light_energy=1.01
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=52
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var sea=PlaneMesh.new()
	sea.size=Vector2(430,430)
	sea.subdivide_width=190
	sea.subdivide_depth=190
	var wet=ShaderMaterial.new()
	wet.shader=preload("res://tide.gdshader")
	mesh_at(self,sea,Vector3(0,-.73,0),wet)
	stone=material("747976",.82,0,0,.48)
	wood=material("995b38",.79,0,0,.65)
	wood.uv1_scale=Vector3(.09,.78,1.14)
	metal=material("6a8995",.29,.68,0,.45)
	ink=material("52ebd7",.24,.46,.28,.8)
	amber=material("ffad4e",.31,.15,1.35)
	sand=material("b9af81",.86,0,0,.24)
	roof=material("b94d39",.8,0,0,.32)
	wall=material("fff5da",.73,0,0,.36)
	rock=SphereMesh.new()
	rock.radial_segments=9
	rock.rings=5
	rock.radius=1
	rock.height=2
	var foliage=preload("res://foliage.gd").new()
	land_mat=material("ffffff",.92)
	land_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	land_mat.vertex_color_use_as_albedo=true
	land_mat.vertex_color_is_srgb=true
	pine_mesh=foliage.tree()
	grass_mesh=foliage.grass()
	var horizon=mesh_at(self,foliage.ridge(),Vector3.ZERO,land_mat)
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in [20,-17]:
		var island=cylinder(self,Vector3(0,-1.12,z),15,16,2.24,sand,96)
		var hull=CylinderShape3D.new()
		hull.radius=15
		hull.height=2.24
		collider(island,hull)
		plant(z)
	for place in [Vector3(-7,0,19),Vector3(8,0,22),Vector3(8,0,-15),Vector3(-9,0,-21)]:
		cottage(place)
	for z in [6,-3]:
		for i in range(10):
			box(self,Vector3(0,-.049,z+sign(z)*i*.41),Vector3(4,.12,.375),wood)
		for x in [-2,2]:
			for i in range(3):
				cylinder(self,Vector3(x,0,z+sign(z)*1.9*i),.12,.15,1.55,wood)
				cylinder(self,Vector3(x,.79,z+sign(z)*1.9*i),.14,.14,.08,amber)
	tower()
	for key in groups:
		var group=groups[key]
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=group[0]
		mm.instance_count=group[2].size()
		for i in mm.instance_count: mm.set_instance_transform(i,group[2][i])
		var renderer=MultiMeshInstance3D.new()
		renderer.multimesh=mm
		renderer.material_override=group[1]
		if key in ["cliffs","grass"]: renderer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(renderer)
	groups.clear()

func plant(z):
	var trunk=CylinderMesh.new()
	trunk.radial_segments=7
	for i in 130:
		var a=rng.randf_range(-PI,PI)
		var r=rng.randf_range(14.6,15.45)
		var p=Vector3(cos(a)*r,-.48,z+sin(a)*r)
		if abs(p.x)<3: continue
		var s=rng.randf_range(.25,1.25)
		batch("boulders",rock,stone,p,Vector3(s,s*.84,s*1.35),a)
	for i in 1650:
		var p=Vector3(rng.randf_range(-14,14),0,rng.randf_range(-14,14))
		if p.length()>14.45 or abs(p.x)<2.8: continue
		p.z+=z
		if i<55 and abs(p.x)>5 and (abs(p.x)>10 or abs(p.z-z)>6):
			var h=rng.randf_range(3.5,8)
			batch("trees",trunk,wood,p+Vector3.UP*h*.34,Vector3(.43,h*.34,.43),0)
			batch("pine",pine_mesh,land_mat,p,Vector3.ONE*h,h)
		else:
			var h=rng.randf_range(.12,.46)
			batch("grass",grass_mesh,land_mat,p,Vector3.ONE*h,h*32)

func batch(key,mesh,mat,p,s,a):
	if !groups.has(key): groups[key]=[mesh,mat,[]]
	groups[key][2].append(Transform3D(Basis(Vector3.UP,a).scaled(s),p))

func mesh_at(parent,mesh,p,m):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.material_override=m
	parent.add_child(obj)
	obj.position=p
	return obj

func collider(parent,shape):
	var body=StaticBody3D.new()
	parent.add_child(body)
	var coll=CollisionShape3D.new()
	coll.shape=shape
	body.add_child(coll)

func box(parent,p,s,mat,solid=false):
	var mesh=BoxMesh.new()
	mesh.size=s
	var o=mesh_at(parent,mesh,p,mat)
	if solid:
		var shape=BoxShape3D.new()
		shape.size=s
		collider(o,shape)
	return o

func cylinder(parent,p,top,bottom,h,mat,segments=16):
	var mesh=CylinderMesh.new()
	mesh.radial_segments=segments
	mesh.top_radius=top
	mesh.bottom_radius=bottom
	mesh.height=h
	return mesh_at(parent,mesh,p,mat)

func cottage(p):
	var home=Node3D.new()
	add_child(home)
	home.position=p
	home.rotation.y=sign(-p.x)*1.22
	box(home,Vector3(0,1.33,0),Vector3(5,2.66,3.8),wall,true)
	for side in [-1,1]:
		box(home,Vector3(0,3.18,side*1.1),Vector3(5.65,.23,2.76),roof).rotation.x=side*.56
		box(home,Vector3(1.47*side,1.55,1.92),Vector3(1.1,1,.09),wood)
		for k in [-1,1]:
			box(home,Vector3(1.47*side+k*.24,1.56,1.98),Vector3(.39,.85,.07),amber)
		box(home,Vector3(2.48*side,2.68,0),Vector3(.09,1.29,1.3),wall).rotation.x=.785
	box(home,Vector3(0,1,1.93),Vector3(1,2,.12),wood)
	box(home,Vector3(1.7,3.5,-.77),Vector3(.67,2,.67),stone)

func tower():
	var p=light_house
	var base=cylinder(self,p+Vector3.UP*5.75,1.43,2.25,11.5,wall,32)
	var c=CylinderShape3D.new()
	c.radius=2.05
	c.height=11.5
	collider(base,c)
	for i in 3:
		cylinder(self,p+Vector3.UP*(2+i*3.5),2.09-i*.247,2.22-i*.247,1.66,roof,32)
	cylinder(self,p+Vector3.UP*11.66,2.2,1.78,.54,metal,32)
	lantern=cylinder(self,p+Vector3.UP*13,1.31,1.31,2.25,ink,24)
	for i in 10:
		var a=i*TAU/10
		cylinder(self,p+Vector3(1.35*cos(a),13,1.35*sin(a)),.072,.072,2.36,metal,6)
	cylinder(self,p+Vector3.UP*14.95,.12,1.95,1.96,roof,24)
	cylinder(self,p+Vector3.UP*16.1,.05,.1,1.9,metal)
	box(self,p+Vector3(0,1.22,2.19),Vector3(1.32,2.44,.22),wood)
	box(self,p+Vector3(0,2.93,2.21),Vector3(.63,.63,.15),ink).rotation.z=PI/4
