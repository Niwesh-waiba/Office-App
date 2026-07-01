# Claros Team - Android toolchain setup helper
# Run from the project root in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\tools\setup_android.ps1
#
# What it does:
#   1. Installs Android Studio via winget (if Java/JBR not found)
#   2. Points Flutter at Android Studio's bundled JDK
#   3. Accepts Android SDK licenses
#   4. Runs flutter doctor
#   5. Builds the debug signing config and prints your SHA-1 / SHA-256
#
# It is safe to re-run. Steps that are already done are skipped.

$ErrorActionPreference = "Stop"
function Info($m){ Write-Host "`n=== $m ===" -ForegroundColor Cyan }
function Ok($m){ Write-Host "OK  $m" -ForegroundColor Green }
function Warn($m){ Write-Host "!!  $m" -ForegroundColor Yellow }

# --- locate Android Studio's bundled JDK (jbr) ---
function Find-Jbr {
  $candidates = @(
    "C:\Program Files\Android\Android Studio\jbr",
    "$env:LOCALAPPDATA\Programs\Android Studio\jbr",
    "$env:ProgramFiles\Android\Android Studio\jbr"
  )
  foreach ($c in $candidates) { if (Test-Path (Join-Path $c "bin\java.exe")) { return $c } }
  return $null
}

Info "Step 1/5: Checking for Android Studio (Java)"
$jbr = Find-Jbr
if (-not $jbr) {
  Warn "Android Studio not found. Installing via winget (this is a large download)..."
  try {
    winget install --id Google.AndroidStudio -e --accept-source-agreements --accept-package-agreements
  } catch {
    Warn "winget install failed or winget is unavailable."
    Warn "Install Android Studio manually from https://developer.android.com/studio then re-run this script."
    exit 1
  }
  $jbr = Find-Jbr
  if (-not $jbr) {
    Warn "Installed, but couldn't auto-find the 'jbr' folder."
    Warn "Open Android Studio once, finish the setup wizard, then re-run this script."
    exit 1
  }
}
Ok "Found Java at: $jbr"
$env:JAVA_HOME = $jbr
$env:Path = "$jbr\bin;$env:Path"

Info "Step 2/5: Pointing Flutter at this JDK"
flutter config --jdk-dir "$jbr"
Ok "Flutter JDK configured"

Info "Step 3/5: Accepting Android SDK licenses (auto-answering yes)"
# Pipe a stream of 'y' to accept every license prompt
$y = ("y`n" * 50)
$y | flutter doctor --android-licenses
Ok "Licenses step done"

Info "Step 4/5: flutter doctor"
flutter doctor

Info "Step 5/5: Generating debug signing report (your SHA-1)"
$keystore = Join-Path $env:USERPROFILE ".android\debug.keystore"
if (-not (Test-Path $keystore)) {
  Warn "No debug.keystore yet - creating one with keytool..."
  & "$jbr\bin\keytool.exe" -genkeypair -v `
    -keystore $keystore -storepass android -keypass android `
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 `
    -dname "CN=Android Debug,O=Android,C=US"
}
Write-Host "`n--- COPY THE SHA1 AND SHA256 LINES BELOW ---`n" -ForegroundColor Magenta
& "$jbr\bin\keytool.exe" -list -v -alias androiddebugkey -keystore $keystore -storepass android -keypass android |
  Select-String -Pattern "SHA1|SHA256"
Write-Host "`n--------------------------------------------" -ForegroundColor Magenta

Info "DONE"
Write-Host "Next: paste the SHA1 value to your assistant, OR add it in" -ForegroundColor White
Write-Host "Firebase Console > Project settings > your Android app > Add fingerprint," -ForegroundColor White
Write-Host "then run:  flutterfire configure   (to refresh google-services.json)" -ForegroundColor White
