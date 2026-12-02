<#
.SYNOPSIS
  檢查 rime/opencc/emoji_t.txt 的 emoji 是不是 Unicode 的標準寫法；加 -Fix 直接改好。

.DESCRIPTION
  拿 Unicode 官方的 emoji-test.txt 比對對照表裡每一個 emoji，只要不是 fully-qualified 就列出來。
  不標準的寫法在小狼毫上看得出來：
    ‧ 多一個 FE0F 接在不能接的地方（❤️ 後面再一個 FE0F、膚色後面接 FE0F）→ 多畫一個方塊，愛心掉回黑白
    ‧ 少了 FE0F（⛱ 👁‍🗨 🏳‍🌈）→ 畫成黑白字形，旗幟拆成兩個
    ‧ 結尾多一個 ZWJ（👌🏻‍）、不存在的組合（👯🏻 沒有膚色版本）→ 拆開或多一個色塊
  -Fix 的改法：去掉結尾的 ZWJ 與所有 FE0F 之後查標準寫法；查不到就依序試「拿掉性別」「拿掉膚色」。
  改完同一行出現重複的候選只留第一個。不在 emoji 清單裡的一般符號（🄯 ⛢ 🅬）不算 emoji，不檢查。
  emoji-test.txt 第一次會從 unicode.org 下載，存在 %TEMP%。

.EXAMPLE
  pwsh tools\emoji-check.ps1            # 只檢查；有問題 exit 1
  pwsh tools\emoji-check.ps1 -Fix       # 改好 emoji_t.txt，之後要跑 opencc-build.ps1 重編
#>
#Requires -Version 7
[CmdletBinding()]
param(
  [string]$Repo = (Split-Path $PSScriptRoot -Parent),
  [string]$UnicodeVersion = '16.0',
  [switch]$Fix
)
$ErrorActionPreference = 'Stop'
$file = Join-Path $Repo 'rime\opencc\emoji_t.txt'

# ── 讀 emoji-test.txt：序列 → 資格（fully-qualified／minimally-qualified／unqualified／component）──
$cache = Join-Path ([IO.Path]::GetTempPath()) "emoji-test-$UnicodeVersion.txt"
if (-not (Test-Path $cache)) {
  Write-Host "下載 Unicode emoji-test.txt $UnicodeVersion…"
  Invoke-WebRequest "https://unicode.org/Public/emoji/$UnicodeVersion/emoji-test.txt" -OutFile $cache -UseBasicParsing
}
# ⚠ 一律用 Ordinal 比字串：PowerShell 的 @{} 與 -eq／-ne 用語系比較，會把 FE0F、ZWJ 當成不存在（🆎️ 等於 🆎）
$ord = [StringComparer]::Ordinal
$status = [Collections.Generic.Dictionary[string,string]]::new($ord)   # 序列 → 資格
$fq = [Collections.Generic.Dictionary[string,string]]::new($ord)   # 去掉 FE0F 的序列 → 標準寫法
$emojiCps = [Collections.Generic.HashSet[int]]::new()   # 出現在任何 emoji 裡的字元（判斷「這個詞是不是 emoji」用）
foreach ($ln in [IO.File]::ReadAllLines($cache)) {
  if ($ln -notmatch '^([0-9A-F ]+?)\s*;\s*(\S+)\s*#') { continue }
  $cps = $Matches[1].Trim() -split '\s+' | ForEach-Object { [Convert]::ToInt32($_, 16) }
  $seq = -join ($cps | ForEach-Object { [char]::ConvertFromUtf32($_) })
  $status[$seq] = $Matches[2]
  foreach ($c in $cps) { if ($c -ge 0x80) { [void]$emojiCps.Add($c) } }   # 不算 keycap 的 0-9 # *
}
foreach ($k in @($status.Keys)) { if ($status[$k] -eq 'fully-qualified') { $fq[$k.Replace("$([char]0xFE0F)", '')] = $k } }

function Hex([string]$s) { ($s.EnumerateRunes() | ForEach-Object { '{0:X}' -f $_.Value }) -join ' ' }
function IsEmoji([string]$tok) { foreach ($r in $tok.EnumerateRunes()) { if ($emojiCps.Contains($r.Value)) { return $true } }; $false }

$FE0F = [string][char]0xFE0F
$skin = '\uD83C[\uDFFB-\uDFFF]'
$gender = "‍[♀♂]$"
function Repair([string]$tok) {
  $base = ($tok -replace '‍+$', '').Replace($FE0F, '')
  $tries = @($base, ($base -replace $gender, ''), ($base -replace $skin, ''), (($base -replace $gender, '') -replace $skin, ''))
  foreach ($t in $tries) { if ($fq.ContainsKey($t)) { return $fq[$t] } }
  $null
}

# ── 逐行檢查 ──
$raw = [IO.File]::ReadAllText($file, [Text.UTF8Encoding]::new($false))
$eol = if ($raw.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $raw -split [regex]::Escape($eol)
$bad = 0; $unfixable = 0; $total = 0; $changed = 0
for ($i = 0; $i -lt $lines.Count; $i++) {
  $ln = $lines[$i]
  $t = $ln.IndexOf("`t"); if ($t -lt 0) { continue }
  $seen = [Collections.Generic.HashSet[string]]::new($ord); $out = @()
  foreach ($tok in $ln.Substring($t + 1).Split(' ')) {
    $new = $tok
    if ($tok -and (IsEmoji $tok)) {
      $total++
      $q = $null; [void]$status.TryGetValue($tok, [ref]$q)
      if ($q -ne 'fully-qualified' -and $q -ne 'component') {
        $bad++
        $r = Repair $tok
        $what = if ($q) { $q } else { '不合法的序列' }
        if ($r) { Write-Host ("L{0} {1}`t{2} [{3}] {4} → {5} [{6}]" -f ($i + 1), $ln.Substring(0, $t), $tok, (Hex $tok), $what, $r, (Hex $r)); $new = $r }
        else { Write-Host ("L{0} {1}`t{2} [{3}] {4}，無法自動修正" -f ($i + 1), $ln.Substring(0, $t), $tok, (Hex $tok), $what) -ForegroundColor Red; $unfixable++ }
      }
    }
    if ($new -and -not $seen.Add($new)) { Write-Host ("L{0} {1}`t重複的 {2}" -f ($i + 1), $ln.Substring(0, $t), $new) -ForegroundColor Yellow; $bad++; continue }
    $out += $new
  }
  $nl = $ln.Substring(0, $t + 1) + ($out -join ' ')
  if (-not $ord.Equals($nl, $ln)) { $lines[$i] = $nl; $changed++ }
}

Write-Host ''
Write-Host "檢查了 $total 個 emoji（Unicode $UnicodeVersion），不標準的 $bad 個。"
if ($Fix -and $changed) {
  [IO.File]::WriteAllText($file, ($lines -join $eol), [Text.UTF8Encoding]::new($false))
  Write-Host "已修正 $changed 行。接著重編並跑回歸：" -ForegroundColor Green
  Write-Host '  pwsh tools\opencc-build.ps1'
  Write-Host '  pwsh tools\rime-test.ps1 -Sync -Mode basic'
  if ($unfixable) { Write-Host "還有 $unfixable 個無法自動修正，要手動處理。" -ForegroundColor Red; exit 1 }
  exit 0
}
if ($bad) { Write-Host '→ 加 -Fix 自動修正' -ForegroundColor Yellow; exit 1 }
Write-Host '全部是標準寫法。' -ForegroundColor Green
