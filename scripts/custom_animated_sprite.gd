@tool
class_name CustomAnimatedSprite
extends Sprite2D

@export_category("Animation")

# Keeps track of array size for editor auto-duplication
var _old_frames_size: int = 0

## The array of custom animation frames.
@export var frames: Array[CustomAnimationFrame] = []:
	set(value):
		if Engine.is_editor_hint():
			if value.size() > _old_frames_size and _old_frames_size > 0:
				# Find the newly added null element
				for i in range(value.size()):
					if value[i] == null and i > 0 and value[i-1] != null:
						# Deep duplicate the previous frame (so AtlasTextures are copied and can be edited independently)
						value[i] = value[i-1].duplicate(true)
			_old_frames_size = value.size()
			
			# Re-hook change signals for live updating in the viewport
			for f in _old_frames_cache:
				if f != null and f.is_connected("changed", _on_frame_changed):
					f.disconnect("changed", _on_frame_changed)
					
			_old_frames_cache.clear()
			for f in value:
				if f != null:
					_old_frames_cache.append(f)
					if not f.is_connected("changed", _on_frame_changed):
						f.connect("changed", _on_frame_changed)
						
		frames = value

var _old_frames_cache: Array[CustomAnimationFrame] = []

## How fast the animation should play in frames per second.
@export var fps: float = 12.0

## If true, the animation will restart from the beginning when it finishes.
@export var looping: bool = true

## If true, the animation will automatically play.
@export var autoplay: bool = true

@export_category("Editor")
## Toggle this on to let the animation play out live in the editor!
@export var preview_play_animation: bool = false:
	set(value):
		preview_play_animation = value
		if Engine.is_editor_hint():
			if value:
				play()
			else:
				stop()

## Use this slider in the editor to preview a specific frame live in the 2D scene!
@export var editor_preview_frame: int = 0:
	set(value):
		editor_preview_frame = value
		if Engine.is_editor_hint() and frames.size() > 0 and not preview_play_animation:
			editor_preview_frame = clamp(editor_preview_frame, 0, frames.size() - 1)
			_apply_frame(editor_preview_frame)

## Click this to quickly rotate the currently previewed frame by 90 degrees.
@export var rotate_current_90: bool = false:
	set(value):
		if value and frames.size() > 0:
			var idx = clamp(current_frame_index if preview_play_animation else editor_preview_frame, 0, frames.size() - 1)
			var f = frames[idx]
			if f != null:
				f.rotation_degrees += 90.0
				if f.rotation_degrees >= 360.0:
					f.rotation_degrees -= 360.0

var current_frame_index: int = 0
var _timer: float = 0.0
var _is_playing: bool = false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if autoplay and frames.size() > 0:
		play()
	elif frames.size() > 0:
		_apply_frame(0)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		# Sync viewport rotation back to the resource
		var active_idx = current_frame_index if preview_play_animation else editor_preview_frame
		if frames.size() > 0 and active_idx >= 0 and active_idx < frames.size():
			var f = frames[active_idx]
			if f != null and not is_equal_approx(rotation_degrees, f.rotation_degrees):
				f.rotation_degrees = rotation_degrees
		
		# If not playing in editor, stop processing animation logic
		if not preview_play_animation:
			return
		
	if not _is_playing or frames.size() == 0:
		return
		
	_timer += delta
	var time_per_frame: float = 1.0 / fps
	
	if _timer >= time_per_frame:
		_timer -= time_per_frame
		current_frame_index += 1
		
		if current_frame_index >= frames.size():
			if looping:
				current_frame_index = 0
			else:
				current_frame_index = frames.size() - 1
				stop()
				if Engine.is_editor_hint(): preview_play_animation = false
				
		_apply_frame(current_frame_index)
		if Engine.is_editor_hint(): editor_preview_frame = current_frame_index

func _on_frame_changed() -> void:
	if Engine.is_editor_hint() and not preview_play_animation:
		# Re-apply the current preview frame when ANY frame resource changes
		_apply_frame(clamp(editor_preview_frame, 0, max(0, frames.size() - 1)))

## Applies the visual data of a specific frame to the Sprite2D.
func _apply_frame(index: int) -> void:
	if index < 0 or index >= frames.size():
		return
		
	var frame = frames[index]
	if frame == null:
		texture = null
		return
	texture = frame.texture
	flip_h = frame.flip_h
	flip_v = frame.flip_v
	rotation_degrees = frame.rotation_degrees
	offset = frame.position_offset

## Starts playing the animation from the beginning.
func play() -> void:
	if frames.size() == 0:
		push_warning("CustomAnimatedSprite cannot play: no frames assigned.")
		return
		
	current_frame_index = 0
	_timer = 0.0
	_is_playing = true
	_apply_frame(0)

## Stops the animation on the current frame.
func stop() -> void:
	_is_playing = false

## Resumes playing the animation from the current frame.
func resume() -> void:
	if frames.size() > 0:
		_is_playing = true
