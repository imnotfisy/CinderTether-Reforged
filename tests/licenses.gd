extends SceneTree

func _initialize():
	var path = OS.get_environment("CINDER_LICENSE_OUT")
	if path.is_empty(): quit(1); return
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string(Engine.get_license_text()+"\n\n")
	var licenses = Engine.get_license_info()
	for name in licenses:
		file.store_string("===== "+str(name)+" =====\n"+str(licenses[name])+"\n\n")
	file.close()
	quit()
