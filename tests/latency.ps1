# Клиент-серверлік жауап уақытын өлшеу (ғылыми-зерттеу жұмысының 2-эксперименті)
# REST endpoint-тің толық HTTP жауап уақыты (curl time_total) мен
# сол endpoint орындайтын SQL-дің дерекқордағы уақыты (EXPLAIN ANALYZE) салыстырылады.
# Алдын ала: docker compose up -d және қосымша іске қосылған (start.ps1).
param([int]$Warmup = 5, [int]$Runs = 30, [string]$Base = "http://localhost:8080")
$ErrorActionPreference = "Continue"
$out = Join-Path $PSScriptRoot "..\docs\results"
$cred = "keeper:keeper123"

$cases = @(
    @{ Code = "E1"; Url = "/api/reports/low-stock";     Sql = "SELECT * FROM fn_low_stock(NULL)" },
    @{ Code = "E2"; Url = "/api/stock";                 Sql = "SELECT warehouse_id, warehouse_name, product_id, sku, product_name, category_name, unit, quantity, min_stock, price, stock_value, stock_status FROM v_stock_details WHERE 1 = 1 ORDER BY warehouse_id, sku" },
    @{ Code = "E3"; Url = "/api/reports/monthly-sales"; Sql = "WITH monthly AS (SELECT date_trunc('month', m.movement_date)::DATE AS month, SUM(i.quantity * i.unit_price) AS sales, COUNT(DISTINCT m.movement_id) AS docs FROM movements m JOIN movement_items i ON i.movement_id = m.movement_id WHERE m.movement_type = 'OUT' GROUP BY 1) SELECT to_char(month, 'YYYY-MM') AS month, sales, docs, ROUND(100.0 * (sales - LAG(sales) OVER (ORDER BY month)) / NULLIF(LAG(sales) OVER (ORDER BY month), 0), 1) AS change_percent FROM monthly ORDER BY month" }
)

$rows = @()
foreach ($c in $cases) {
    # --- HTTP ---
    1..$Warmup | ForEach-Object { curl.exe -s -o NUL -u $cred "$Base$($c.Url)" | Out-Null }
    for ($k = 1; $k -le $Runs; $k++) {
        $t = curl.exe -s -o NUL -u $cred -H "X-Requested-With: XMLHttpRequest" -w "%{time_total};%{size_download};%{http_code}" "$Base$($c.Url)"
        $p = $t.Split(";")
        $rows += [pscustomobject]@{ code = $c.Code; layer = "http"; run = $k; ms = [math]::Round([double]::Parse($p[0], [Globalization.CultureInfo]::InvariantCulture) * 1000, 3); bytes = $p[1]; status = $p[2] }
    }
    # --- DB (сол SQL, EXPLAIN ANALYZE) ---
    $sql = $c.Sql.Replace("'", "''")
    $q = "DO `$`$ BEGIN FOR k IN 1..$Warmup LOOP PERFORM iros.measure('$sql'); END LOOP; END `$`$; " +
         "SELECT k, (iros.measure('$sql')).exec_ms FROM generate_series(1, $Runs) k;"
    $db = docker exec warehouse-postgres psql -U postgres -d warehouse_db -At -F ";" -c $q 2>$null
    foreach ($line in $db) {
        if ($line -match '^(\d+);([\d.]+)$') {
            $rows += [pscustomobject]@{ code = $c.Code; layer = "db"; run = [int]$Matches[1]; ms = [double]::Parse($Matches[2], [Globalization.CultureInfo]::InvariantCulture); bytes = ""; status = "" }
        }
    }
}
# --- Декомпозиция: HTTP-тің өзіндік құны және BCrypt аутентификациясының құны ---
$extra = @(
    @{ Code = "P0"; Args = @("$Base/api/public/info") },                          # аутентификациясыз, ДҚ-сыз
    @{ Code = "A0"; Args = @("-u", "keeper:wrong-pass", "$Base/api/stock") },     # BCrypt тексеру -> 401
    @{ Code = "A1"; Args = @("-u", $cred, "$Base/api/public/info") }               # BCrypt + ДҚ-сыз endpoint
)
foreach ($c in $extra) {
    1..$Warmup | ForEach-Object { curl.exe -s -o NUL @($c.Args) | Out-Null }
    for ($k = 1; $k -le $Runs; $k++) {
        $p = (curl.exe -s -o NUL -H "X-Requested-With: XMLHttpRequest" -w "%{time_total};%{size_download};%{http_code}" @($c.Args)).Split(";")
        $rows += [pscustomobject]@{ code = $c.Code; layer = "http"; run = $k; ms = [math]::Round([double]::Parse($p[0], [Globalization.CultureInfo]::InvariantCulture) * 1000, 3); bytes = $p[1]; status = $p[2] }
    }
}
$rows | Export-Csv (Join-Path $out "latency_results.csv") -NoTypeInformation -Encoding UTF8
$rows | Group-Object code, layer | ForEach-Object {
    $v = $_.Group.ms
    $avg = ($v | Measure-Object -Average).Average
    [pscustomobject]@{ case = $_.Name; n = $v.Count; avg_ms = [math]::Round($avg, 3)
        min = ($v | Measure-Object -Minimum).Minimum; max = ($v | Measure-Object -Maximum).Maximum }
} | Format-Table -AutoSize
