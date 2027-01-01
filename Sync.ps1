
$ErrorActionPreference = "Stop"

# Always work from the repository root
Set-Location $PSScriptRoot

function Invoke-Git {
    param([string[]]$Arguments)

    & git @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Git command failed: git $($Arguments -join ' ')"
    }
}

# Ensure this is the main branch
$branch = git branch --show-current
if ($LASTEXITCODE -ne 0) { throw "Cannot read current branch." }
if ($branch -ne "main") {
    throw "Switch to main before syncing. Current branch: $branch"
}

# Stage all changes across the entire repository
Invoke-Git @("add", "-A")

# Commit only if there are staged changes
git diff --cached --quiet
$hasChanges = ($LASTEXITCODE -eq 1)
if ($LASTEXITCODE -gt 1) { throw "Could not inspect staged changes." }

if ($hasChanges) {
    $message = "Sync: $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
    Invoke-Git @("commit", "-m", $message)
}
else {
    Write-Host "No local changes to commit."
}

# Get remote changes, then upload local commits
Invoke-Git @("pull", "--rebase", "origin", "main")
Invoke-Git @("push", "origin", "main")

Write-Host "Synchronization completed successfully." -ForegroundColor Green
