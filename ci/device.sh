set -eu
mkdir -p device
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
image='system-images;android-34;google_apis;x86_64'
sdkmanager "emulator" "$image" >/dev/null
echo no | avdmanager create avd --name Harbor -k "$image" --device pixel_6
if [[ -e /dev/kvm ]]; then sudo chown "$USER" /dev/kvm; fi
emulator -avd Harbor -no-window -no-snapshot -no-boot-anim -no-audio -gpu swiftshader -camera-back none -camera-front none > /tmp/emulator.log 2>&1 &
pid=$!
trap 'tail -20 /tmp/emulator.log; adb logcat -d -s godot Godot AndroidRuntime > device/game.log; kill "$pid" || true' EXIT
timeout 190 bash -c 'adb wait-for-device; until adb shell getprop sys.boot_completed | grep -q 1; do sleep 3; done'
adb shell input keyevent 82
adb shell wm size 720x1280
adb shell wm density 280
adb shell getprop ro.product.cpu.abilist
timeout 50 adb install build/Poirix.apk
pkg=com.woodlandwhitt.poirix
timeout 30 adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1
sleep 17
capture(){
  adb exec-out screencap -p > "device/$1.png"
  adb shell pidof "$pkg"
}
capture menu
adb shell input tap 268 389
sleep 4
capture play
adb shell input tap 1155 617
sleep 3
adb shell input swipe 236 344 661 345 1250
sleep 2
capture sketch
adb shell input tap 1007 618
sleep 3
capture result
adb logcat -d -s godot Godot AndroidRuntime | tail -40
