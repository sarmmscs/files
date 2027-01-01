Set-Location "G:\github-files"

$ErrorActionPreference = 'Stop'
$RepoDir  = "G:\github-files\papers"
$LocalDir = "G:\paper"

if (-not (Test-Path -LiteralPath $RepoDir -PathType Container)) {
    throw "Repository papers folder not found: $RepoDir"
}
if (-not (Test-Path -LiteralPath $LocalDir -PathType Container)) {
    throw "Local papers folder not found: $LocalDir"
}

$RepoFiles  = @(Get-ChildItem -LiteralPath $RepoDir  -Filter '*.pdf' -File)
$LocalFiles = @(Get-ChildItem -LiteralPath $LocalDir -Filter '*.pdf' -File)

$RepoByHash = @{}
foreach ($file in $RepoFiles) {
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    if (-not $RepoByHash.ContainsKey($hash)) { $RepoByHash[$hash] = @() }
    $RepoByHash[$hash] += $file
}

$LocalByHash = @{}
foreach ($file in $LocalFiles) {
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    if (-not $LocalByHash.ContainsKey($hash)) { $LocalByHash[$hash] = @() }
    $LocalByHash[$hash] += $file
}

$Renamed = 0
$Copied = 0
$AlreadyCorrect = 0
$Conflicts = [System.Collections.Generic.List[object]]::new()
$AmbiguousRepoHashes = [System.Collections.Generic.List[string]]::new()

foreach ($repoFile in $RepoFiles) {
    $hash = (Get-FileHash -LiteralPath $repoFile.FullName -Algorithm SHA256).Hash

    # Identical-content PDFs under multiple repository names require human review.
    if ($RepoByHash[$hash].Count -gt 1) {
        $AmbiguousRepoHashes.Add($repoFile.Name)
        continue
    }

    $targetPath = Join-Path $LocalDir $repoFile.Name

    if ($LocalByHash.ContainsKey($hash) -and $LocalByHash[$hash].Count -gt 0) {
        $matches = @($LocalByHash[$hash])
        $source = $matches | Where-Object { $_.Name -ceq $repoFile.Name } | Select-Object -First 1

        if ($null -ne $source) {
            $AlreadyCorrect++
            continue
        }

        if ($null -eq $source) { $source = $matches[0] }

        if (Test-Path -LiteralPath $targetPath) {
            $targetHash = (Get-FileHash -LiteralPath $targetPath -Algorithm SHA256).Hash
            if ($targetHash -eq $hash) {
                $AlreadyCorrect++
            } else {
                $Conflicts.Add([PSCustomObject]@{
                    RepositoryFile = $repoFile.Name
                    LocalFile = $source.Name
                    Problem = 'Target filename already exists with different content'
                })
            }
            continue
        }

        # Windows is case-insensitive; use a temporary name for case-only changes.
        if ($source.Name -ieq $repoFile.Name) {
            $tempName = '.rename-' + [guid]::NewGuid().ToString('N') + '.tmp'
            Rename-Item -LiteralPath $source.FullName -NewName $tempName
            Rename-Item -LiteralPath (Join-Path $LocalDir $tempName) -NewName $repoFile.Name
        } else {
            Rename-Item -LiteralPath $source.FullName -NewName $repoFile.Name
        }
        $Renamed++
    }
    else {
        if (Test-Path -LiteralPath $targetPath) {
            $targetHash = (Get-FileHash -LiteralPath $targetPath -Algorithm SHA256).Hash
            if ($targetHash -eq $hash) {
                $AlreadyCorrect++
            } else {
                $Conflicts.Add([PSCustomObject]@{
                    RepositoryFile = $repoFile.Name
                    LocalFile = $repoFile.Name
                    Problem = 'Target filename already exists with different content'
                })
            }
            continue
        }

        Copy-Item -LiteralPath $repoFile.FullName -Destination $targetPath
        $Copied++
    }
}

$FinalLocalFiles = @(Get-ChildItem -LiteralPath $LocalDir -Filter '*.pdf' -File)
$FinalLocalHashes = @{}
foreach ($file in $FinalLocalFiles) {
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    $FinalLocalHashes[$hash] = $true
}

$MissingFromLocal = @(
    foreach ($file in $RepoFiles) {
        $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        if (-not $FinalLocalHashes.ContainsKey($hash)) { $file.Name }
    }
)

$RepoHashes = @{}
foreach ($file in $RepoFiles) {
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    $RepoHashes[$hash] = $true
}
$LocalOnly = @(
    foreach ($file in $FinalLocalFiles) {
        $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        if (-not $RepoHashes.ContainsKey($hash)) { $file.Name }
    }
)

Write-Host "`n--- Local archive synchronization ---" -ForegroundColor Cyan
Write-Host "Repository PDFs:       $($RepoFiles.Count)"
Write-Host "Local PDFs after sync: $($FinalLocalFiles.Count)"
Write-Host "Renamed by SHA-256:    $Renamed"
Write-Host "Copied from repository: $Copied"
Write-Host "Already correct:       $AlreadyCorrect"
Write-Host "Still missing:         $($MissingFromLocal.Count)"
Write-Host "Local-only PDFs kept:  $($LocalOnly.Count)"
Write-Host "Filename conflicts:    $($Conflicts.Count)"
Write-Host "Ambiguous repo hashes: $($AmbiguousRepoHashes.Count)"

if ($MissingFromLocal.Count -gt 0) {
    Write-Host "`n--- PDFs still missing from G:\paper ---" -ForegroundColor Yellow
    $MissingFromLocal | ForEach-Object { Write-Host " - $_" }
}
if ($Conflicts.Count -gt 0) {
    Write-Host "`n--- Conflicts (not overwritten) ---" -ForegroundColor Yellow
    $Conflicts | Format-Table -AutoSize
}
if ($AmbiguousRepoHashes.Count -gt 0) {
    Write-Host "`n--- Repository files with identical SHA-256 (skipped) ---" -ForegroundColor Yellow
    $AmbiguousRepoHashes | ForEach-Object { Write-Host " - $_" }
}
if ($LocalOnly.Count -gt 0) {
    Write-Host "`n--- Local-only PDFs preserved (not uploaded or deleted) ---" -ForegroundColor DarkYellow
    $LocalOnly | ForEach-Object { Write-Host " - $_" }
}

if ($MissingFromLocal.Count -eq 0 -and $Conflicts.Count -eq 0 -and $AmbiguousRepoHashes.Count -eq 0) {
    Write-Host "`nSUCCESS: G:\paper now contains every repository PDF, with canonical filenames." -ForegroundColor Green
} else {
    Write-Host "`nREVIEW REQUIRED: the listed exceptions were left untouched." -ForegroundColor Yellow
}

Write-Host "`nNo Git commit or push was performed."
