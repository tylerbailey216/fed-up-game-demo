extends "res://scripts/delivery_ledger.gd"
## Per-shift indices refer to exactly one original box throughout its lifecycle.
func assign(count:int) -> void:
	begin(count)
	for id in manifest:manifest[id]="hidden"

func discover(id:int) -> void:
	if manifest.get(id)=="hidden":manifest[id]="available"

func collect(id:int) -> bool:
	if receipt_issued or manifest.get(id)!="available":return false
	manifest[id]="aboard"
	return true

func recover(id:int) -> bool:
	if not super.recover(id):return false
	manifest[id]="recovered"
	return true

func secured() -> bool:
	return not manifest.is_empty() and unsecured_count()==0

func aboard() -> int:
	var count:=0
	for state in manifest.values():
		if state in ["aboard","recovered","submitted"]:count+=1
	return count

func ready() -> bool:
	return not receipt_issued and aboard()==manifest.size() and not manifest.is_empty()

func receipt(route_clear:bool,stopped:bool) -> Dictionary:
	var ticket:=super.receipt(route_clear,stopped)
	if not ticket.is_empty():
		for id in manifest:manifest[id]="submitted"
	return ticket
