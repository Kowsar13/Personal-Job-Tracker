"""Run once from the project root AFTER `flutter create`. Idempotent.
Adds: notification/boot permissions + receivers, https <queries>, app label,
core-library desugaring (needed by flutter_local_notifications)."""
import os, re, sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
app = os.path.join(root, 'android', 'app')
manifest = os.path.join(app, 'src', 'main', 'AndroidManifest.xml')

# ---------- manifest ----------
m = open(manifest, encoding='utf-8').read()
if 'POST_NOTIFICATIONS' not in m:
    perms = (
        '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n'
        '    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>\n'
        '    <uses-permission android:name="android.permission.VIBRATE"/>\n'
    )
    m = m.replace('<application', perms + '    <application', 1)
if 'ScheduledNotificationReceiver' not in m:
    receivers = (
        '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />\n'
        '        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">\n'
        '            <intent-filter>\n'
        '                <action android:name="android.intent.action.BOOT_COMPLETED"/>\n'
        '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>\n'
        '                <action android:name="android.intent.action.QUICKBOOT_POWERON" />\n'
        '                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>\n'
        '            </intent-filter>\n'
        '        </receiver>\n'
    )
    m = m.replace('</application>', receivers + '    </application>', 1)
if 'scheme="https"' not in m:
    q = ('    <queries>\n'
         '        <intent>\n'
         '            <action android:name="android.intent.action.VIEW"/>\n'
         '            <data android:scheme="https"/>\n'
         '        </intent>\n'
         '    </queries>\n')
    if '<queries>' in m:
        m = m.replace('<queries>', '<queries>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>', 1)
    else:
        m = m.replace('</manifest>', q + '</manifest>')
m = re.sub(r'android:label="[^"]*"', 'android:label="Personal Job Tracker"', m, count=1)
open(manifest, 'w', encoding='utf-8').write(m)
print('manifest patched')

# ---------- gradle ----------
gradle = None
for name in ('build.gradle.kts', 'build.gradle'):
    p = os.path.join(app, name)
    if os.path.exists(p):
        gradle = p
        break
if gradle is None:
    sys.exit('Could not find android/app/build.gradle(.kts)')
g = open(gradle, encoding='utf-8').read()
kts = gradle.endswith('.kts')
if 'oreLibraryDesugaring' not in g:
    flag = 'isCoreLibraryDesugaringEnabled = true' if kts else 'coreLibraryDesugaringEnabled true'
    if re.search(r'compileOptions\s*\{', g):
        g = re.sub(r'(compileOptions\s*\{)', r'\1\n        ' + flag, g, count=1)
        dep = ('\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
               if kts else
               "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n")
        g += dep
        open(gradle, 'w', encoding='utf-8').write(g)
        print('gradle patched:', os.path.basename(gradle))
    else:
        print('!! compileOptions block not found - add desugaring by hand (see README)')
else:
    print('gradle already patched')

t = os.path.join(root, 'test', 'widget_test.dart')
if os.path.exists(t):
    os.remove(t)
    print('removed default widget_test.dart')
