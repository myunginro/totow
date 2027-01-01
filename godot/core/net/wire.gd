## Messages on the wire: a Dictionary of plain values, packed with var_to_bytes (never objects), zstd, cut into
## pieces. Also the version and the content hash of the hello.
extends RefCounted

const VERSION := GameEdition.V65_FORMAT
const MAGIC := 0x54
const HEAD := 13
const PIECE := 60000
const MAX_FROM_HOST := 8 * 1024 * 1024
const MAX_FROM_CLIENT := 64 * 1024


## Hash of the rules' content: both ends must play by the same numbers.
static func content_hash(edition := "") -> String:
	var files: Array = ["res://data/content.json", "res://data/region_names.json"]
	for dir: String in ["res://data/v4"] + (["res://data/v66"] if edition == GameEdition.V66 else []):
		var d := DirAccess.open(dir)
		if d != null:
			for f in d.get_files():
				if f.ends_with(".json"):
					files.append(dir + "/" + f)
	files.sort()
	var all := ""
	for f in files:
		# line endings differ between a Windows checkout and a Mac one
		all += FileAccess.get_file_as_string(f).replace("\r", "")
	return all.sha256_text()


static func pack(msg: Dictionary, id: int) -> Array:
	var raw := var_to_bytes(msg)
	var z := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var count := maxi(1, ceili(z.size() / float(PIECE)))
	var out: Array = []
	for i in count:
		var head := PackedByteArray()
		head.resize(HEAD)
		head.encode_u8(0, MAGIC)
		head.encode_u32(1, id)
		head.encode_u16(5, i)
		head.encode_u16(7, count)
		head.encode_u32(9, raw.size())
		out.append(head + z.slice(i * PIECE, (i + 1) * PIECE))
	return out


## Puts one sender's pieces back together. The link is reliable and in order, so one message at a time.
class Assembler:
	var limit: int
	var _id := -1
	var _next := 0
	var _raw := 0
	var _buf := PackedByteArray()
	var bad := 0

	func _init(max_raw: int) -> void:
		limit = max_raw

	## The message this piece completes, or null.
	func add(b: PackedByteArray) -> Variant:
		if b.size() <= HEAD or b.size() > HEAD + PIECE or b.decode_u8(0) != MAGIC:
			return _drop()
		var id := b.decode_u32(1)
		var i := b.decode_u16(5)
		var count := b.decode_u16(7)
		var raw := b.decode_u32(9)
		if raw < 8 or raw > limit or count < 1 or count > limit / PIECE + 2 or i >= count:
			return _drop()
		if i == 0:
			_id = id
			_next = 0
			_raw = raw
			_buf = PackedByteArray()
		if id != _id or i != _next or raw != _raw:
			return _drop()
		_next += 1
		_buf.append_array(b.slice(HEAD))
		if _next < count:
			return null
		var z := _buf
		_buf = PackedByteArray()
		_id = -1
		# a zstd frame, or decompress would complain out loud
		if z.size() < 6 or z.decode_u32(0) != 0xFD2FB528:
			return _drop()
		var plain_bytes := z.decompress(_raw, FileAccess.COMPRESSION_ZSTD)
		if plain_bytes.size() != _raw or plain_bytes.decode_u32(0) & 0xFF != TYPE_DICTIONARY:
			return _drop()
		var v = bytes_to_var(plain_bytes)
		return v if v is Dictionary else _drop()

	func _drop() -> Variant:
		bad += 1
		_id = -1
		_buf = PackedByteArray()
		return null


## Is this a client's plain message: simple types only, not too deep, not too long?
static func plain(v: Variant, depth := 0, budget: Array = [4000]) -> bool:
	budget[0] -= 1
	if depth > 8 or budget[0] < 0:
		return false
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_VECTOR2I:
			return true
		TYPE_FLOAT:
			return is_finite(v)
		TYPE_STRING:
			return v.length() <= 200
		TYPE_ARRAY:
			return v.size() <= 300 and v.all(func(x): return plain(x, depth + 1, budget))
		TYPE_DICTIONARY:
			if v.size() > 100:
				return false
			for k in v:
				if not k is String or k.length() > 60 or not plain(v[k], depth + 1, budget):
					return false
			return true
	return false
