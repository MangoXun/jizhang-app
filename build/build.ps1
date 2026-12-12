$ErrorActionPreference = 'Continue'

$root = 'D:\android-tools'
$jdk  = (Get-ChildItem (Join-Path $root 'jdk') -Directory | Select-Object -First 1).FullName
$sdk  = Join-Path $root 'sdk'
$bt   = Join-Path $sdk 'build-tools\34.0.0'
$plat = Join-Path $sdk 'platforms\android-34\android.jar'
$proj = Join-Path $root 'jizhang-apk'
$out  = Join-Path $root 'out'

$env:JAVA_HOME = $jdk
$env:PATH = (Join-Path $jdk 'bin') + ';' + $env:PATH

$aapt2     = Join-Path $bt 'aapt2.exe'
$zipalign  = Join-Path $bt 'zipalign.exe'
$apksigner = Join-Path $bt 'apksigner.bat'
$d8        = Join-Path $bt 'd8.bat'
$javac     = Join-Path $jdk 'bin\javac.exe'
$keytool   = Join-Path $jdk 'bin\keytool.exe'

if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Path $out -Force | Out-Null

Push-Location $proj
try {
    Write-Host '1/7 compile resources'
    New-Item -ItemType Directory -Path compiled -Force | Out-Null
    & $aapt2 compile --dir res -o compiled\res.zip
    if ($LASTEXITCODE -ne 0) { throw 'aapt2 compile failed' }

    Write-Host '2/7 link resources'
    New-Item -ItemType Directory -Path gen -Force | Out-Null
    & $aapt2 link -o "$out\base.apk" -I $plat --manifest AndroidManifest.xml -R compiled\res.zip --java gen --min-sdk-version 24 --target-sdk-version 34 -A assets
    if ($LASTEXITCODE -ne 0) { throw 'aapt2 link failed' }

    Write-Host '3/7 compile java'
    New-Item -ItemType Directory -Path classes -Force | Out-Null
    & $javac -source 8 -target 8 -nowarn -bootclasspath $plat -d classes src\com\dsh\jizhang\MainActivity.java src\com\dsh\jizhang\MyChromeClient.java gen\com\dsh\jizhang\R.java 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'javac failed' }

    Write-Host '4/7 dex'
    New-Item -ItemType Directory -Path dex -Force | Out-Null
    $classFiles = Get-ChildItem classes -Recurse -Filter *.class | ForEach-Object { $_.FullName }
    & $d8 --lib $plat --min-api 24 --output dex $classFiles
    if ($LASTEXITCODE -ne 0) { throw 'd8 failed' }
}
finally {
    Pop-Location
}

Write-Host '5/7 merge dex into apk'
$py = Join-Path $env:USERPROFILE '.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe'
$mergePy = Join-Path $env:TEMP 'merge_dex.py'
$merge = @'
import sys, zipfile, shutil, os
src, dex, dst = sys.argv[1], sys.argv[2], sys.argv[3]
shutil.copyfile(src, dst)
with zipfile.ZipFile(dst, "a", zipfile.ZIP_DEFLATED) as z:
    z.write(dex, "classes.dex")
print("merged bytes:", os.path.getsize(dst))
'@
Set-Content -Path $mergePy -Value $merge -Encoding ASCII
& $py $mergePy "$out\base.apk" "$proj\dex\classes.dex" "$out\unsigned.apk"
if ($LASTEXITCODE -ne 0) { throw 'merge failed' }

Write-Host '6/7 zipalign'
& $zipalign -f 4 "$out\unsigned.apk" "$out\aligned.apk"
if ($LASTEXITCODE -ne 0) { throw 'zipalign failed' }

Write-Host '7/7 sign'
$ks = Join-Path $root 'debug.keystore'
if (-not (Test-Path $ks)) {
    & $keytool -genkeypair -v -keystore $ks -alias androiddebugkey -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Android Debug,O=Android,C=US' 2>&1 | Out-Null
}
& $apksigner sign --ks $ks --ks-pass pass:android --key-pass pass:android --out "$out\jizhang.apk" "$out\aligned.apk"
if ($LASTEXITCODE -ne 0) { throw 'apksigner failed' }

& $apksigner verify --verbose "$out\jizhang.apk" | Select-Object -First 6
Write-Host ''
Write-Host ('APK: ' + (Join-Path $out 'jizhang.apk'))
Write-Host ('SIZE KB: ' + [math]::Round((Get-Item "$out\jizhang.apk").Length/1KB,1))



