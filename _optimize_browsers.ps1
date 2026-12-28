# ==============================================================================
# Firefox Configuration Script
# Disables: Built-in Translations, Password Saving, Form History, & Autofill
# ==============================================================================

# ------------------------------------------------------------------------------
# PART 1: System-Wide via policies.json (Requires Administrator Privileges)
# ------------------------------------------------------------------------------
$firefoxDir = "C:\Program Files\Mozilla Firefox\distribution"
$policyPath = Join-Path $firefoxDir "policies.json"

# Check if the current session truly has elevated Administrator privileges
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)

if (-not $isAdmin) {
    Write-Warning "Not running as Administrator. Skipping system-wide policies.json and applying user.js only."
} else {
    try {
        # Create the 'distribution' folder if it doesn't exist yet
        if (-not (Test-Path $firefoxDir)) {
            New-Item -Path $firefoxDir -ItemType Directory -Force | Out-Null
        }

        # If policies.json already exists, remove Read-Only / Hidden attributes that can trigger Access Denied
        if (Test-Path $policyPath) {
            $item = Get-Item -Path $policyPath -Force
            if ($item.Attributes -band [System.IO.FileAttributes]::ReadOnly) {
                $item.Attributes = $item.Attributes -bxor [System.IO.FileAttributes]::ReadOnly
            }
        }

        # Define the enterprise policy settings
        $policy = @{
            policies = @{
                # Disable password saving prompts and the built-in password manager
                OfferToSaveLogins         = $false
                PasswordManagerEnabled    = $false

                # Disable saving search and form input history
                DisableFormHistory        = $true

                # Disable saving and autofilling addresses and payment methods
                AutofillAddressEnabled    = $false
                AutofillCreditCardEnabled = $false

                # Disable Firefox's built-in page translation feature and lock it
                Preferences = @{
                    "browser.translations.enable" = @{
                        Value  = $false
                        Status = "locked"
                    }
                }
            }
        }

        # Convert to JSON and write as UTF-8 without BOM (cleaner for Firefox)
        $json = $policy | ConvertTo-Json -Depth 5
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($policyPath, $json, $utf8NoBom)

        Write-Host "Successfully wrote $policyPath" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to write policies.json: $($_.Exception.Message)"
        Write-Warning "Check if antivirus/Controlled Folder Access is blocking PowerShell or if Firefox is locking the file."
    }
}


# ------------------------------------------------------------------------------
# PART 2: Per-User via user.js (Applies to all existing profiles for current user)
# ------------------------------------------------------------------------------
$profilesPath = "$env:APPDATA\Mozilla\Firefox\Profiles"

# List of Firefox about:config preferences to disable
$prefs = @(
    'user_pref("browser.translations.enable", false);'               # Disable built-in translations
    'user_pref("signon.rememberSignons", false);'                    # Disable asking to save passwords
    'user_pref("browser.formfill.enable", false);'                   # Disable form and search history
    'user_pref("extensions.formautofill.addresses.enabled", false);' # Disable address autofill/saving
    'user_pref("extensions.formautofill.creditCards.enabled", false);' # Disable credit card autofill/saving
)

# Only proceed if the Firefox Profiles directory exists
if (Test-Path $profilesPath) {
    # Loop through every profile folder in the current user's AppData
    Get-ChildItem -Path $profilesPath -Directory | ForEach-Object {
        $userJs = Join-Path $_.FullName "user.js"

        # Read existing user.js content to avoid adding duplicate lines
        $existing = if (Test-Path $userJs) { Get-Content $userJs -Raw } else { "" }

        # Append each preference if it is not already present in the file
        foreach ($line in $prefs) {
            # Extract the preference name between the first pair of quotes
            $key = ($line -split '"')[1]

            if ($existing -notmatch [regex]::Escape($key)) {
                Add-Content -Path $userJs -Value $line -Encoding UTF8
            }
        }

        Write-Host "Updated user.js in profile: $($_.Name)" -ForegroundColor Green
    }
} else {
    Write-Warning "No Firefox Profiles folder found at $profilesPath"
}
