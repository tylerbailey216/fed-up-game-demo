extends RefCounted
## Painted spots following an ellipsoid surface, rather than spherical warts.
static func spot(m:RefCounted,center:Vector3,radii:Vector3,direction:Vector3,angular_size:Vector2,tone:Color) -> void:
	var normal:=direction.normalized();var tangent:=Vector3.UP.cross(normal).normalized()
	if tangent.length()<.1:tangent=Vector3.RIGHT
	var vertical:=normal.cross(tangent).normalized()
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var a:float=i*TAU/20;var b:float=(i+1)*TAU/20
		for n in [normal,(normal+tangent*cos(b)*angular_size.x+vertical*sin(b)*angular_size.y).normalized(),(normal+tangent*cos(a)*angular_size.x+vertical*sin(a)*angular_size.y).normalized()]:
			tool.set_normal((n/radii).normalized());tool.add_vertex(center+n*radii*1.012)
	m.shape(tool.commit(),Vector3.ZERO,tone)
