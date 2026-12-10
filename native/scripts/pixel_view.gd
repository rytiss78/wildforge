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


func wrap(camera: Camera3D) -> void:
	if _enabled or camera == null:
		return
	viewport = SubViewport.new()
	viewport.name = "PixelViewport"
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.handle_input_locally = false
	viewport.size = _buffer_size()
	add_child(viewport)
	# The world environment and the camera move into the pixel buffer; the
	# identity node chain keeps their global transforms unchanged.
	var parent := get_parent()
	for child in parent.get_children():
		if child == camera or child is WorldEnvironment:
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


func _buffer_size() -> Vector2i:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return Vector2i(int(size.x / float(PIXEL_SCALE) / 2.0) * 2, int(size.y / float(PIXEL_SCALE) / 2.0) * 2)


func _resize() -> void:
	if viewport == null:
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	viewport.size = Vector2i(int(size.x / float(PIXEL_SCALE) / 2.0) * 2, int(size.y / float(PIXEL_SCALE) / 2.0) * 2)