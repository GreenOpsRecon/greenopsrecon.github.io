class_name ShipGrid
## Rejilla de colision y altura horneada (ship25.bin): 0 = bloqueado, v-1 = altura/0.02 m.
var x0: float; var z0: float; var cell: float; var nx: int; var nz: int
var g := PackedByteArray()

func load_file(path: String) -> void:
	var b := FileAccess.get_file_as_bytes(path)
	x0 = b.decode_float(0); z0 = b.decode_float(4); cell = b.decode_float(8)
	nx = int(b.decode_float(12)); nz = int(b.decode_float(16))
	g.resize(nx * nz)
	var o := 20; var p := 0
	while o + 2 < b.size():
		var n := b.decode_u16(o + 1)
		var v := b[o]
		for i in n: g[p + i] = v
		p += n; o += 3

func at(i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= nx or j >= nz: return 0
	return g[j * nx + i]

func walkable(x: float, z: float) -> bool:
	return at(floori((x - x0) / cell), floori((z - z0) / cell)) > 0

func height(x: float, z: float) -> float:
	var fx := (x - x0) / cell - 0.5; var fz := (z - z0) / cell - 0.5
	var i := floori(fx); var j := floori(fz); var tx := fx - i; var tz := fz - j
	var s := 0.0; var w := 0.0
	for e in [[i, j, (1 - tx) * (1 - tz)], [i + 1, j, tx * (1 - tz)], [i, j + 1, (1 - tx) * tz], [i + 1, j + 1, tx * tz]]:
		var v := at(e[0], e[1])
		if v > 0 and e[2] > 0.0:
			s += (v - 1) * 0.02 * e[2]; w += e[2]
	return s / w if w > 0.0 else 0.0
