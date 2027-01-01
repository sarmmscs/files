# Sync new research PDFs from G:\paper into the existing sarmmscs/files repository.
# Run this script from inside the local clone of sarmmscs/files (branch main).
# Existing PDFs are not overwritten. Same-name/different-content files are reported for manual review.

$ErrorActionPreference = 'Stop'
$SourceFolder = 'G:\paper'
$ExpectedRemotePattern = 'github\.com[:/]sarmmscs/files(\.git)?$'

function Invoke-Git {
    param([Parameter(Mandatory=$true)][string[]]$GitArgs)
    & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Git command failed: git $($GitArgs -join ' ')"
    }
}

# Resolve repository root from the current PowerShell location.
$repoRoot = (& git rev-parse --show-toplevel 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($repoRoot)) {
    throw 'PowerShell را از داخل پوشهٔ محلی مخزن files باز کن؛ این پوشه باید زیرپوشهٔ .git داشته باشد.'
}
$repoRoot = $repoRoot.Trim()
$repoPapers = Join-Path $repoRoot 'papers'

if (-not (Test-Path -LiteralPath $SourceFolder -PathType Container)) {
    throw "پوشهٔ منبع پیدا نشد: $SourceFolder"
}
if (-not (Test-Path -LiteralPath $repoPapers -PathType Container)) {
    throw "پوشهٔ papers در مخزن محلی پیدا نشد: $repoPapers"
}

$remote = (& git remote get-url origin).Trim()
if ($LASTEXITCODE -ne 0 -or $remote -notmatch $ExpectedRemotePattern) {
    throw "Remote مخزن با sarmmscs/files تطبیق ندارد. مقدار فعلی: $remote"
}

$branch = (& git branch --show-current).Trim()
if ($LASTEXITCODE -ne 0 -or $branch -ne 'main') {
    throw "شاخهٔ فعلی باید main باشد؛ شاخهٔ فعلی: $branch"
}

Write-Host 'Pulling the latest main branch...' -ForegroundColor Cyan
Invoke-Git -GitArgs @('pull', '--ff-only', 'origin', 'main')

# Rename only the files listed in the verified PDF audit report.
$renames = @(
    @('Beaudry et al. (2023).pdf', 'Beaudry, Hou, Portier (2024) - Dominant Role of Expectations [NBER w32322].pdf'),
    @('Cúrdia, Vasco, Woodford, Michael (2009).pdf', 'Curdia-Woodford (2009) - Conventional and Unconventional Monetary Policy [FRBNY SR404].pdf'),
    @('Druant, Martine et al. (2012).pdf', 'Gali (2015) - Monetary Policy Inflation Business Cycle 2ed - CH1 ONLY.pdf'),
    @('Fernández-Villaverde, Jesús, Rubio-Ramírez, Juan F. (2009).pdf', 'Fernandez-Villaverde (2009) - The Econometrics of DSGE Models [NBER w14677].pdf'),
    @('Galati, Gabriele, Melick, William (2009) Giacomo Carboni 2009.pdf', 'Carboni-Ellison (2009) - Inflation and Output Volatility under Asymmetric Incomplete Information [ECB 1092].pdf'),
    @('Gali_J_Monetary_Policy_Inflation_and_the_Business_.pdf', 'Merkl (2008) - BOOK REVIEW of Gali 1st ed [J Economics].pdf'),
    @('Guerrieri, Veronica, Lorenzoni, Guido, Werning, Iván (2025).pdf', 'Werning-Lorenzoni-Guerrieri (2025) - Tariffs as Cost-Push Shocks [NBER w33772].pdf'),
    @('dynarewp085.pdf', 'BT2025 - PERSIAN GOOGLE-TRANSLATE (do not cite).pdf'),
    @('wp_122.pdf', 'Leitemo-Soderstrom (2001) - Simple Monetary Policy Rules and Exchange Rate Uncertainty.pdf'),
    @('16060.pdf', 'Carlin-Soskice (2005) - The 3-Equation NK Model.pdf'),
    @('admin,+18-2055+ENG+++.pdf', 'Demir (2022) - A new measure of the output gap [bmij].pdf'),
    @('The_Effects_of_Monetary_Policy_on_Macroeconomic_Va.pdf', 'Peykani et al (2023) - Credit and Balance Sheet Channels [Sustainability].pdf'),
    @('Tan_udel_0060D_13009.pdf', 'Tan (2017) - PhD thesis, NK model with heterogeneous sectors.pdf'),
    @('J !on Steinsson 2003.pdf', 'Steinsson (2003) - Optimal MP with inflation persistence [JME].pdf'),
    @('Boris Hofmann2024.pdf', 'Hofmann-Manea-Mojon (2024) - Targeted Taylor rules [BIS QR].pdf'),
    @('gali 2007.pdf', 'Gali-Gertler (2007) - Macroeconomic Modeling for MP Evaluation [w13542].pdf'),
    @('levin 2005.pdf', 'Levin-Onatski-Williams-Williams (2005) - MP Under Uncertainty [w11523].pdf'),
    @('Hossien Tavakolian 2023.pdf', 'Tavakolian et al (2023) - Credibility of MP in Iran [JOER].pdf'),
    @('Hassan Tavakolian 2024.pdf', 'Tavakolian et al (2023) - Healthcare Sector Shocks [JME-iran].pdf'),
    @('Camilo E. Tovar 2009.pdf', 'Tovar (2008) - DSGE models and central banks [DP 2008-30].pdf'),
    @('Cosmin Ilut Martin Schneider 2012.pdf', 'Ilut-Schneider (2012) - Ambiguous Business Cycles [ERID WP123].pdf'),
    @('Robustness.pdf', 'Hansen-Sargent (2005) - Robustness MANUSCRIPT (not 2008 book).pdf'),
    @('ecta200578-sup-0001-onlineappendix.pdf', 'Rubbo (2023) - Networks Phillips Curves ONLINE APPENDIX ONLY.pdf'),
    @('Smets, Frank, Wouters, Rafael (2007).pdf', 'Smets-Wouters (2007) - ECB WP722 version.pdf')
)

