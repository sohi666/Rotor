class_name SqliteLite
extends RefCounted
## A tiny read-only SQLite reader, enough to read Rotor 1.0's key-value table (expo-sqlite's
## kv-store) on first launch of 2.0: file header, sqlite_schema, table b-trees (interior and leaf
## pages), overflow pages, the record format, and committed frames of a write-ahead log if one
## sits next to the database. No writes, no indexes, no SQL. Format: sqlite.org/fileformat.html

var _db := PackedByteArray()
var _page_size := 4096
var _usable := 4096
var _wal := {}   # page number -> PackedByteArray (newest committed copy)


static func open(path: String) -> SqliteLite:
	if not FileAccess.file_exists(path):
		return null
	var s := SqliteLite.new()
	s._db = FileAccess.get_file_as_bytes(path)
	if s._db.size() < 100 or s._db.slice(0, 15).get_string_from_ascii() != "SQLite format 3":
		return null
	var ps := (s._db[16] << 8) | s._db[17]
	s._page_size = 65536 if ps == 1 else ps
	s._usable = s._page_size - s._db[20]
	if FileAccess.file_exists(path + "-wal"):
		s._read_wal(FileAccess.get_file_as_bytes(path + "-wal"))
	return s


## Every row of a table, as Arrays of column values (int, float, String, PackedByteArray, null).
func rows(table: String) -> Array:
	for r in _scan(1):
		if r.size() >= 5 and str(r[0]) == "table" and str(r[1]) == table:
			return _scan(int(r[3]))
	return []


func _page(n: int) -> PackedByteArray:
	if _wal.has(n):
		return _wal[n]
	var at := (n - 1) * _page_size
	if at < 0 or at + _page_size > _db.size():
		return PackedByteArray()
	return _db.slice(at, at + _page_size)


func _read_wal(w: PackedByteArray) -> void:
	if w.size() < 32:
		return
	var ps := _u32(w, 8)
	var salt1 := _u32(w, 16)
	var salt2 := _u32(w, 20)
	var frames := {}
	var committed := {}
	var at := 32
	while at + 24 + ps <= w.size():
		if _u32(w, at + 8) != salt1 or _u32(w, at + 12) != salt2:
			break
		frames[_u32(w, at)] = w.slice(at + 24, at + 24 + ps)
		if _u32(w, at + 4) != 0:   # a commit frame: everything so far is durable
			committed = frames.duplicate()
		at += 24 + ps
	_wal = committed


func _scan(root: int) -> Array:
	var out := []
	var stack := [root]
	var guard := 0
	while not stack.is_empty() and guard < 100000:
		guard += 1
		var n: int = stack.pop_back()
		var p := _page(n)
		if p.is_empty():
			continue
		var h := 100 if n == 1 else 0
		var kind := p[h]
		var cells := (p[h + 3] << 8) | p[h + 4]
		if kind == 0x05:   # interior table page
			stack.append(_u32(p, h + 8))
			for i in cells:
				var cp := (p[h + 12 + 2 * i] << 8) | p[h + 13 + 2 * i]
				stack.append(_u32(p, cp))
		elif kind == 0x0d:   # leaf table page
			for i in cells:
				var cp := (p[h + 8 + 2 * i] << 8) | p[h + 9 + 2 * i]
				out.append(_record(_payload(p, cp)))
	return out


## A leaf cell's payload, following overflow pages when it does not fit on the page.
func _payload(p: PackedByteArray, at: int) -> PackedByteArray:
	var v := _varint(p, at)
	var total: int = v[0]
	at = v[1]
	at = _varint(p, at)[1]   # rowid
	var x := _usable - 35
	if total <= x:
		return p.slice(at, at + total)
	var m := ((_usable - 12) * 32 / 255) - 23
	var k := m + ((total - m) % (_usable - 4))
	var local := k if k <= x else m
	var out := p.slice(at, at + local)
	var next := _u32(p, at + local)
	var guard := 0
	while out.size() < total and next != 0 and guard < 10000:
		guard += 1
		var op := _page(next)
		if op.is_empty():
			break
		next = _u32(op, 0)
		out.append_array(op.slice(4, 4 + mini(_usable - 4, total - out.size())))
	return out


func _record(b: PackedByteArray) -> Array:
	var v := _varint(b, 0)
	var head_end: int = v[0]
	var at: int = v[1]
	var types := []
	while at < head_end:
		v = _varint(b, at)
		types.append(v[0])
		at = v[1]
	var out := []
	var body := head_end
	for t in types:
		if t == 0:
			out.append(null)
		elif t >= 1 and t <= 6:
			var size: int = [0, 1, 2, 3, 4, 6, 8][t]
			var n := 0
			for i in size:
				n = (n << 8) | b[body + i]
			if size < 8 and n >= (1 << (size * 8 - 1)):
				n -= 1 << (size * 8)
			out.append(n)
			body += size
		elif t == 7:
			out.append(_f64(b, body))
			body += 8
		elif t == 8 or t == 9:
			out.append(t - 8)
		elif t >= 12 and t % 2 == 0:
			var len: int = (t - 12) / 2
			out.append(b.slice(body, body + len))
			body += len
		elif t >= 13:
			var len2: int = (t - 13) / 2
			out.append(b.slice(body, body + len2).get_string_from_utf8())
			body += len2
		else:
			out.append(null)
	return out


static func _u32(b: PackedByteArray, at: int) -> int:
	return (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3]


## Big-endian IEEE double.
static func _f64(b: PackedByteArray, at: int) -> float:
	var le := PackedByteArray()
	for i in 8:
		le.append(b[at + 7 - i])
	return le.decode_double(0)


## SQLite varint: returns [value, next offset].
static func _varint(b: PackedByteArray, at: int) -> Array:
	var n := 0
	for i in 8:
		var c := b[at + i]
		n = (n << 7) | (c & 0x7f)
		if c < 0x80:
			return [n, at + i + 1]
	n = (n << 8) | b[at + 8]
	return [n, at + 9]
