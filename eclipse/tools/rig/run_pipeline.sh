#!/bin/bash
# Pipeline automático (sin Blender instalado): pip instala `bpy` (Blender oficial como módulo Python, gratuito).
# Uso: tools/rig/run_pipeline.sh /ruta/model_remesh.fbx [salida=FINAL_EXPORT]   (junto al FBX, opcional: carpeta texture/ con los 3 JPG)
set -e; D=$(cd "$(dirname "$0")" && pwd); SRC=$1; OUT=${2:-FINAL_EXPORT}; V=${VENV:-/tmp/eclipse_bv}; mkdir -p "$OUT"
[ -x "$V/bin/python" ] || { python3 -m venv "$V" && "$V/bin/pip" install -q bpy scipy numpy; }
P="$V/bin/python"; T=$(mktemp -d)
$P "$D/skin.py" -- "$SRC" "$T/stage1.blend"        # 1) esqueleto + pesos automáticos
$P "$D/build_all.py" -- "$T/stage1.blend" "$T"      # 2) 34 animaciones + controles IK/FK
$P "$D/export_final.py" -- "$T/anim.blend" "$OUT"   # 3) GLB + FBX + BLEND + clips sueltos + lista de clips
$P "$D/validate.py" -- "$OUT" "$SRC"                # 4) reimporta GLB/FBX y valida (sale con error si falla)
