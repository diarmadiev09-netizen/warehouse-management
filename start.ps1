# Жобаны бір командамен іске қосу:  powershell -ExecutionPolicy Bypass -File start.ps1
# 1) PostgreSQL контейнерін көтереді, 2) жұмыс істейтін JDK-ны табады, 3) Spring Boot қосымшасын іске қосады.
$ErrorActionPreference = "Continue"   # docker/java прогресті stderr-ге жазады — оны қате деп санамаймыз
$root = $PSScriptRoot

# --- 1. Docker ---
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Docker Desktop іске қосылмаған. Оны ашып, «Engine running» болғанша күтіп, қайта іске қосыңыз." -ForegroundColor Red
    exit 1
}
Push-Location $root
docker compose up -d
Pop-Location

# --- 2. JDK (21+) іздеу: JAVA_HOME → IntelliJ .jdks → Program Files ---
function Test-Jdk($dir) {
    if (-not $dir -or -not (Test-Path "$dir\bin\java.exe")) { return $false }
    $out = cmd /c "`"$dir\bin\java.exe`" -version 2>&1" | Out-String   # cmd арқылы: PS 5.1 stderr-ді қате деп санамайды
    return ($LASTEXITCODE -eq 0) -and ($out -match 'version "(\d+)' ) -and ([int]$Matches[1] -ge 21)
}
$candidates = @($env:JAVA_HOME) +
    (Get-ChildItem "$env:USERPROFILE\.jdks" -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | ForEach-Object FullName) +
    (Get-ChildItem "C:\Program Files\Java", "C:\Program Files\Eclipse Adoptium", "C:\Program Files\Microsoft" -Directory -ErrorAction SilentlyContinue |
        Where-Object Name -match 'jdk' | ForEach-Object FullName)
$jdk = $candidates | Where-Object { Test-Jdk $_ } | Select-Object -First 1
if (-not $jdk) {
    Write-Host "Жұмыс істейтін JDK 21+ табылмады. IntelliJ IDEA: File → Project Structure → SDK → Download JDK." -ForegroundColor Red
    exit 1
}
$env:JAVA_HOME = $jdk
Write-Host "JDK: $jdk" -ForegroundColor Green

# --- 3. Spring Boot ---
Write-Host "Қосымша іске қосылуда... Дайын болғанда браузерде ашыңыз: http://localhost:8080  (admin/admin123, keeper/keeper123)" -ForegroundColor Cyan
Write-Host "Тоқтату: Ctrl+C" -ForegroundColor Cyan
Push-Location "$root\app"
try { .\mvnw.cmd spring-boot:run } finally { Pop-Location }
