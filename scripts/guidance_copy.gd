extends RefCounted
## Presentation only: existing story and route state remain authoritative.
static func objective(message:String) -> String:
	var text:=message.to_upper()
	for rule in [
		["WASD + SPACE", "DRIVE THROUGH PURPLE CHECKPOINT"], ["STEER + GAS", "DRIVE THROUGH PURPLE CHECKPOINT"],
		["DRIVE THROUGH PURPLE ROUTE", "DRIVE THROUGH PURPLE CHECKPOINT"],
		["RETURN BESIDE BORROWED", "RETURN TO YOUR TURKEY"],
		["BORROWED TURKEY DISABLED", "RETURN TO FARM TO RETRY"],
		["ORB EARNED / RETURN", "RETURN THE TURKEY"],
		["HARVEST DELIVERY /", "DELIVER THE HARVEST"],
		["MARKET HARVEST DESK /", "HAND OVER THE HARVEST"],
		["FARM / STOP", "RETURN THE TURKEY"],
		["FARM CONTRACT COMPLETE", "EXPLORE THE TOWN"],
		["TURKEY TRAIL FARM /", "VISIT TURKEY TRAIL FARM"],
		["TURKEY TRAIL JOB DESK", "VISIT THE FARM DESK"],
		["RETURN UNIFORM AT", "RETURN YOUR UNIFORM"],
		["WALK OVER GOLD-MARKED", "COLLECT THE MARKET PARCEL"],
		["RETURN TO MARKET DESK", "DELIVER THE MARKET PARCEL"],
		["MARKET DESK /", "ASK FOR WORK"],
		["ORB REACTING", "FOLLOW THE VIOLET SIGNAL"],
		["PAID $", "INVESTIGATE THE GLOW"],
		["ORB SECURED /", "EQUIP THE ORIGINAL ORB"],
		["POWER SOURCE RETURNED", "EXPLORE THE TOWN"],
		["MISSED BOX /", "RECOVER YOUR PARCEL"],
		["PARCEL IN FLIGHT", "WATCH THE LANDING"],
		["AIM ARC AT", "AIM AT THE ORANGE TARGET"],
		["RETURN BESIDE TRUCK", "RETURN TO YOUR TRUCK"],
		["MOVE TRUCK CLOSER", "PARK CLOSER TO THE ADDRESS"],
		["TAKE & AIM", "TAKE & AIM"],
		["BRAKE BY GOLD BAY", "PARK AT THE DELIVERY BAY"],
		["STOP IN GOLD BAY", "STOP IN THE GOLD BAY"],
		["TRUCK DISABLED /", "WAIT FOR THE TRUCK TO STOP"],
		["LET TRUCK SETTLE", "RECOVER YOUR TRUCK"],
		["DELIVERY COMPLETE /", "ANSWER DISPATCH"],
		["CHOOSE YOUR NEXT ACTION", "CHECK DISPATCH"],
		["TAP ENTER", "ENTER YOUR TRUCK"], ["PRESS X TO ENTER", "ENTER YOUR TRUCK"],
		["TRUCK ", "RETURN TO YOUR TRUCK"],
	]:
		if text.begins_with(rule[0]):return rule[1]
	if text.begins_with("WALK OVER BOXES"):return "COLLECT BOXES / "+text.get_slice("/",1).strip_edges()
	# Story-specific messages keep their leading instruction; controls and
	# secondary explanations belong in the nearby prompt or the job dialogue.
	return text.get_slice(" / ",0)

static func destination(label:String) -> String:
	return label.get_slice(" / ",0)

static func action(text:String,key:String,touch:bool) -> String:
	return text if touch else "["+key+"] "+text

static func feedback(message:String) -> String:
	var text:=message.to_upper()
	if text.begins_with("ROUTE CLEAR"):return "ROUTE COMPLETE"
	if text.begins_with("ROUTE ") and text.contains("CLEARED"):return "CHECKPOINT CLEARED"
	if text.begins_with("FOLLOW THE PURPLE ROUTE"):return "CHECKPOINTS REMAIN / FOLLOW PURPLE"
	if text.begins_with("COMPLETE ASSIGNED ORANGE"):return "DELIVER BOTH PARCELS FIRST"
	if text.begins_with("COLLECTION POINT"):return "STOP HERE TO FINISH YOUR RUN"
	if text.begins_with("PACKAGE ") and text.contains("CORRECT ADDRESS"):return "PACKAGE DELIVERED"
	if text.begins_with("PACKAGE RECOVERED"):return "PACKAGE RECOVERED"
	if text.begins_with("H-17"):return message
	if text.begins_with("PAYMENT RECEIVED"):return message
	for rule in [["HARVEST DELIVERED", "DELIVERED / +1 POWER ORB"], ["MARKET PARCEL COLLECTED", "PARCEL COLLECTED"], ["ORB STORED", "POWER ORB STORED"], ["POWER SOURCE RETURNED", "POWER ORB RETURNED"], ["ALL ", "LOAD SECURED"], ["COLLECTION INCOMPLETE", "COLLECT THE REMAINING BOXES"], ["STOP BEFORE LEAVING", "STOP TO EXIT"], ["WAIT UNTIL THE TRUCK LANDS", "LAND BEFORE EXITING"], ["NO SAFE SPACE", "FIND SPACE TO EXIT"], ["COMPANY VEHICLE RECLAIMED", "COMPANY VEHICLE UNAVAILABLE"]]:
		if text.begins_with(rule[0]):return rule[1]
	return ""
