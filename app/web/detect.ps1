<#
  TrueRig donanim algilama araci
  - Sadece OKUR: islemci, ekran karti, RAM modulleri, anakart.
  - Hicbir sey yuklemez, ayar degistirmez, internete veri GONDERMEZ.
  - Bilgileri bir koda cevirir ve panoya kopyalar. Kodu TrueRig sayfasindaki
    kutuya sen yapistirirsin; arac kendiliginden hicbir site acmaz.

  Kullanim: powershell -NoProfile -ExecutionPolicy Bypass -File detect.ps1 [-Site https://...] [-Json]
#>
param(
  [string]$Site = '',
  [switch]$Json
)

$ErrorActionPreference = 'Stop'

# Pencere hemen kapanmasin; hata da okunabilsin.
function Wait-Close {
  if ($Json -or [Console]::IsInputRedirected) { return }
  Read-Host 'Kapatmak icin Enter tusuna bas' | Out-Null
}
trap {
  Write-Host 'Donanim okunamadi. Parcalarini TrueRig icinde elle secebilirsin.' -ForegroundColor Red
  Write-Host $_
  Wait-Close
  exit 1
}

function Clean([string]$s) {
  if ($null -eq $s) { return $null }
  return ($s -replace '\s+', ' ').Trim()
}

$cpu   = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
$gpus  = @(Get-CimInstance -ClassName Win32_VideoController |
           ForEach-Object { Clean $_.Name } | Where-Object { $_ })
$ram   = @(Get-CimInstance -ClassName Win32_PhysicalMemory | ForEach-Object {
           [ordered]@{
             gb   = [int][math]::Round($_.Capacity / 1GB)
             mts  = [int]$(if ($_.ConfiguredClockSpeed) { $_.ConfiguredClockSpeed } else { $_.Speed })
             type = [int]$_.SMBIOSMemoryType
           } })
$board = Get-CimInstance -ClassName Win32_BaseBoard | Select-Object -First 1

$report = [ordered]@{
  v       = 1
  cpu     = Clean $cpu.Name
  cores   = [int]$cpu.NumberOfCores
  threads = [int]$cpu.NumberOfLogicalProcessors
  gpus    = $gpus
  ram     = $ram
  board   = Clean ("{0} {1}" -f $board.Manufacturer, $board.Product)
}

$text = $report | ConvertTo-Json -Compress -Depth 4
if ($Json) { $text; return }

$code = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($text)).
          TrimEnd('=').Replace('+', '-').Replace('/', '_')

Write-Host ''
Write-Host 'Algilanan donanim:' -ForegroundColor Cyan
Write-Host ("  Islemci   : {0} ({1}C/{2}T)" -f $report.cpu, $report.cores, $report.threads)
$gpus | ForEach-Object { Write-Host "  Ekran k.  : $_" }
$total = ($ram | ForEach-Object { $_.gb } | Measure-Object -Sum).Sum
Write-Host ("  RAM       : {0} GB, {1} modul" -f $total, $ram.Count)
Write-Host ("  Anakart   : {0}" -f $report.board)
Write-Host ''

try { Set-Clipboard -Value $code; Write-Host 'Kod panoya kopyalandi. TrueRig sayfasindaki kutuya yapistir.' -ForegroundColor Green }
catch { Write-Host 'Kod (kopyalayip siteye yapistirin):' -ForegroundColor Yellow }
Write-Host $code
Write-Host ''

if ($Site -match '^https://[^\s"]+$') {
  Start-Process ("{0}/#/detect?hw={1}" -f $Site.TrimEnd('/'), $code)
}
Wait-Close
