extends RefCounted
## Shared delivery-method contract. Future methods are declared, not implemented.
const METHODS={"truck":"hand_toss","semi":"catapult","tank":"parcel_cannon","sleigh":"aerial_drop","turkey":"rear_launcher"}
const GRAVITY:=9.81
const RANGE:=22.0
func supported(vehicle_id:String) -> bool:return vehicle_id=="truck"
func velocity_for(origin:Vector3,landing:Vector3,yaw:float,power:float) -> Vector3:
	var offset:=landing-origin
	var duration:=clampf(Vector2(offset.x,offset.z).length()/9,.8,1.7)
	var horizontal:=Basis(Vector3.UP,yaw)*Vector3(offset.x,0,offset.z)/duration*power
	return horizontal+Vector3.UP*(offset.y/duration+.5*GRAVITY*duration)
func point(origin:Vector3,velocity:Vector3,time:float) -> Vector3:
	return origin+velocity*time+Vector3.DOWN*(.5*GRAVITY*time*time)
