# Genera assets/hero/anim_combat.glb con todos los clips de combate: /tmp/eclipse_bv/bin/python build.py
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import engine,clips as C
engine.build('/home/user/greenopsrecon.github.io/eclipse/assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb',C.CLIPS,'/home/user/greenopsrecon.github.io/eclipse/assets/hero/anim_combat.glb')
