## Fester Vorrat gleicher Knoten. Der älteste wird wiederverwendet.
class_name NodePool
extends RefCounted

var _nodes: Array[Node] = []
var _next: int = 0


func _init(parent: Node, count: int, factory: Callable) -> void:
	for i: int in count:
		var node: Node = factory.call()
		parent.add_child(node)
		_nodes.append(node)


func take() -> Node:
	var node: Node = _nodes[_next]
	_next = (_next + 1) % _nodes.size()
	return node
