extends RefCounted
## Stable consignment IDs and idempotent delivery receipts; no scene/physics ownership.
var job_id:=""
var manifest:Dictionary={}
var receipt_issued:=false
var load_lost:=false
var destinations:Dictionary={}

func begin(count:int,id:="") -> void:
	job_id=id if not id.is_empty() else "%d-%d" % [int(Time.get_unix_time_from_system()*1000000),randi()]
	manifest.clear();destinations.clear();receipt_issued=false;load_lost=false
	for i in count:manifest[i]="aboard"

func lose_load() -> void:
	if receipt_issued or load_lost:return
	load_lost=true
	for id in manifest:
		if manifest[id] in ["aboard","ready"]:manifest[id]="lost"

func recover(id:int) -> bool:
	if receipt_issued or not manifest.has(id) or not manifest[id] in ["lost","missed"]:return false
	manifest[id]="aboard";return true

func ready() -> bool:
	if not secured():return false
	for id in destinations:
		if manifest[id]!="delivered":return false
	return true

func secured() -> bool:
	for state in manifest.values():
		if not state in ["aboard","ready","delivered"]:return false
	return not manifest.is_empty()

func unsecured_count() -> int:
	var count:=0
	for state in manifest.values():
		if state in ["lost","in_flight","missed"]:count+=1
	return count

func assign_destination(id:int,destination:String) -> bool:
	if receipt_issued or not manifest.has(id) or manifest[id]!="aboard" or destination.is_empty() or destinations.has(id):return false
	destinations[id]=destination;return true

func prepare(id:int) -> bool:
	return transition(id,"aboard","ready")

func cancel_launch(id:int) -> bool:
	return transition(id,"ready","aboard")

func launch(id:int) -> bool:
	return transition(id,"ready","in_flight")

func miss(id:int) -> bool:
	return transition(id,"in_flight","missed")

func deliver(id:int,destination:String) -> bool:
	if str(destinations.get(id,""))!=destination or destination.is_empty():return false
	return transition(id,"in_flight","delivered")

func hand_over(id:int,destination:String) -> bool:
	if str(destinations.get(id,""))!=destination or destination.is_empty():return false
	return transition(id,"aboard","delivered")

func transition(id:int,before:String,after:String) -> bool:
	if receipt_issued or not destinations.has(id) or manifest.get(id,"")!=before:return false
	manifest[id]=after;return true

func receipt(route_clear:bool,stopped:bool) -> Dictionary:
	if receipt_issued or not route_clear or not stopped or not ready():return {}
	receipt_issued=true
	for id in manifest:manifest[id]="delivered"
	return {"job_id":job_id,"packages":manifest.size(),"delivered_at":Time.get_unix_time_from_system()}
