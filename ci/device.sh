set -eu
mkdir -p device
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
adb start-server
emulator -avd Harbor -no-window -no-snapshot -no-boot-anim -no-audio -gpu swiftshader -memory 3072 -cores 2 -skin 720x1280 -camera-back none > device/boot.log 2>&1 &
pid=$!
function finish_test() {
  tail -30 device/boot.log
  timeout 10 adb logcat -d -s godot Godot AndroidRuntime DEBUG Vulkan vulkan > device/game.log || true
  kill "$pid" || true
}
trap finish_test EXIT
for tick in {1..52}; do
  if ! kill -0 "$pid" 2>/dev/null; then exit 1; fi
  if timeout 4 adb shell getprop sys.boot_completed 2>/dev/null | grep -q 1; then break; fi
  sleep 3
done
timeout 10 adb shell getprop sys.boot_completed | grep -q 1
adb shell input keyevent 82
adb shell wm size 720x1280
adb shell wm density 280
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1
sleep 4
adb shell getprop ro.product.cpu.abilist
timeout 50 adb install build/Poirix.apk
pkg=com.woodlandwhitt.poirix
timeout 50 adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p "$pkg"
sleep 36
capture(){
  adb exec-out screencap -p > "device/$1.png"
  adb shell pidof "$pkg"
}
capture title
adb shell input tap 250 305       # New story
sleep 14
capture opening
adb shell input tap 1192 36       # Skip the prologue
# This phone is imaginary and slow: give the chapter up to five minutes to be put together.
for tick in {1..100}; do
  if timeout 10 adb logcat -d -s godot | grep -q 'Chapter 1 ready'; then break; fi
  sleep 3
done
timeout 10 adb logcat -d -s godot | grep 'Chapter 1 ready'
capture ready
sleep 45
capture beach
sleep 45
capture finn
adb logcat -d -s godot Godot AndroidRuntime | tail -40
if adb logcat -d -s godot Godot AndroidRuntime | grep -E 'SCRIPT ERROR|SHADER ERROR|Program linking failed|Convex decomposing failed|FATAL EXCEPTION'; then exit 1; fi
