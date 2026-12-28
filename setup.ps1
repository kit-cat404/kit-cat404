#requires -Version 5.1
<#
.SYNOPSIS
    Render README.md from README.template.md and (optionally) create + push the
    GitHub profile repository <username>/<username>.

.EXAMPLE
    .\setup.ps1 -Username Irsyad41 -Name "Irsyad Gani" -Push
#>
[CmdletBinding()]
param(
    [string]$Username = "kit-cat404",
    [string]$Name     = "kit-cat404",
    [string]$Role     = "Bug Bounty Hunter / Security Researcher / Automation",
    [string]$Bio      = "Bug bounty hunter and security researcher. I build zero-dependency recon tooling like bh.py (bughunt) and automate the boring parts of hunting: subdomain recon, fingerprinting, secret scanning, and report generation.",
    [string]$Email    = "kit-cat404@users.noreply.github.com",
    [string]$Typing   = "Bug Bounty Hunter;Recon Automation;Python Tooling;Security Researcher;Always Learning",
    [switch]$Push
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

if (-not $Email) {
    $gitEmail = (& git config --global user.email 2>$null)
    if ($gitEmail) { $Email = $gitEmail.Trim() } else { $Email = "$Username@users.noreply.github.com" }
}

# Typing SVG: ';' separates lines, everything must be URL-encoded.
$typingEncoded = ($Typing -split ';' | ForEach-Object { [uri]::EscapeDataString($_.Trim()) }) -join ';'

$templatePath = Join-Path $Root "README.template.md"
$readmePath   = Join-Path $Root "README.md"
if (-not (Test-Path $templatePath)) { throw "README.template.md not found in $Root" }

$readme = Get-Content -Raw -Encoding UTF8 $templatePath
$readme = $readme.Replace("{{USERNAME}}", $Username)
$readme = $readme.Replace("{{NAME}}", $Name)
$readme = $readme.Replace("{{ROLE}}", $Role)
$readme = $readme.Replace("{{BIO}}", $Bio)
$readme = $readme.Replace("{{TYPING}}", $typingEncoded)
$readme = $readme.Replace("{{EMAIL}}", $Email)
$readme = $readme.Replace("{{EMAIL_BADGE}}", $Email)
$readme = $readme.Replace("{{USERNAME}}", $Username)

# UTF-8 without BOM (GitHub renders it cleanly)
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($readmePath, $readme, $utf8NoBom)
Write-Host "[+] README.md written ($($readme.Length) chars) for user: $Username" -ForegroundColor Green

# Keep the hero banner in sync with -Name / -Role
$heroPath = Join-Path $Root "assets\hero.svg"
if (Test-Path $heroPath) {
    $hero = [System.IO.File]::ReadAllText($heroPath, [System.Text.Encoding]::UTF8)
    $upperName = $Name.ToUpperInvariant()
    $hero = [regex]::Replace($hero, '(letter-spacing="1">)[^<]*(</text>)', { param($m) $m.Groups[1].Value + $upperName + $m.Groups[2].Value })
    $hero = [regex]::Replace($hero, '(<tspan fill="#58c98a">")[^<]*("</tspan>)', { param($m) $m.Groups[1].Value + $Role + $m.Groups[2].Value })
    [System.IO.File]::WriteAllText($heroPath, $hero, $utf8NoBom)
    Write-Host "[+] assets/hero.svg synced" -ForegroundColor Green
}

if (-not (Test-Path (Join-Path $Root ".git"))) {
    git init -q
    git branch -M main
    Write-Host "[+] git repository initialized (main)" -ForegroundColor Green
}

git add -A
$status = git status --porcelain
if ($status) {
    git commit -q -m "chore: update GitHub profile README"
    Write-Host "[+] changes committed" -ForegroundColor Green
} else {
    Write-Host "[=] nothing to commit" -ForegroundColor DarkGray
}

$remoteUrl = "https://github.com/$Username/$Username.git"
$hasOrigin = (& git remote 2>$null) -contains "origin"
if (-not $hasOrigin) {
    git remote add origin $remoteUrl
    Write-Host "[+] remote origin -> $remoteUrl" -ForegroundColor Green
} else {
    $currentUrl = (& git remote get-url origin 2>$null)
    if ($currentUrl -ne $remoteUrl) {
        git remote set-url origin $remoteUrl
        Write-Host "[+] remote origin updated -> $remoteUrl" -ForegroundColor Green
    }
}

if ($Push) {
    $gh = Get-Command gh -ErrorAction SilentlyContinue
    if ($gh) {
        & gh auth status *> $null
        if ($LASTEXITCODE -eq 0) {
            $exists = (& gh repo view "$Username/$Username" --json name 2>$null)
            if (-not $exists) {
                gh repo create "$Username/$Username" --public --source . --remote origin --description "GitHub profile" --push
            } else {
                git push -u origin main
            }
            Write-Host "[+] pushed. Open: https://github.com/$Username" -ForegroundColor Green
            exit 0
        }
    }
    Write-Host "[!] gh CLI not installed/authenticated. Push manually:" -ForegroundColor Yellow
    Write-Host "    git push -u origin main" -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Create a PUBLIC repo named '$Username' at https://github.com/new"
    Write-Host "  2. git push -u origin main"
    Write-Host "  3. Actions tab -> enable workflows (the snake job needs Actions enabled)"
    Write-Host "  Profile: https://github.com/$Username"
}
