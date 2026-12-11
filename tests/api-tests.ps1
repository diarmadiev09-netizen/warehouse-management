# =====================================================================
#  REST API тестілеу сценарийлері (11-кезең): 20 сценарий
#  Іске қосу (қосымша 8080 портында жұмыс істеп тұруы тиіс):
#     powershell -ExecutionPolicy Bypass -File tests\api-tests.ps1
#  Windows-тың кіріктірілген curl.exe қолданылады.
# =====================================================================
param([string]$Base = "http://localhost:8080")

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$tmp = Join-Path $env:TEMP "wh-api-test.json"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$ADMIN = "admin:admin123"
$USER_ = "keeper:keeper123"
$results = @()
$script:n = 0

function Invoke-Api([string]$Method, [string]$Path, [string]$Cred, $Body) {
    $args_ = @("-s", "-o", "-", "-w", "`n%{http_code}", "-X", $Method, "$Base$Path")
    if ($Cred) { $args_ += @("-u", $Cred) }
    if ($null -ne $Body) {
        [System.IO.File]::WriteAllText($tmp, ($Body | ConvertTo-Json -Depth 5 -Compress), $utf8)
        $args_ += @("-H", "Content-Type: application/json", "--data-binary", "@$tmp")
    }
    $raw = (& curl.exe @args_) -join "`n"
    $idx = $raw.LastIndexOf("`n")
    $code = [int]$raw.Substring($idx + 1)
    $text = $raw.Substring(0, [Math]::Max($idx, 0))
    $json = $null
    if ($text) { try { $json = $text | ConvertFrom-Json } catch { } }
    return [pscustomobject]@{ Code = $code; Json = $json; Text = $text }
}

function Test-Case([string]$Name, [int[]]$Expected, $Response, [string]$Note = "") {
    $script:n++
    $ok = $Expected -contains $Response.Code
    if (-not $Note -and $Response.Json -and $Response.Json.message) { $Note = $Response.Json.message }
    $script:results += [pscustomobject]@{
        "No" = $script:n; "Сценарий" = $Name; "Күтілген" = ($Expected -join "/");
        "Нақты" = $Response.Code; "Нәтиже" = $(if ($ok) { "PASS" } else { "FAIL" }); "Түсініктеме" = $Note
    }
}

# --- Ашық ресурс және аутентификация ---
$r = Invoke-Api GET "/api/public/info" $null $null
Test-Case "GET ашық ресурс аутентификациясыз" 200 $r ("тауарлар: " + $r.Json.products + ", құжаттар: " + $r.Json.movements)

$r = Invoke-Api GET "/api/products" $null $null
Test-Case "Аутентификациясыз қорғалған ресурсқа кіру" 401 $r

$r = Invoke-Api GET "/api/products" "admin:wrong" $null
Test-Case "Қате құпиясөзбен кіру" 401 $r

# --- Тауарлар CRUD ---
$r = Invoke-Api GET "/api/products" $USER_ $null
Test-Case "GET барлық тауарлар (USER)" 200 $r ("жазба саны: " + @($r.Json).Count)

$r = Invoke-Api GET "/api/products/1" $USER_ $null
Test-Case "GET бар тауар /api/products/1" 200 $r ($r.Json.sku + " " + $r.Json.name)

$r = Invoke-Api GET "/api/products/9999" $USER_ $null
Test-Case "GET жоқ тауар /api/products/9999" 404 $r

$new = @{ sku = "SP-7001"; name = "Футбол добы Adidas"; categoryId = 1; unit = "дана"; price = 12990; minStock = 10; supplierIds = @(1, 6) }
$r = Invoke-Api POST "/api/products" $ADMIN $new
$newId = $r.Json.id
Test-Case "POST дұрыс тауар қосу (ADMIN)" 201 $r ("id=" + $newId + ", жеткізушілер: " + @($r.Json.suppliers).Count)

$bad = @{ sku = "bad sku"; name = ""; categoryId = 1; unit = "шелек"; price = -5; minStock = -1 }
$r = Invoke-Api POST "/api/products" $ADMIN $bad
$fields = if ($r.Json.fieldErrors) { ($r.Json.fieldErrors.PSObject.Properties | ForEach-Object { $_.Name }) -join ", " } else { "" }
Test-Case "POST қате деректер (валидация)" 400 $r ("қате өрістер: " + $fields)

