extends Control
# Store ink in page coordinates. A closed contour becomes a solid, open strokes become ribbons.
var lines=[]
var pen=-1
var ink=Color("75f5e2")
var gold=Color("f5ce88")
signal changed

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("091e2b"))
	for x in range(20,int(size.x),32):
		for y in range(20,int(size.y),32):
			draw_circle(Vector2(x,y),1.3,Color("295363"))
	draw_rect(Rect2(Vector2.ZERO,size),Color("477080"),false,2)
	if lines.is_empty():
		draw_string(ThemeDB.fallback_font,Vector2(0,size.y/2),"Draw an outline here",HORIZONTAL_ALIGNMENT_CENTER,size.x,26,Color("98b3bd"))
	for stroke in lines:
		if stroke.size()>1:
			draw_polyline(stroke,Color(0.1,0.8,0.7,0.15),14,true)
			draw_polyline(stroke,ink,5,true)
		draw_circle(stroke[0],5,gold)

func _gui_input(e):
	if e is InputEventScreenTouch:
		if e.pressed and pen==-1 and lines.size()<12:
			pen=e.index
			lines.append(PackedVector2Array([e.position]))
			queue_redraw()
		elif !e.pressed and e.index==pen:
			pen=-1
			changed.emit()
	elif e is InputEventScreenDrag and e.index==pen and !lines.is_empty():
		var p=e.position.clamp(Vector2.ZERO,size)
		if lines[-1].size()<320 and lines[-1][-1].distance_to(p)>4:
			lines[-1].append(p)
			queue_redraw()

func undo(all=false):
	pen=-1
	if all: lines.clear()
	elif lines.size(): lines.pop_back()
	queue_redraw()
	changed.emit()

func contours():
	var paths=[]
	var bounds=Rect2()
	var started=false
	for stroke in lines:
		if stroke.size()<2: continue
		var path=PackedVector2Array()
		var step=maxi(1,ceili(stroke.size()/70.0))
		for i in range(0,stroke.size(),step):
			var p=stroke[i]
			if path.size() and path[-1].distance_to(p)<4: continue
			path.append(p)
			if !started:
				bounds=Rect2(p,Vector2.ZERO)
				started=true
			bounds=bounds.expand(p)
		if path.size()<2: continue
		if path.size()>3 and path[0].distance_to(path[-1])<48:
			if path[-1].distance_to(path[0])<4: path.remove_at(path.size()-1)
			if Geometry2D.triangulate_polygon(path).size()>0:
				paths.append(path)
				continue
		paths.append_array(Geometry2D.offset_polyline(path,10,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND))
	var polys=[]
	for path in paths:
		var poly=PackedVector2Array()
		for pt in path:
			poly.append((pt-bounds.get_center())/maxf(bounds.size[bounds.size.max_axis_index()],24))
		if Geometry2D.triangulate_polygon(poly).size()>0: polys.append(poly)
	return polys

static func form(polys,role:int,mat:Material,preview=false):
	var obj
	if role in [2,3] and !preview:
		obj=RigidBody3D.new()
		obj.continuous_cd=true
		obj.mass=2.3 if role==2 else 7.0
		obj.contact_monitor=true
		obj.max_contacts_reported=3
	else: obj=StaticBody3D.new()
	var extent=0.0
	var depth=[0.22,0.24,0.16,0.45,0.16,0.16][role]
	var length=[16.0,3.6,0.85,1.8,4.2,1.25][role]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for path in polys:
		for p in path: extent=maxf(extent,absf(p.x))
	for path in polys:
		var poly=PackedVector2Array()
		for p in path:
			if role==0:
				poly.append(Vector2(p.x*8.0/maxf(extent,0.03),-p.y*6.0))
			else: poly.append(Vector2(p.x,-p.y)*length)
		var tri=Geometry2D.triangulate_polygon(poly)
		if !tri.size(): continue
		if Geometry2D.is_polygon_clockwise(poly):
			poly.reverse()
			tri=Geometry2D.triangulate_polygon(poly)
		var low=-depth/2
		var high=depth/2
		for i in range(0,tri.size(),3):
			for j in [2,1,0]:
				var t=poly[tri[i+j]]
				vertex(st,t,high)
			# Add the back with reversed winding.
			for j in [0,1,2]: vertex(st,poly[tri[i+j]],low)
		for i in poly.size():
			var a=poly[i-1]
			var b=poly[i]
			vertex(st,a,low)
			vertex(st,b,high)
			vertex(st,b,low)
			vertex(st,a,low)
			vertex(st,a,high)
			vertex(st,b,high)
		if !preview and role in [2,3]:
			# A convex hull per moving stroke avoids unstable thin concavities.
			var hull=PackedVector3Array()
			for pt in poly:
				hull.append(Vector3(pt.x,pt.y,low))
				hull.append(Vector3(pt.x,pt.y,high))
			var collision=CollisionShape3D.new()
			var convex=ConvexPolygonShape3D.new()
			convex.points=hull
			collision.shape=convex
			obj.add_child(collision)
	st.generate_normals()
	var m=MeshInstance3D.new()
	m.mesh=st.commit()
	if !preview and role<2:
		# Static walkways and guards follow the rendered faces exactly.
		var collision=CollisionShape3D.new()
		var trimesh=m.mesh.create_trimesh_shape()
		trimesh.backface_collision=true
		collision.shape=trimesh
		obj.add_child(collision)
	m.material_override=mat
	obj.add_child(m)
	return obj

static func vertex(st,p,z):
	st.set_uv(p)
	st.add_vertex(Vector3(p.x,p.y,z))
