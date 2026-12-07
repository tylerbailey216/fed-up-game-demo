extends Node
var game:Node
func _process(_delta:float) -> void:
	if not OS.has_feature("web"):return
	var command:String=str(JavaScriptBridge.eval("window.fedupWindingCommand || ''"));JavaScriptBridge.eval("window.fedupWindingCommand=''")
	if command=="district":game.van.position=Vector3(108,.2,81);game.van.speed=0;game.van.planar_velocity=Vector3.ZERO
	var rects:Dictionary={};var factor:float=game.hud.size.x/720
	for key in game.touch_controls.regions:
		var rect:Rect2=game.touch_controls.regions[key];rects[key]=[rect.get_center().x*factor,rect.get_center().y*factor]
	JavaScriptBridge.eval("window.fedupWinding="+JSON.stringify({"speed":game.van.speed,"position":[game.van.position.x,game.van.position.z],"on_foot":game.cargo.on_foot,"regions":rects,"viewport":[game.hud.size.x,game.hud.size.y],"targets":game.package_launch.targets.size(),"pedestrians":game.city_life.citizens.size(),"cars":game.traffic.cars.size()}))
