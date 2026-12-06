extends RefCounted
## Only unique gemstone contacts count; body hits and duplicate callbacks do not.
var hits:=0
var seen:Dictionary={}
const REQUIRED:=3
func strike(part:String,shot_id:int) -> bool:
	if part!="gem" or shot_id<0 or hits>=REQUIRED or seen.has(shot_id):return false
	seen[shot_id]=true;hits+=1;return true
func defeated() -> bool:return hits>=REQUIRED
