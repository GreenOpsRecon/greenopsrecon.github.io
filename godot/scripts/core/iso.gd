class_name Iso
## Proyeccion isometrica exacta del mapa (pixeles de ship.jpg <-> metros del mundo).
## Camara: guinada 45 grados mirando hacia (-X,-Z); arriba en pantalla = (-X,-Z).
const C := 0.70710678
static var S := 52.0
static var OX := 2000.0
static var OY := 480.0
static var T := 0.5106251612
static var CP := 0.8598

static func setup(j: Dictionary) -> void:
	S = j["S"]; OX = j["OX"]; OY = j["OY"]; T = j["T"]; CP = sqrt(1.0 - T * T)

## Mundo (X,Z,altura Y) -> pixel de la imagen.
static func to_px(x: float, z: float, y: float = 0.0) -> Vector2:
	return Vector2(OX + (x - z) * C * S, OY + (x + z) * C * T * S - y * CP * S)

## Entrada en pantalla (derecha=+x, arriba=+y) -> direccion en el mundo (unitaria).
static func screen_to_world(ix: float, iy: float) -> Vector2:
	var v := Vector2((ix - iy) * C, (-ix - iy) * C)
	return v.normalized() if v.length() > 0.0 else v

## Direccion de mundo -> indice de 8 vistas (0=S,1=SE,2=E,3=NE,4=N,5=NW,6=W,7=SW).
static func dir8(mx: float, mz: float) -> int:
	return posmod(roundi(atan2((mx - mz) * C, (mx + mz) * C) / (PI / 4.0)), 8)