$renamed = 0
foreach ($pair in $renames) {
    $oldPath = Join-Path $SourceFolder $pair[0]
    $newPath = Join-Path $SourceFolder $pair[1]
    if (Test-Path -LiteralPath $oldPath -PathType Leaf) {
        if (Test-Path -LiteralPath $newPath -PathType Leaf) {
            $oldHash = (Get-FileHash -LiteralPath $oldPath -Algorithm SHA256).Hash
            $newHash = (Get-FileHash -LiteralPath $newPath -Algorithm SHA256).Hash
            if ($oldHash -eq $newHash) {
                Remove-Item -LiteralPath $oldPath -Force
                Write-Host "Removed same-content duplicate after rename collision: $($pair[0])"
                continue
            }
            throw "Rename collision: both '$($pair[0])' and '$($pair[1])' exist with different contents."
        }
        Rename-Item -LiteralPath $oldPath -NewName $pair[1]
        $renamed++
    }
}

# Remove the nine byte-identical duplicate files, but re-check each one against
# its retained counterpart in the now-updated repository before deleting locally.
$duplicateKeepers = @{
    'Angeloni, Ignazio, Kashyap, Anil K., Mojon, Benoît (2003).pdf' = 'Eugenio Gaiotti 2004.pdf'
    'Ball, Laurence M., Mazumder, Sandeep (2011).pdf' = 'Troy Davig 2015.pdf'
    'Beaudry et al. (2024).pdf' = 'Beaudry, Hou, Portier (2024) - Dominant Role of Expectations [NBER w32322].pdf'
    'Calvo, Guillermo A. (1983) - duplicate.pdf' = 'Calvo, Guillermo A. (1983).pdf'
    'Guillermo A. CALVO.pdf' = 'Calvo, Guillermo A. (1983).pdf'
    'Galati, Gabriele, Melick, William (2009).pdf' = 'Carboni-Ellison (2009) - Inflation and Output Volatility under Asymmetric Incomplete Information [ECB 1092].pdf'
    'Sargent2008.pdf' = 'Timothy Cogleya, Thomas J. Sargent 2008.pdf'
    'Thomas A. Lubik 2020.pdf' = 'Thomas A. Lubik Christian Matthes elmar mertens 2020.pdf'
    'nelson 2002.pdf' = 'nelson 2000.pdf'
}
$deleted = 0
$unsafeDuplicates = @()
foreach ($name in $duplicateKeepers.Keys) {
    $path = Join-Path $SourceFolder $name
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        $keeperPath = Join-Path $repoPapers $duplicateKeepers[$name]
        if (-not (Test-Path -LiteralPath $keeperPath -PathType Leaf)) {
            $unsafeDuplicates += $name
            continue
        }
        $duplicateHash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        $keeperHash = (Get-FileHash -LiteralPath $keeperPath -Algorithm SHA256).Hash
        if ($duplicateHash -eq $keeperHash) {
            Remove-Item -LiteralPath $path -Force
            $deleted++
        } else {
            $unsafeDuplicates += $name
        }
    }
}

