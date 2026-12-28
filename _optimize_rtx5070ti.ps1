# ============================================================
# Script d'optimisation Windows / GPU (RTX 5070 Ti + 7800X3D)
# A executer en tant qu'administrateur
# ============================================================

Write-Host "`n=== 1. Plan d'alimentation Windows ===" -ForegroundColor Cyan
# Active "Performances elevees"
$highPerfGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
powercfg /setactive $highPerfGuid | Out-Null

# Desactive la mise en veille PCIe (Link State Power Management = Off) pour eviter les micro-latences GPU
powercfg /setacvalueindex $highPerfGuid SUB_PCIEXPRESS ASPM 0
powercfg /setactive $highPerfGuid | Out-Null

Write-Host "Plan actif : " -NoNewline
powercfg /getactivescheme

Write-Host "`n=== 2. HAGS (Planification GPU materielle) ===" -ForegroundColor Cyan
$gfxPath = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"
$currentHags = (Get-ItemProperty -Path $gfxPath -Name HwSchMode -ErrorAction SilentlyContinue).HwSchMode
$needsReboot = $false

if ($currentHags -ne 2) {
    Set-ItemProperty -Path $gfxPath -Name HwSchMode -Value 2 -Type DWord
    Write-Host "HAGS active (2). Un redemarrage sera necessaire." -ForegroundColor Yellow
    $needsReboot = $true
} else {
    Write-Host "HAGS etait deja active (2)." -ForegroundColor Green
}

Write-Host "`n=== 3. Mode Jeu Windows (Game Mode) ===" -ForegroundColor Cyan
$gameBarPath = "HKCU:\Software\Microsoft\GameBar"
if (-not (Test-Path $gameBarPath)) {
    New-Item -Path $gameBarPath -Force | Out-Null
}
Set-ItemProperty -Path $gameBarPath -Name "AutoGameModeEnabled" -Value 1 -Type DWord
Write-Host "Mode Jeu Windows active (AutoGameModeEnabled = 1)." -ForegroundColor Green

Write-Host "`n=== 4. Etat actuel du GPU (nvidia-smi) ===" -ForegroundColor Cyan
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    nvidia-smi --query-gpu=name,pstate,power.draw,power.limit,power.max_limit,clocks.gr,clocks.mem,temperature.gpu --format=csv
} else {
    Write-Host "nvidia-smi introuvable dans le PATH." -ForegroundColor Red
}

Write-Host "`n=== Resume & Etape manuelle NVIDIA ===" -ForegroundColor Cyan
if ($needsReboot) {
    Write-Host "[!] Redemarre ton PC pour appliquer HAGS (DLSS 4 / Frame Generation)." -ForegroundColor Yellow
} else {
    Write-Host "[OK] Tous les reglages Windows sont deja en place." -ForegroundColor Green
}
Write-Host "Rappel Panneau NVIDIA -> Parametres de programme (non scriptable nativement) :" -ForegroundColor White
Write-Host "  - Parametres globaux : Mode de gestion de l'alimentation = Normal"
Write-Host "  - Jeux (ex. Call of Duty) / IA (LM Studio, Ollama) : Privilegier les performances maximales"
Write-Host "  - Mode de faible latence : Active (ou Ultra si NVIDIA Reflex n'est pas en jeu)`n"