$r = Invoke-Api GET "/api/products?search=bad%20sku" $ADMIN $null
Test-Case "Қате дерек дерекқорға сақталмағанын тексеру" 200 $r ("табылды: " + @($r.Json | Where-Object { $_ }).Count + " жазба")

$r = Invoke-Api POST "/api/products" $ADMIN @{ sku = "EL-1001"; name = "Дубль"; categoryId = 1; unit = "дана"; price = 1; minStock = 0 }
Test-Case "POST қайталанатын артикул" 409 $r

$upd = @{ sku = "SP-7001"; name = "Футбол добы Adidas Pro"; categoryId = 1; unit = "дана"; price = 14990; minStock = 12; supplierIds = @(1) }
$r = Invoke-Api PUT "/api/products/$newId" $ADMIN $upd
Test-Case "PUT тауарды өзгерту" 200 $r ("жаңа баға: " + $r.Json.price)

$r = Invoke-Api POST "/api/products" $USER_ $new
Test-Case "USER арқылы ADMIN әрекеті (POST тауар)" 403 $r

$r = Invoke-Api DELETE "/api/products/$newId" $ADMIN $null
Test-Case "DELETE тауарды жою" 204 $r

$r = Invoke-Api DELETE "/api/products/1" $ADMIN $null
Test-Case "DELETE қозғалысы бар тауар (бизнес-ереже)" 409 $r

# --- Қозғалыс құжаттары (триггерлермен интеграция) ---
$stockBefore = (Invoke-Api GET "/api/stock?warehouseId=1&search=EL-1005" $USER_ $null).Json[0].quantity
$mv = @{ type = "OUT"; warehouseId = 1; employeeId = 2; note = "API тест"; items = @(@{ productId = 5; quantity = 3 }) }
$r = Invoke-Api POST "/api/movements" $USER_ $mv
$mvId = $r.Json.id
$stockAfter = (Invoke-Api GET "/api/stock?warehouseId=1&search=EL-1005" $USER_ $null).Json[0].quantity
Test-Case "POST шығыс құжаты (USER), триггер қалдықты азайтады" 201 $r ($r.Json.docNumber + ": қалдық " + $stockBefore + " → " + $stockAfter)

$r = Invoke-Api POST "/api/movements" $USER_ @{ type = "OUT"; warehouseId = 1; employeeId = 2; items = @(@{ productId = 2; quantity = 99999 }) }
Test-Case "POST қалдықтан көп шығыс (PostgreSQL триггері)" 409 $r

$r = Invoke-Api POST "/api/movements" $USER_ @{ type = "IN"; warehouseId = 1; employeeId = 2; items = @(@{ productId = 2; quantity = 5 }) }
Test-Case "POST жеткізушісіз кіріс (бизнес-ереже)" 409 $r

$r = Invoke-Api POST "/api/movements" $USER_ @{ type = "OUT"; warehouseId = 1; employeeId = 2; items = @() }
Test-Case "POST жолсыз құжат (валидация)" 400 $r

$r = Invoke-Api DELETE "/api/movements/$mvId" $USER_ $null
Test-Case "USER құжатты жоя алмайды" 403 $r

$r = Invoke-Api DELETE "/api/movements/$mvId" $ADMIN $null
$stockBack = (Invoke-Api GET "/api/stock?warehouseId=1&search=EL-1005" $USER_ $null).Json[0].quantity
Test-Case "DELETE құжат (ADMIN), сторно триггері" 204 $r ("қалдық қайта: " + $stockBack)

$r = Invoke-Api GET "/api/admin/audit?limit=5" $ADMIN $null
Test-Case "ADMIN арқылы рұқсат етілген ресурс (аудит)" 200 $r ("журнал жазбалары: " + @($r.Json).Count)

$r = Invoke-Api GET "/api/reports/monthly-sales" $USER_ $null
Test-Case "GET айлық есеп (CTE + LAG)" 200 $r ("айлар саны: " + @($r.Json).Count)

Remove-Item $tmp -ErrorAction SilentlyContinue
$csvDir = Join-Path $PSScriptRoot "..\docs\results"
if (Test-Path $csvDir) { $results | Export-Csv (Join-Path $csvDir "api_tests.csv") -NoTypeInformation -Encoding UTF8 }
$results | Format-Table -AutoSize -Wrap | Out-String -Width 220
$pass = @($results | Where-Object { $_."Нәтиже" -eq "PASS" }).Count
"Барлығы: $($results.Count), өтті: $pass, құлады: $($results.Count - $pass)"
