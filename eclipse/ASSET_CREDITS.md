# Créditos de activos — PROJECT ECLIPSE · Zona 2 (Bosque de los Ancestros)

Todos los activos de la Zona 2 son **CC0 (dominio público)** de [Poly Haven](https://polyhaven.com) (licencia: https://polyhaven.com/license). Se usan con fines comerciales y sin atribución obligatoria; se acreditan igualmente. Descargados vía la API pública de Poly Haven y **procesados** (decimación, texturas reducidas, atlas/alfa) con `tools/` — no son los originales.

## Texturas PBR (terreno) · `assets/forest/tex/`
| Capa | Activo | Autor | Resolución usada |
|---|---|---|---|
| Hierba | `grass_ground` | Charlotte Baglioni | 2048 (color) + 1024 (normal) |
| Suelo de bosque | `forrest_ground_01` | Rob Tuytel | 1024 + normal |
| Barro/hojarasca | `brown_mud_leaves_01` | Rob Tuytel | 1024 |
| Roca (triplanar) | `rock_face_03` | Dario Barresi, Rico Cilliers | 2048 + normal 1024 |
| Arena de orilla | `coast_sand_01` | Rob Tuytel | 1024 |
| Musgo | `mossy_rock` | Rob Tuytel | 1024 + normal |

## Modelos 3D (vegetación, rocas, ruinas) · `assets/forest/props/`
| Uso | Activo | Autor | Proceso |
|---|---|---|---|
| Árbol grande (3 LOD) | `jacaranda_tree` | Rob Tuytel, Rico Cilliers | de 3,9 M tris a 25 k / 5 k / 1,2 k (`tools` `treeprep`: hojas muestreadas, corteza simplificada) |
| Pinos jóvenes (2 LOD) | `pine_sapling_small` | Rob Tuytel, Rico Cilliers | 398 k → 3,5 k / 0,8 k |
| Helechos | `fern_02` | Rob Tuytel, Rico Cilliers | 6 k → 0,6 k |
| Arbustos | `shrub_03` | Rico Cilliers | 8 k → 0,8 k |
| Formaciones rocosas | `rock_moss_set_01` | Kless Gyzen | 63 k → 4 k |
| Rocas | `rock_07`, `rock_09` | Jenelle van Heerden | → 1,5 k |
| Tocones / troncos caídos | `tree_stump_01`, `dead_tree_trunk` | Rob Tuytel | → 1,2 k / 1,5 k |
| Estatuas | `gothic_statue` | Benny Weimer | 28 k → 5 k |

## Generado por nosotros (sin terceros)
- Relieve, ríos, lago y mapas de mezcla: `tools/forest.py` (ruido fBm + crestas, erosión de cauce; semilla fija) → `assets/zones/forest.bin`, `forest_ctl.png`, `forest_map.jpg`.
- Agua, cascada y luciérnagas: shaders propios (`src/forest.js`). Cristales: geometría propia con material emisivo.
- Poly Haven (CC0): `mossy_brick`, `mossy_cobblestone` → `assets/forest/tex/{brick,cobble}_{d,n}.jpg` (ruinas modulares, v51b).

## Enemigos animados (v61)
Quaternius «Easy Animated Enemy Pack», «Alien Animated», «Monster Pack Animated» (Spider, Wasp, Alien, Slime, Bat, Dragon, Skeleton) — CC0 1.0. Origen: repositorio espejo beep2bleep/FreeAssetsByKenneyNLandQuaternius (licencia CC0 del autor). Convertidos FBX→GLB con `tools/enemies/fbx2glb.py` (Blender/bpy); `assets/enemies/*.glb` conservan rig y clips originales.

- `assets/hero/q_sword_slash.glb`: animación «Man_SwordSlash» de Quaternius (Animated Men Characters, CC0) retargeteada al héroe con `tools/enemies/retarget_to_hero.py`.
