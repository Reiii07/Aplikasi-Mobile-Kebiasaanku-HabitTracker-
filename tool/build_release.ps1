# Skrip Quality Gate & Build Release Android untuk KebiasaanKu (Soal F)
$ErrorActionPreference = "Stop"

Write-Host "1. Menjalankan flutter analyze..."
flutter analyze
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "2. Menjalankan flutter test..."
flutter test
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "3. Memastikan key.properties tersedia secara lokal..."
if (-not (Test-Path "android/key.properties")) {
    Write-Warning "android/key.properties belum ditemukan. Build akan memakai debug signing jika dilanjutkan."
}

Write-Host "4. Membangun APK Release..."
flutter build apk --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "5. Membangun App Bundle (AAB) Release..."
flutter build appbundle --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Selesai! Artefak rilis tersedia di:"
Write-Host " - build/app/outputs/flutter-apk/app-release.apk"
Write-Host " - build/app/outputs/bundle/release/app-release.aab"
