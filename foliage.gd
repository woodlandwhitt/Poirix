extends RefCounted
var rng=RandomNumberGenerator.new()

func tri(st,a,b,c,tint):
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func start():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st

func tree():
	rng.seed=623
	var st=start()
	for i in 80:
		var t=i/80.0
		var p=Vector3.UP*(.23+t*.77)
		var a=i*2.4+rng.randf_range(-.45,.45)
		var d=Vector3(cos(a),0,sin(a))
		var across=d.cross(Vector3.UP)
		var len=(.176*(1.0-t)+.015)*rng.randf_range(.65,1.21)
		var tone=Color("32615a").lerp(Color("799659"),t*.64)*rng.randf_range(.71,1.21)
		var end=p+d*len+Vector3.UP*(.054-len*.59)
		var base=p-Vector3.UP*.075
		var w=len*.33
		tri(st,p,base+across*w,end,tone)
		tri(st,p,end,base-across*w,tone*.77)
		for j in range(5):
			var root=p.lerp(end,.18+j*.14)
			var dir=1 if j%2 else -1
			var point=root+across*w*dir+d*w*.77-Vector3.UP*rng.randf_range(.013,.042)
			tri(st,root,root-d*w-Vector3.UP*.032,point,tone*.85)
	st.generate_normals()
	return st.commit()

func grass():
	rng.seed=32
	var st=start()
	for j in 12:
		var a=j*2.4
		var d=Vector3(cos(a),0,sin(a))
		var p=d*rng.randf_range(.03,.5)
		var b=Vector3.UP.cross(d)*.068
		var c=Color("61803d").lerp(Color("b2aa5b"),rng.randf())
		tri(st,p-b,p+b,p+d*.34+Vector3.UP*rng.randf_range(.54,1.12),c)
	st.generate_normals()
	return st.commit()

func ridge():
	var st=start()
	var noise=FastNoiseLite.new()
	noise.seed=443
	noise.frequency=.054
	noise.fractal_octaves=6
	noise.fractal_gain=.61
	var prev=[]
	for row in 42:
		var points=[]
		for i in 361:
			var a=TAU*i/360
			var radial=Vector3(cos(a),0,sin(a))
			var p=radial*(50+row*2.4)
			var h=noise.get_noise_2d(p.x,p.z)
			var peak=pow(clampf(1.-absf(row-22.)*.046,0,1),1.15)
			p.y=(29+37*h+18*noise.get_noise_2d(p.x*.38,p.z*.38))*peak-4
			points.append(p)
			if row>0 and i>0:
				var c=Color("223e45").lerp(Color("52545a"),smoothstep(2,22,p.y))
				c=c.lerp(Color("a1a6a2"),smoothstep(24,34,p.y+h*4))
				tri(st,prev[i-1],p,points[i-1],c)
				tri(st,prev[i-1],prev[i],p,c)
		prev=points
	st.generate_normals()
	return st.commit()