# Copy only genuinely new PDFs. Never overwrite an existing repository file.
$newFiles = 0
$conflicts = @()
$sourcePdfs = Get-ChildItem -LiteralPath $SourceFolder -File -Filter '*.pdf' -Recurse
foreach ($file in $sourcePdfs) {
    if ($duplicateKeepers.ContainsKey($file.Name)) {
        $conflicts += "Duplicate-name source file not copied because it did not pass the content check: $($file.Name)"
        continue
    }
    # The archive in this project is intentionally flat under papers/.
    if ($file.DirectoryName -ne (Get-Item -LiteralPath $SourceFolder).FullName) {
        $conflicts += "Nested PDF not copied automatically: $($file.FullName)"
        continue
    }

    $destination = Join-Path $repoPapers $file.Name
    if (Test-Path -LiteralPath $destination -PathType Leaf) {
        $sourceHash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        $destHash = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
        if ($sourceHash -ne $destHash) {
            $conflicts += "Same filename but different content (left unchanged): $($file.Name)"
        }
        continue
    }
    Copy-Item -LiteralPath $file.FullName -Destination $destination
    $newFiles++
}

# Rebuild the index from the actual repository contents, including new PDFs.
$repoPdfs = Get-ChildItem -LiteralPath $repoPapers -File -Filter '*.pdf' | Sort-Object Name
$baseUrl = 'https://raw.githubusercontent.com/sarmmscs/files/main/papers'
$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('# Research Papers Archive')
$lines.Add('')
$lines.Add("Total PDF files: $($repoPdfs.Count)")
$lines.Add('')
$lines.Add('## PDF files')
$lines.Add('')
foreach ($pdf in $repoPdfs) {
    $encodedName = [uri]::EscapeDataString($pdf.Name)
    $displayName = [regex]::Replace($pdf.Name, '([\[\]])', '\\$1')
    $lines.Add("- [$displayName]($baseUrl/$encodedName)")
}
$indexPath = Join-Path $repoPapers 'INDEX.md'
[System.IO.File]::WriteAllText($indexPath, ($lines -join "`n") + "`n", [System.Text.UTF8Encoding]::new($false))

Write-Host ''
Write-Host "Renamed in source folder: $renamed" -ForegroundColor Green
Write-Host "Deleted verified duplicates from source folder: $deleted" -ForegroundColor Green
Write-Host "New PDFs copied to repository: $newFiles" -ForegroundColor Green
Write-Host "Total PDFs now in repository folder: $($repoPdfs.Count)" -ForegroundColor Green

if ($conflicts.Count -gt 0) {
    Write-Host ''
    Write-Host 'Items needing attention (not overwritten or flattened):' -ForegroundColor Yellow
    $conflicts | ForEach-Object { Write-Host " - $_" -ForegroundColor Yellow }
    if ($unsafeDuplicates.Count -gt 0) { Write-Host 'Duplicate files left in the source folder because SHA256 did not match the retained repository copy:' -ForegroundColor Yellow; $unsafeDuplicates | ForEach-Object { Write-Host " - $_" -ForegroundColor Yellow } }
}

Write-Host ''
Write-Host 'Staging papers folder and creating commit...' -ForegroundColor Cyan
Invoke-Git -GitArgs @('add', '--all', '--', 'papers')
& git diff --cached --quiet
$hasStagedChanges = ($LASTEXITCODE -ne 0)
if ($hasStagedChanges) {
    Invoke-Git -GitArgs @('commit', '-m', 'Add new research papers and refresh paper index')
    Invoke-Git -GitArgs @('push', 'origin', 'main')
    Write-Host 'Upload completed successfully.' -ForegroundColor Green
} else {
    Write-Host 'No repository changes to commit; all source PDFs already exist in the repository.' -ForegroundColor Yellow
}

Write-Host 'Done. Check: https://github.com/sarmmscs/files/tree/main/papers' -ForegroundColor Cyan
