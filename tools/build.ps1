$ErrorActionPreference = "Stop"

$Root = Resolve-Path "$PSScriptRoot\.."
$Src = "$Root\src"
$Tools = "$Root\.tools"
$Apktool = "$Tools\apktool.jar"
$BuildDir = "$Root\build"
$DistDir = "$Root\dist"
$KeyDir = "$Root\keys"

$BuildToolsDir = "C:\Users\matla\AppData\Local\Android\Sdk\build-tools\36.1.0"
$Zipalign = "$BuildToolsDir\zipalign.exe"
$Apksigner = "$BuildToolsDir\apksigner.bat"
$Keytool = "C:\Program Files\Java\jdk-26\bin\keytool.exe"
$Adb = "C:\Users\matla\AppData\Local\Android\Sdk\platform-tools\adb.exe"

Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $BuildDir
New-Item -ItemType Directory -Force -Path $BuildDir, $DistDir, $KeyDir | Out-Null

Write-Host ">> Compiling APK from $Src using apktool..."
$RawApk = "$BuildDir\spotivy-raw.apk"
java -jar "$Apktool" b "$Src" -o "$RawApk"

if (-not (Test-Path "$RawApk")) {
    Write-Error "apktool build failed: $RawApk not created."
}

Write-Host ">> Checking keystore..."
$Keystore = "$KeyDir\t.keystore"
if (-not (Test-Path $Keystore)) {
    Write-Host ">> Generating test keystore..."
    & "$Keytool" -genkeypair -keystore "$Keystore" -alias t -storepass testpass -keypass testpass -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Spotivy, O=Spotivy, C=IT"
}

$AlignedApk = "$BuildDir\spotivy-aligned.apk"
$SignedApk = "$DistDir\Spotivy-1.0.1-universal.apk"

Write-Host ">> Zip-aligning..."
if (Test-Path $AlignedApk) { Remove-Item $AlignedApk }
& "$Zipalign" -f -p 4 "$RawApk" "$AlignedApk"

Write-Host ">> Signing APK..."
if (Test-Path $SignedApk) { Remove-Item $SignedApk }
& "$Apksigner" sign --ks "$Keystore" --ks-pass "pass:testpass" --key-pass "pass:testpass" --out "$SignedApk" "$AlignedApk"

Write-Host ">> Installing APK on connected device..."
& "$Adb" install -r "$SignedApk"

Write-Host ">> Done! APK built, signed and installed: $SignedApk" -ForegroundColor Green
