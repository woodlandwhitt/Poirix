set -euo pipefail
mkdir -p ~/.config/godot ~/.android build
touch build/.gdignore
tools="$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
key="$HOME/.android/debug.keystore"
if [[ ! -f "$key" ]]; then
  keytool -genkeypair -keystore "$key" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
fi
cat > ~/.config/godot/editor_settings-4.9.tres <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
export/android/debug_keystore = "$key"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
SETTINGS
godot --headless --import 2>&1 | tee /tmp/import.log
godot --headless --fixed-fps 60 -- --test 2>&1 | tee /tmp/play.log
grep -F 'POIRIX PASS' /tmp/play.log
apk=build/Poirix.apk
godot --headless --export-debug Android "$apk" 2>&1 | tee /tmp/export.log
"$tools/apksigner" verify --verbose "$apk"
analyzer="$ANDROID_HOME/cmdline-tools/latest/bin/apkanalyzer"
"$analyzer" manifest application-id "$apk" | grep -Fx 'com.woodlandwhitt.poirix'
unzip -Z1 "$apk" > /tmp/contents
grep -Fx 'lib/arm64-v8a/libgodot_android.so' /tmp/contents
grep -Fx 'assets/game.gdc' /tmp/contents
if grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR' /tmp/{export,import,play}.log; then exit 1; fi
(cd build && sha256sum Poirix.apk > SHA256SUMS)
timeout 100 xvfb-run -a godot --audio-driver Dummy --rendering-method gl_compatibility -- --photo 2>&1 | tee /tmp/render.log
if grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR' /tmp/render.log; then exit 1; fi
