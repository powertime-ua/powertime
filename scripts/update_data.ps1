# POWER TIME: збір графіків із svitlo.live у папку api\ (PowerShell, є у Windows 10/11)
# Формат: api\regions.json і api\<область>.json = {"e":0,"s":{"1.1":{"2026-12-20":"<48 символів>"}}}
# Символи: 1 — світло є, 2 — світла немає, 0 — даних немає (по півгодини; годинні дані дублюються).
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-Location -LiteralPath $PSScriptRoot\..

$regions = [ordered]@{
    'kyiv' = 'м. Київ'
    'kiivska-oblast' = 'Київська область'
    'lvivska-oblast' = 'Львівська область'
    'odeska-oblast' = 'Одеська область'
    'harkivska-oblast' = 'Харківська область'
    'dnipropetrovska-oblast' = 'Дніпропетровська область'
    'zaporizka-oblast' = 'Запорізька область'
    'poltavska-oblast' = 'Полтавська область'
    'sumska-oblast' = 'Сумська область'
    'chernigivska-oblast' = 'Чернігівська область'
    'cherkaska-oblast' = 'Черкаська область'
    'vinnitska-oblast' = 'Вінницька область'
    'zhitomirska-oblast' = 'Житомирська область'
    'volinska-oblast' = 'Волинська область'
    'rivnenska-oblast' = 'Рівненська область'
    'ternopilska-oblast' = 'Тернопільська область'
    'hmelnitska-oblast' = 'Хмельницька область'
    'ivano-frankivska-oblast' = 'Івано-Франківська область'
    'zakarpatska-oblast' = 'Закарпатська область'
    'chernivetska-oblast' = 'Чернівецька область'
    'mikolaivska-oblast' = 'Миколаївська область'
    'hersonska-oblast' = 'Херсонська область'
    'kirovogradska-oblast' = 'Кіровоградська область'
    'donetska-oblast' = 'Донецька область'
    'luganska-oblast' = 'Луганська область'
}
$fix = @{ 'zhitomirska-oblast' = 'jitomirska-oblast' }
$map = @{ '●'='1'; '+'='1'; '✕'='2'; '×'='2'; 'x'='2'; '±'='2'; '-'='0'; '–'='0' }   # ± (можливе) = відключення

function Get-PageText($url) {
    $wc = New-Object Net.WebClient
    $wc.Encoding = [Text.Encoding]::UTF8
    $wc.Headers['User-Agent'] = 'Mozilla/5.0 PowerTimeSite'
    $raw = $wc.DownloadString($url)
    $raw = [regex]::Replace($raw, '<(script|style)\b.*?</\1>', ' ', 'Singleline,IgnoreCase')
    $raw = [regex]::Replace($raw, '<[^>]+>', ' ')
    return [System.Net.WebUtility]::HtmlDecode($raw)
}

function Parse-Schedule($text, $today, $tomorrow) {
    $out = @{}
    foreach ($d in @(@($today, 'сьогодні'), @($tomorrow, 'завтра'))) {
        $date = $d[0]
        $ms = [regex]::Matches($text, 'Графік на ' + $d[1] + '\s*[-–—]\s*черга\s*(\d+\.\d+)', 'IgnoreCase')
        foreach ($m in $ms) {
            $q = $m.Groups[1].Value
            $start = $m.Index + $m.Length
            $chunk = $text.Substring($start, [Math]::Min(1500, $text.Length - $start))
            $syms = [regex]::Matches($chunk, '[●✕×±+\-–]')
            if ($syms.Count -ge 24) {
                $sb = New-Object Text.StringBuilder
                for ($i = 0; $i -lt 24; $i++) {
                    $c = $map[$syms[$i].Value]; if (-not $c) { $c = '0' }
                    [void]$sb.Append($c).Append($c)      # година -> дві півгодини
                }
                if (-not $out.ContainsKey($q)) { $out[$q] = @{} }
                $out[$q][$date] = $sb.ToString()
            }
        }
    }
    return $out
}

$utf8 = New-Object Text.UTF8Encoding($false)
$kyiv = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTime]::UtcNow, 'FLE Standard Time')
$inv = [Globalization.CultureInfo]::InvariantCulture
$today = $kyiv.ToString('yyyy-MM-dd', $inv)
$tomorrow = $kyiv.AddDays(1).ToString('yyyy-MM-dd', $inv)
New-Item -ItemType Directory -Force -Path 'api' | Out-Null

$list = @()
foreach ($slug in $regions.Keys) {
    $real = $slug; if ($fix.ContainsKey($slug)) { $real = $fix[$slug] }
    $url = 'https://svitlo.live/' + $real
    try {
        $text = Get-PageText $url
        $qs = Parse-Schedule $text $today $tomorrow
    } catch {
        Write-Host ('помилка ' + $url + ' : ' + $_.Exception.Message) -ForegroundColor Red
        continue
    }
    if ($qs.Count -eq 0) {
        $i = $text.IndexOf('Графік')
        if ($i -lt 0) { $i = 0 }
        $snip = $text.Substring($i, [Math]::Min(300, $text.Length - $i))
        Write-Host ('порожньо: ' + $url + ' | довжина тексту: ' + $text.Length + ' | уривок: ' + $snip) -ForegroundColor Yellow
        continue
    }
    $keys = $qs.Keys | Sort-Object { [int]($_.Split('.')[0]) }, { [int]($_.Split('.')[1]) }
    $parts = foreach ($k in $keys) {
        $days = ($qs[$k].Keys | Sort-Object | ForEach-Object { '"' + $_ + '":"' + $qs[$k][$_] + '"' }) -join ','
        '"' + $k + '":{' + $days + '}'
    }
    $json = '{"e":0,"s":{' + ($parts -join ',') + '}}'
    [IO.File]::WriteAllText((Join-Path (Get-Location) ('api\' + $slug + '.json')), $json, $utf8)
    $list += ,('["' + $slug + '","' + $regions[$slug] + '"]')
    Write-Host ('ок: ' + $regions[$slug] + ' (черг: ' + $qs.Count + ')')
}
if ($list.Count -eq 0) { Write-Host 'жодної області не прочитано — api\ не змінено' -ForegroundColor Red; exit 1 }
[IO.File]::WriteAllText((Join-Path (Get-Location) 'api\regions.json'), '[' + ($list -join ',') + ']', $utf8)
Write-Host ('готово, областей: ' + $list.Count) -ForegroundColor Green
