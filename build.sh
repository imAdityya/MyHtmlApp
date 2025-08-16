#!/data/data/com.termux/files/usr/bin/bash
set -e

APP_NAME="MyHtmlApp"
PKG="com.example.myapp"
SDK="$HOME/android-sdk"
PLATFORM="$SDK/platforms/android-33/android.jar"
BT="$SDK/build-tools/33.0.0"

rm -rf build
mkdir -p build/{gen,classes,dex,apk}

# 1) Generate R.java
aapt package -f -m -J build/gen \
  -M app/src/main/AndroidManifest.xml \
  -S app/src/main/res \
  -I "$PLATFORM"

# 2) Compile Java (your code + generated R.java)
javac -source 1.8 -target 1.8 -encoding UTF-8 \
  -classpath "$PLATFORM" \
  -d build/classes \
  $(find app/src/main/java build/gen -name "*.java")

# 3) DEX
d8 --output build/dex build/classes

# 4) Create unsigned APK (adds assets + res)
aapt2 package -f -M app/src/main/AndroidManifest.xml \
  -S app/src/main/res \
  -A app/src/main/assets \
  -I "$PLATFORM" \
  -F build/apk/${APP_NAME}-unsigned.apk

# 5) Add classes.dex
cd build/apk
zip -u ${APP_NAME}-unsigned.apk ../dex/classes.dex

# 6) Zipalign
"$BT/zipalign" -p -f 4 ${APP_NAME}-unsigned.apk ${APP_NAME}-aligned.apk

# 7) Keystore (first time only)
if [ ! -f mykey.keystore ]; then
  keytool -genkey -v -keystore mykey.keystore -alias myalias \
    -keyalg RSA -keysize 2048 -validity 10000 -storepass password -keypass password \
    -dname "CN=${PKG}, OU=Dev, O=Dev, L=City, S=State, C=IN"
fi

# 8) Sign
"$BT/apksigner" sign --ks mykey.keystore --ks-pass pass:password \
  --key-pass pass:password --out ${APP_NAME}.apk ${APP_NAME}-aligned.apk

# 9) Copy to Downloads for easy install
mkdir -p /sdcard/Download
cp -f ${APP_NAME}.apk /sdcard/Download/${APP_NAME}.apk

echo
echo "✅ Build complete:"
echo "APK: $HOME/MyHtmlApp/build/apk/${APP_NAME}.apk"
echo "Also copied to: /sdcard/Download/${APP_NAME}.apk"
