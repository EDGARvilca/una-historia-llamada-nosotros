#!/bin/sh
# Compila "Mi Lui" sin Gradle, usando las herramientas del Android SDK.
set -e
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-$LOCALAPPDATA/Android/Sdk}"
BT="$SDK/build-tools/35.0.0"; JAR="$SDK/platforms/android-35/android.jar"
OUT=build; rm -rf $OUT app/assets/www; mkdir -p $OUT/classes $OUT/dex app/assets/www
cp ../index.html ../musica.mp3 app/assets/www/ && cp -r ../fotos app/assets/www/

"$BT/aapt2" compile --dir app/res -o $OUT/res.zip
"$BT/aapt2" link -o $OUT/base.apk -I "$JAR" --manifest app/AndroidManifest.xml -A app/assets \
  --min-sdk-version 24 --target-sdk-version 35 --version-code ${VERSION_CODE:-1} --version-name ${VERSION_NAME:-1.0} \
  --java $OUT/gen $OUT/res.zip
javac -encoding UTF-8 -source 11 -target 11 -nowarn -Xlint:-options -cp "$JAR" -d $OUT/classes $(find app/src $OUT/gen -name '*.java')
cmd //c "$(cygpath -w "$BT/d8.bat")" --release --lib "$(cygpath -w "$JAR")" --min-api 24 --output "$(cygpath -w $OUT/dex)" $(find $OUT/classes -name '*.class' | xargs -n1 cygpath -w)
python -I -c "
import zipfile,sys
src=zipfile.ZipFile(sys.argv[1]); dst=zipfile.ZipFile(sys.argv[3],'w')
for i in src.infolist():
    n=zipfile.ZipInfo(i.filename,i.date_time); n.compress_type=i.compress_type; n.external_attr=i.external_attr
    dst.writestr(n,src.read(i.filename))
dst.write(sys.argv[2],'classes.dex',zipfile.ZIP_DEFLATED); dst.close()" $OUT/base.apk $OUT/dex/classes.dex $OUT/withdex.apk
"$BT/zipalign" -p -f 4 $OUT/withdex.apk $OUT/aligned.apk
[ -f milui.jks ] || keytool -genkeypair -keystore milui.jks -alias milui -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "${KS_PASS:?falta KS_PASS}" -keypass "$KS_PASS" -dname "CN=Mi Lui"
cmd //c "$(cygpath -w "$BT/apksigner.bat")" sign --ks milui.jks --ks-key-alias milui --ks-pass "pass:$KS_PASS" --out "$(cygpath -w ../MiLui.apk)" "$(cygpath -w $OUT/aligned.apk)"
cmd //c "$(cygpath -w "$BT/apksigner.bat")" verify --print-certs "$(cygpath -w ../MiLui.apk)" | head -3
ls -la ../MiLui.apk
