"""Puts into GMScreenCapture.yy what extgen's output lacks (run by tools/mac/extgen.sh; twice does no harm): the description,
the HTML5 file and the iOS framework. No permission and no text for the stores: on phones the extension only says NotSupported."""
import json, pathlib, re, subprocess, sys
ROOT = pathlib.Path(__file__).resolve().parents[1]
F = ROOT / 'source/GMScreenCapture_gml/extensions/GMScreenCapture/GMScreenCapture.yy'
d = json.loads(re.sub(r',(\s*[}\]])', r'\1', F.read_text(encoding='utf-8')))


def framework(n):
    return {"$GMExtensionFrameworkEntry": "", "%Name": n, "embed": 0, "name": n, "resourceType": "GMExtensionFrameworkEntry", "resourceVersion": "2.0",
            "weakReference": False}


d['description'] = 'A monitor or another program\'s window, live, as a surface of the game'
d['androidPermissions'] = []
d['androidcodeinjection'] = ''
d['iosSystemFrameworkEntries'] = [framework('Foundation.framework')]
d['iosThirdPartyFrameworkEntries'] = [framework('GMScreenCapture.xcframework')]
d['options'] = []
d['ioscodeinjection'] = ''
proxies = d['files'][0]['ProxyFiles']
if not any(p['name'] == 'GMScreenCapture.js' for p in proxies):
    proxies.insert(0, {"$GMProxyFile": "", "%Name": "GMScreenCapture.js", "name": "GMScreenCapture.js", "resourceType": "GMProxyFile", "resourceVersion": "2.0", "TargetMask": 5})
F.write_text(json.dumps(d, indent=2, ensure_ascii=False) + '\n', encoding='utf-8', newline='\n')
print('GMScreenCapture.yy:', len(d['files'][0]['functions']), 'functions')
