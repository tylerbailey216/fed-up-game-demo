extends RefCounted

# Verify the complete temporary file before replacing the previous checkpoint.
# Godot's virtual file writes precede the browser's asynchronous IndexedDB
# flush. Keep the most recent committed text across immediate page reloads.
# One localStorage key lets a story reset invalidate both files together.
const KEY:="fedup:campaign:v1"
static func web_update(changes:Dictionary) -> bool:
	var script:="""
		(() => {
			try {
				const key = %s;
				const files = JSON.parse(localStorage.getItem(key) || '{}');
				Object.assign(files, %s);
				const saved = JSON.stringify(files);
				localStorage.setItem(key, saved);
				return localStorage.getItem(key) === saved ? 'saved' : '';
			} catch (error) { console.warn('Campaign storage unavailable', error.name); return ''; }
		})()
	""" % [JSON.stringify(KEY),JSON.stringify(changes)]
	return JavaScriptBridge.eval(script)=="saved"

static func clear(paths:Array) -> Error:
	if not OS.has_feature("web") or paths.is_empty():return OK
	var changes:={}
	# Null masks an older IndexedDB file until the deletion reaches disk.
	for path in paths:changes[path]=null
	return OK if web_update(changes) else ERR_FILE_CANT_WRITE

static func read(config:ConfigFile,path:String) -> Error:
	if OS.has_feature("web"):
		var script:="""
			(() => {
				try {
					const files = JSON.parse(localStorage.getItem(%s) || '{}');
					const value = files[%s];
					return value === null ? '' : value;
				} catch (_) { return undefined; }
			})()
		""" % [JSON.stringify(KEY),JSON.stringify(path)]
		var data=JavaScriptBridge.eval(script)
		if data is String:
			if data.is_empty():return ERR_FILE_NOT_FOUND
			var parsed:=config.parse(data)
			if parsed!=OK:return parsed
			# Keep the existing filesystem backup/reset workflow in sync.
			if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path)!=data:
				replace_file(path,data)
			return OK
	return config.load(path)

static func write(config:ConfigFile,path:String) -> Error:
	var data:=config.encode_to_text()
	if OS.has_feature("web"):
		# The synchronous browser commit is authoritative. IndexedDB may still
		# be unavailable after a reload interrupted its previous flush.
		var changes:={}
		changes[path]=data
		if not web_update(changes):return ERR_FILE_CANT_WRITE
		if replace_file(path,data)!=OK:push_warning("Web checkpoint saved. Filesystem mirror pending.")
		return OK
	return replace_file(path,data)

static func replace_file(path:String,data:String) -> Error:
	var tmp:=path+".tmp"
	var file:=FileAccess.open(tmp,FileAccess.WRITE)
	if not file:return FileAccess.get_open_error()
	file.store_string(data)
	file.flush()
	var error:=file.get_error()
	file.close()
	if error!=OK:return error
	if FileAccess.get_file_as_string(tmp)!=data:return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path))
