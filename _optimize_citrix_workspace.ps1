# ==============================================================================
# OPTIMISATION CITRIX WORKSPACE (GPU NVIDIA / ÉCRAN 2K)
# Exécuter dans PowerShell en tant qu'Administrateur
# ==============================================================================

Write-Host "1. Désactivation de l'accélération matérielle Citrix (HWacceleration)..." -ForegroundColor Cyan
$gfxPolicyPath = "HKLM:\SOFTWARE\Policies\Citrix\ICA Client\Graphics Engine"
New-Item -Path $gfxPolicyPath -Force | Out-Null
New-ItemProperty -Path $gfxPolicyPath -Name "HWacceleration" -Value 0 -PropertyType DWord -Force | Out-Null

Write-Host "2. Désactivation du rendu hybride Direct3D (UseD3DHybrid)..." -ForegroundColor Cyan
$d3dPath = "HKLM:\SOFTWARE\WOW6432Node\Citrix\ICA Client\Engine\Configuration\Advanced\Modules\GfxRender"
New-Item -Path $d3dPath -Force | Out-Null
New-ItemProperty -Path $d3dPath -Name "UseD3DHybrid" -Value 0 -PropertyType DWord -Force | Out-Null

Write-Host "3. Recherche de wfica32.exe et application du remplacement PPP (Appli)..." -ForegroundColor Cyan
$wfica = Get-ChildItem -Path "C:\Program Files", "C:\Program Files (x86)" -Filter "wfica32.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1

if ($wfica) {
    $exePath = $wfica.FullName
    Write-Host "   Exécutable trouvé : $exePath" -ForegroundColor Green

    # Applique l'équivalent de : Propriétés > Compatibilité > Remplacer la mise à l'échelle PPP élevée > Appli
    $layersPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
    New-Item -Path $layersPath -Force | Out-Null
    New-ItemProperty -Path $layersPath -Name $exePath -Value "~ HIGHDPIAWARE" -PropertyType String -Force | Out-Null
} else {
    Write-Warning "wfica32.exe introuvable automatiquement. Vérifiez le dossier d'installation de Citrix."
}

Write-Host "4. Arrêt des processus Citrix actifs pour appliquer les changements..." -ForegroundColor Cyan
$citrixProcesses = @("wfica32", "CDViewer", "SelfService", "Receiver", "concentr", "wfcrun32")
Get-Process -Name $citrixProcesses -ErrorAction SilentlyContinue | Stop-Process -Force

Write-Host "5. Relance de Citrix Workspace..." -ForegroundColor Cyan
$selfService = Get-ChildItem -Path "C:\Program Files", "C:\Program Files (x86)" -Filter "SelfService.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($selfService) {
    Start-Process -FilePath $selfService.FullName
    Write-Host "   Citrix Workspace relancé avec succès." -ForegroundColor Green
}

# ==============================================================================
# ÉTAPES MANUELLES RESTANTES (NON AUTOMATISABLES EN POWERSHELL NATIF)
# ==============================================================================
#
# ÉTAPE MANUELLE A — Icône Citrix dans la barre des tâches (PPP élevé) :
#   1. En bas à droite près de l'horloge, faites un clic droit sur l'icône Citrix Workspace.
#   2. Ouvrez : Préférences avancées > PPP élevé (High DPI).
#   3. Sélectionnez : "Non, utiliser la résolution native" (ou "Oui" si le texte est trop petit).
#   4. Cliquez sur Enregistrer.
#
# ÉTAPE MANUELLE B — Panneau de configuration NVIDIA (RTX 5070 Ti / G-Sync) :
#   1. Clic droit sur le Bureau > Panneau de configuration NVIDIA.
#   2. Menu de gauche : Gérer les paramètres 3D > onglet Paramètres de programme.
#   3. Cliquez sur Ajouter > Parcourir > sélectionnez le chemin affiché à l'étape 3 (wfica32.exe).
#   4. Réglez :
#      - Technologie du moniteur         -> Taux de rafraîchissement fixe (évite le scintillement/lag G-Sync)
#      - Mode de gestion de l'alimentation -> Privilégier les performances maximales
#   5. Cliquez sur Appliquer en bas à droite.
# ==============================================================================

pause
