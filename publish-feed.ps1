param(
  [string]$AirBindRoot,
  [string]$KeyPath = (Join-Path $HOME ".airbind\feed-private.pem")
)

$ErrorActionPreference = "Stop"
$firebaseRoot = $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($AirBindRoot)) {
  $candidate = Get-Item -LiteralPath $firebaseRoot
  while ($null -ne $candidate) {
    if ((Test-Path -LiteralPath (Join-Path $candidate.FullName "tools\publish_feed.py")) -and
        (Test-Path -LiteralPath (Join-Path $candidate.FullName "domains.txt"))) {
      $AirBindRoot = $candidate.FullName
      break
    }
    $candidate = $candidate.Parent
  }
}

if ([string]::IsNullOrWhiteSpace($AirBindRoot)) {
  throw "AirBind source not found. Pass -AirBindRoot with the path to the AirBind repository."
}

$AirBindRoot = (Resolve-Path -LiteralPath $AirBindRoot).Path
$publisher = Join-Path $AirBindRoot "tools\publish_feed.py"
$domains = Join-Path $AirBindRoot "domains.txt"
$protected = Join-Path $AirBindRoot "extension\protected-domains.json"
$configPath = Join-Path $AirBindRoot "extension\config.json"
$feedOutput = Join-Path $firebaseRoot "public\v1"
$firebaseConfig = Get-Content -LiteralPath (Join-Path $firebaseRoot ".firebaserc") -Raw | ConvertFrom-Json
$projectId = $firebaseConfig.projects.default
$feedUrl = "https://$projectId.web.app/v1/"
$extensionConfig = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json

if ($extensionConfig.feedUrl -ne $feedUrl) {
  throw "Extension feedUrl must be '$feedUrl'. Run tools\keygen.py with --feed-url '$feedUrl' first."
}
if ($null -eq $extensionConfig.publicKeys -or $extensionConfig.publicKeys.Count -eq 0) {
  throw "No feed verification key is configured. Run tools\keygen.py first, then rebuild the extension."
}
if (!(Test-Path -LiteralPath $KeyPath)) {
  throw "Signing key not found at '$KeyPath'. Pass its location with -KeyPath."
}

$python = Get-Command python -ErrorAction SilentlyContinue
$pythonArgs = @()
if ($null -eq $python) {
  $python = Get-Command py -ErrorAction SilentlyContinue
  $pythonArgs = @("-3")
}
if ($null -eq $python) {
  throw "Python was not found. Install Python 3 and ensure 'python' or 'py' is on PATH."
}

& $python.Source @pythonArgs $publisher --key $KeyPath --domains $domains --protected $protected --out $feedOutput
if ($LASTEXITCODE -ne 0) {
  throw "Feed signing failed with exit code $LASTEXITCODE."
}

Write-Host "Signed feed ready at $feedOutput"
Write-Host "Commit public/v1/feed.json and public/v1/feed.sig in the Firebase repository and push to main to trigger Hosting deployment."
