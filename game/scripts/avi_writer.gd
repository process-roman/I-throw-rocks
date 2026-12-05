class_name AviWriter
extends RefCounted
## Writes a Motion-JPEG .avi: every frame is a JPEG, so it needs no encoder, plays in VLC, QuickTime-less
## Windows players and every editor, and phones' share targets re-encode it on upload.
## Layout: RIFF 'AVI ' { LIST 'hdrl' { avih, LIST 'strl' { strh, strf } }, LIST 'movi' { '00dc' ... }, idx1 }.
## The sizes and frame counts aren't known up front, so close() goes back and fills them in.

var width := 0
var height := 0
var fps := 30
var frames := 0
var _f: FileAccess
var _index: Array[PackedInt32Array] = []   # [offset from 'movi', size] per frame
var _max_frame := 0
var _movi_fourcc := 0      # file position of the 'movi' fourcc: idx1 offsets count from here
var _movi_size_at := 0
var _avih_frames_at := 0
var _avih_buffer_at := 0
var _strh_length_at := 0
var _strh_buffer_at := 0


func open(path: String, w: int, h: int, frames_per_second: int = 30) -> bool:
	_f = FileAccess.open(path, FileAccess.WRITE)
	if _f == null:
		return false
	width = w
	height = h
	fps = frames_per_second
	_f.big_endian = false
	_cc("RIFF")
	_u32(0)                      # patched: file size - 8
	_cc("AVI ")
	_cc("LIST")
	_u32(4 + (8 + 56) + (8 + 4 + (8 + 56) + (8 + 40)))
	_cc("hdrl")
	_cc("avih")
	_u32(56)
	_u32(int(1000000.0 / fps))   # µs per frame
	_u32(0)                      # max bytes per second
	_u32(0)                      # padding granularity
	_u32(0x10)                   # AVIF_HASINDEX
	_avih_frames_at = _f.get_position()
	_u32(0)                      # patched: total frames
	_u32(0)                      # initial frames
	_u32(1)                      # streams
	_avih_buffer_at = _f.get_position()
	_u32(0)                      # patched: suggested buffer size
	_u32(w)
	_u32(h)
	for i in 4:
		_u32(0)
	_cc("LIST")
	_u32(4 + (8 + 56) + (8 + 40))
	_cc("strl")
	_cc("strh")
	_u32(56)
	_cc("vids")
	_cc("MJPG")
	_u32(0)                      # flags
	_f.store_16(0)               # priority
	_f.store_16(0)               # language
	_u32(0)                      # initial frames
	_u32(1)                      # scale
	_u32(fps)                    # rate: fps = rate / scale
	_u32(0)                      # start
	_strh_length_at = _f.get_position()
	_u32(0)                      # patched: length in frames
	_strh_buffer_at = _f.get_position()
	_u32(0)                      # patched: suggested buffer size
	_u32(0xFFFFFFFF)             # quality: default
	_u32(0)                      # sample size: varies
	_f.store_16(0)
	_f.store_16(0)
	_f.store_16(w)
	_f.store_16(h)
	_cc("strf")
	_u32(40)
	_u32(40)                     # BITMAPINFOHEADER size
	_u32(w)
	_u32(h)
	_f.store_16(1)               # planes
	_f.store_16(24)              # bits per pixel
	_cc("MJPG")
	_u32(w * h * 3)
	for i in 4:
		_u32(0)
	_cc("LIST")
	_movi_size_at = _f.get_position()
	_u32(0)                      # patched: movi size
	_movi_fourcc = _f.get_position()
	_cc("movi")
	return true


func add_frame(jpg: PackedByteArray) -> void:
	if _f == null:
		return
	var at := _f.get_position() - _movi_fourcc
	_cc("00dc")
	_u32(jpg.size())
	_f.store_buffer(jpg)
	if jpg.size() % 2 == 1:
		_f.store_8(0)            # chunks are word-aligned
	_index.append(PackedInt32Array([at, jpg.size()]))
	_max_frame = maxi(_max_frame, jpg.size())
	frames += 1


## Writes the index and the sizes; returns the number of frames written.
func close() -> int:
	if _f == null:
		return 0
	var movi_end := _f.get_position()
	_cc("idx1")
	_u32(_index.size() * 16)
	for e in _index:
		_cc("00dc")
		_u32(0x10)               # AVIIF_KEYFRAME: every MJPEG frame is one
		_u32(e[0])
		_u32(e[1])
	var end := _f.get_position()
	_patch(4, end - 8)
	_patch(_movi_size_at, movi_end - _movi_fourcc)
	_patch(_avih_frames_at, frames)
	_patch(_strh_length_at, frames)
	_patch(_avih_buffer_at, _max_frame + 8)
	_patch(_strh_buffer_at, _max_frame + 8)
	_f.close()
	_f = null
	return frames


func _patch(at: int, value: int) -> void:
	_f.seek(at)
	_u32(value)
	_f.seek_end()


func _cc(s: String) -> void:
	_f.store_buffer(s.to_ascii_buffer())


func _u32(v: int) -> void:
	_f.store_32(v)
