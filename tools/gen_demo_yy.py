"""Writes the demo's .yy files and GMScreenCapture.yyp by hand (never gm-cli resourcetool): python tools/gen_demo_yy.py"""
import os, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
G = os.path.join(ROOT, 'source', 'GMScreenCapture_gml')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from demo_templates import *

# event file -> (number, type)
EV = {"Create_0": (0, 0), "Step_0": (0, 3), "Draw_0": (0, 8), "Draw_64": (64, 8), "Draw_75": (75, 8), "CleanUp_0": (0, 12)}
d = os.path.join(G, 'objects', 'obj_gsc_app')
write(os.path.join(d, 'obj_gsc_app.yy'), object_yy('obj_gsc_app', [EV[f[:-4]] for f in sorted(os.listdir(d)) if f.endswith('.gml')], None))
SCRIPTS = ["GMScreenCapture_Tools", "scr_gsc_demo", "scr_gsc_tests"]
for s in SCRIPTS:
    write(os.path.join(G, 'scripts', s, s + '.yy'), script_yy(s))
write(os.path.join(G, 'rooms', 'rm_gsc_demo', 'rm_gsc_demo.yy'), room_yy('rm_gsc_demo', ['obj_gsc_app']))

res = [("ExtensionCore", "extensions/ExtensionCore/ExtensionCore.yy"), ("GMScreenCapture", "extensions/GMScreenCapture/GMScreenCapture.yy")]
res += [(s, f"scripts/{s}/{s}.yy") for s in ["ExtensionCore_api", "ExtensionCore_exports", "GMScreenCapture_API"] + SCRIPTS]
res += [("obj_gsc_app", "objects/obj_gsc_app/obj_gsc_app.yy"), ("rm_gsc_demo", "rooms/rm_gsc_demo/rm_gsc_demo.yy")]
write(os.path.join(G, 'GMScreenCapture.yyp'), project_yy('GMScreenCapture', res, ['rm_gsc_demo']))
print('ok', len(res), 'resources')
