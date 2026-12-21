# Testler için ana sahne: kayıt düğümü çıkarılır, oyuncunun kaydı ne okunur ne yazılır.
extends RefCounted
static func sahne() -> Node:
	var main: Node = load("res://scenes/world/main.tscn").instantiate()
	main.get_node("SaveSystem").free()
	return main
