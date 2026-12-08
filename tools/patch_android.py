#!/usr/bin/env python3
"""Ejecutar DESPUES de `flutter create --platforms=android .`
Agrega permisos al AndroidManifest y sube minSdk a 23."""
import re, pathlib

man = pathlib.Path('android/app/src/main/AndroidManifest.xml')
t = man.read_text(encoding='utf-8')
perms = [
    'android.permission.INTERNET',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.ACCESS_COARSE_LOCATION',
    'android.permission.CAMERA',
]
add = ''.join(f'    <uses-permission android:name="{p}"/>\n' for p in perms if p not in t)
queries = ('    <queries>\n'
           '        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>\n'
           '        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="mailto"/></intent>\n'
           '    </queries>\n') if '<queries>' not in t else ''
t = t.replace('<application', add + queries + '    <application', 1)
man.write_text(t, encoding='utf-8')

for name in ('android/app/build.gradle', 'android/app/build.gradle.kts'):
    p = pathlib.Path(name)
    if p.exists():
        g = p.read_text(encoding='utf-8')
        g = re.sub(r'minSdk(Version)?\s*=\s*(flutter\.minSdkVersion|\d+)', 'minSdk = 23', g)
        g = re.sub(r'minSdkVersion\s+(flutter\.minSdkVersion|\d+)', 'minSdkVersion 23', g)
        p.write_text(g, encoding='utf-8')
print('Android parcheado: permisos + minSdk 23')
