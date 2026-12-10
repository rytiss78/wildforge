extends Node
class_name PixelView
## HD pixel render core (see docs/hd-pixel-style.md).
## Wraps the scene's active camera and WorldEnvironment into a low-resolution
## SubViewport (window / PIXEL_SCALE) and blits it back over the whole window
## with nearest-neighbor filtering. Anything drawn on CanvasLayers with a layer
## above BLIT_LAYER (the HUD) stays sharp on top — the HD-2D split.

const PIXEL_SCALE: int = 4
const BLIT_LAYER: int = -10

var viewport: SubViewport
var _blit_layer: CanvasLayer
var _blit: TextureRect
var _enabled: bool = false
var _moved: Array[Node] = []
var _original_parent: Node
var _env_node: WorldEnvironment


func wrap(camera: Camera3D, environment: Environment = null) -> void:
	if _enabled or camera == null:
		return
	viewport = SubViewport.new()
	viewport.name = "PixelViewport"
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.handle_input_locally = false
	viewport.size = _buffer_size()
	add_child(viewport)
	# The camera moves into the pixel buffer; the identity node chain keeps its
	# global transform unchanged. The sky/lighting follows as a shared
	# Environment resource (not the world's node): worlds rebuild their
	# environment node on every realm change, and set_environment() rebinds
	# the live resource there. Without a resource the old behaviour stands:
	# a WorldEnvironment sitting next to the camera moves with it.
	_original_parent = get_parent()
	_moved = [camera]
	camera.reparent(viewport)
	if environment != null:
		_env_node = WorldEnvironment.new()
		_env_node.environment = environment
		viewport.add_child(_env_node)
	else:
		var parent := get_parent()
		for child in parent.get_children():
			if child is WorldEnvironment:
				_moved.append(child)
				child.reparent(viewport)
	_blit_layer = CanvasLayer.new()
	_blit_layer.name = "PixelBlit"
	_blit_layer.layer = BLIT_LAYER
	add_child(_blit_layer)
	_blit = TextureRect.new()
	_blit.texture = viewport.get_texture()
	_blit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_blit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# COVERED fills the window exactly: the buffer's rounded /4 size never
	# matches the window aspect to the pixel, and STRETCH_SCALE letterboxed
	# thin black bars instead of cropping the sub-pixel overflow.
	_blit.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_blit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blit_layer.add_child(_blit)
	get_viewport().size_changed.connect(_resize)
	_enabled = true


func enabled() -> bool:
	return _enabled


func unwrap() -> void:
	if not _enabled:
		return
	get_viewport().size_changed.disconnect(_resize)
	for node in _moved:
		if is_instance_valid(node) and _original_parent != null:
			# reparent, not add_child: the node still carries the viewport as
			# its parent, and add_child would refuse it and leave it inside the
			# viewport that is about to be freed.
			node.reparent(_original_parent)
	_enabled = false
	_moved.clear()
	_env_node = null
	_original_parent = null
	viewport.queue_free()
	viewport = null
	_blit_layer.queue_free()
	_blit_layer = null
	_blit = null


func set_environment(environment: Environment) -> void:
	if _enabled and _env_node != null and is_instance_valid(_env_node):
		_env_node.environment = environment


func _buffer_size() -> Vector2i:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return Vector2i(int(size.x / float(PIXEL_SCALE) / 2.0) * 2, int(size.y / float(PIXEL_SCALE) / 2.0) * 2)


func _resize() -> void:
	if viewport == null:
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	viewport.size = Vector2i(int(size.x / float(PIXEL_SCALE) / 2.0) * 2, int(size.y / float(PIXEL_SCALE) / 2.0) * 2)