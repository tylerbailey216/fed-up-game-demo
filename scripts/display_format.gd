extends RefCounted

static func clock(hour:float) -> String:
	var minutes:=floori(fposmod(hour,24.0)*60.0+.00001)%1440
	var h:=floori(minutes/60.0)
	return "%d:%02d %s" % [(h+11)%12+1,minutes%60,"PM" if h>=12 else "AM"]

static func date(parts:Dictionary) -> String:
	return "%02d/%02d/%04d" % [parts.month,parts.day,parts.year]
