# Finalize the local paper folder and add the newly identified Sims (2002) paper.
# This script assumes:
#   Local PDF archive: G:\paper
#   Git repository:    G:\github-files
#   Remote main branch already contains the 27 verified filename corrections.

Set-Location "G:\github-files"

$ErrorActionPreference = "Stop"
$RepoRoot = "G:\github-files"
$RepoPapers = Join-Path $RepoRoot "papers"
$LocalPapers = "G:\paper"

if (!(Test-Path -LiteralPath $RepoPapers -PathType Container)) {
    throw "Repository papers folder not found: $RepoPapers"
}
if (!(Test-Path -LiteralPath $LocalPapers -PathType Container)) {
    throw "Local paper folder not found: $LocalPapers"
}

function Invoke-GitSafe {
    param([Parameter(Mandatory=$true)][string[]]$GitArgs)

    $oldPreference = $ErrorActionPreference
    try {
        # Git may write ordinary progress messages to stderr; exit code is authoritative.
        $ErrorActionPreference = "Continue"
        & git @GitArgs
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $oldPreference
    }

    if ($exitCode -ne 0) {
        throw "Git command failed (exit $exitCode): git $($GitArgs -join ' ')"
    }
}

function Get-Sha256 {
    param([Parameter(Mandatory=$true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

# Do not pull over tracked local modifications. Untracked helper scripts are harmless.
$trackedStatus = @(& git status --porcelain --untracked-files=no)
if ($LASTEXITCODE -ne 0) { throw "Could not read Git status." }
if ($trackedStatus.Count -gt 0) {
    $trackedStatus | ForEach-Object { Write-Host $_ -ForegroundColor Yellow }
    throw "Tracked local changes exist. Commit or stash them before running this script."
}

Write-Host "[1/6] Pulling the verified filename corrections from GitHub..." -ForegroundColor Cyan
Invoke-GitSafe -GitArgs @("pull", "--ff-only", "origin", "main")

# Only rename files whose source and destination have been checked against the PDFs.
$RenameMap = @(
    @{ Old = "10846 Bhattarai.pdf"; New = "Bhattarai (2014) - Money and Economic Growth [Journal of Economic Asymmetries 11(C)].pdf" },
    @{ Old = "Bandera, Nicolò, Barnes, Lauren, Chavaz, Matthieu, Tenreyro, Silvana, von dem Berge, Lukas.pdf"; New = "Bandera et al. (2023) - Monetary Policy in the Face of Supply Shocks The Role of Inflation Expectations [ECB Forum 2023].pdf" },
    @{ Old = "Benchimol, Jonathan (2011).pdf"; New = "Benchimol (2011) - Money in the Production Function A New Keynesian DSGE Perspective [2011 Manuscript Version].pdf" },
    @{ Old = "Benchimol, Jonathan, Fourçans, André (2012).pdf"; New = "Benchimol-Fourcans (2012) - Money and Risk in a DSGE Framework A Bayesian Application to the Eurozone [Journal of Macroeconomics 34(1)].pdf" },
    @{ Old = "Christopher Erceg, Jesper Lindé, and Mathias Trabandt 2024.pdf"; New = "Erceg-Linde-Trabandt (2024) - Monetary Policy and Inflation Scares [IMF WP 24-260].pdf" },
    @{ Old = "Clarida, Galí & Gertler (1999).pdf"; New = "Clarida-Gali-Gertler (1999) - The Science of Monetary Policy A New Keynesian Perspective [JEL 37(4)].pdf" },
    @{ Old = "Davide Debortoli, Jinill Kim, Jesper Lindé and Ricardo Nunes 2018.pdf"; New = "Debortoli-Kim-Linde-Nunes (2018) - Designing a Simple Loss Function for Central Banks Does a Dual Mandate Make Sense [Accepted Manuscript].pdf" },
    @{ Old = "De Grauwe, Paul (2008).pdf"; New = "De Grauwe (2008) - DSGE-Modelling When Agents Are Imperfectly Informed [ECB WP 897].pdf" },
    @{ Old = "en_tema_802.pdf"; New = "Neri-Ropele (2011) - Imperfect Information Real-Time Data and Monetary Policy in the Euro Area [Bank of Italy WP 802].pdf" },
    @{ Old = "Eugenio Gaiotti 2004.pdf"; New = "Gaiotti (2004) - Pitfalls of Monetary Policy Under Incomplete Information Imprecise Indicators and Real Indeterminacy [Bank of Italy WP 488].pdf" },
    @{ Old = "JESÚS FERNÁNDEZ-VILLAVERDE 2007.pdf"; New = "Fernandez-Villaverde-Rubio-Ramirez (2007) - Estimating Macroeconomic Models A Likelihood Approach [REStud 74(4)].pdf" },
    @{ Old = "Juillard, Michel (2018).pdf"; New = "Juillard (2018) - Dynamic Stochastic General Equilibrium Models A Computational Perspective [Oxford Handbook of Computational Economics and Finance].pdf" },
    @{ Old = "Kydland 1982.pdf"; New = "Kydland-Prescott (1982) - Time to Build and Aggregate Fluctuations [Econometrica 50(6)].pdf" },
    @{ Old = "Lucas, Robert E. (1976).pdf"; New = "Lucas (1976) - Econometric Policy Evaluation A Critique [Carnegie-Rochester Conference Series 1].pdf" },
    @{ Old = "Orphanides, Athanasios, Williams, John C. (2008).pdf"; New = "Orphanides-Williams (2008) - Learning Expectations Formation and the Pitfalls of Optimal Control Monetary Policy [JME 55 Supplement].pdf" },
    @{ Old = "Phelps 1978.pdf"; New = "Phelps (1978) - Commodity-Supply Shock and Full-Employment Monetary Policy [JMCB 10(2)].pdf" },
    @{ Old = "Chortareas, Georgios (2007) - Book Review.pdf"; New = "Chortareas (2008) - Book Review [Eastern Economic Journal 34].pdf" },
    @{ Old = "Taylor, John B. (1993).pdf"; New = "Taylor (1993) - Discretion versus Policy Rules in Practice [Carnegie-Rochester 39].pdf" },
    @{ Old = "Thomas A. Lubik Christian Matthes elmar mertens 2020.pdf"; New = "Lubik-Matthes-Mertens (2020) - Indeterminacy and Imperfect Information [Bundesbank Discussion Paper 01-2020].pdf" },
    @{ Old = "Tobias Adrian, Christopher Erceg, Marcin Kolasa, Jesper Lindé, Roger McLeod, Romain Veyrune, and Pawel Zabczyk 2024.pdf"; New = "Adrian et al. (2024) - New Perspectives on Quantitative Easing and Central Bank Capital Policies [IMF WP 24-103].pdf" },
    @{ Old = "Troy Davig 2015.pdf"; New = "Davig (2007; revised 2015) - Phillips Curve Instability and Optimal Monetary Policy [FRB Kansas City RWP 07-04].pdf" },
    @{ Old = "Woodford, Michael (2005).pdf"; New = "Woodford (2005) - Central Bank Communication and Policy Effectiveness [NBER WP 11898].pdf" },
    @{ Old = "gordon 1975.pdf"; New = "Gordon (1975) - Alternative Responses of Policy to External Supply Shocks [BPEA 6(1)].pdf" },
    @{ Old = "ireland2004.pdf"; New = "Ireland (2004) - Money's Role in the Monetary Business Cycle [JMCB 36(6)].pdf" },
    @{ Old = "lubik2007.pdf"; New = "Lubik-Marzo (2007) - An Inventory of Simple Monetary Policy Rules in a New Keynesian Macroeconomic Model [International Review of Economics and Finance 16(1)].pdf" },
    @{ Old = "traficante2013.pdf"; New = "Traficante (2013) - Monetary Policy Parameter Uncertainty and Welfare [Journal of Macroeconomics 35(C)].pdf" },
    @{ Old = "woodford 2007.pdf"; New = "Woodford (2007) - How Important Is Money in the Conduct of Monetary Policy [NBER WP 13325].pdf" }
)

Write-Host "[2/6] Preflighting local filename changes..." -ForegroundColor Cyan
$Planned = @()
foreach ($item in $RenameMap) {
    $oldPath = Join-Path $LocalPapers $item.Old
    $newPath = Join-Path $LocalPapers $item.New

    if (Test-Path -LiteralPath $oldPath -PathType Leaf) {
        if (Test-Path -LiteralPath $newPath -PathType Leaf) {
            $oldHash = Get-Sha256 -Path $oldPath
            $newHash = Get-Sha256 -Path $newPath
            if ($oldHash -eq $newHash) {
                throw "Both names exist with identical content; resolve this duplicate manually: $($item.Old)"
            }
            throw "Both old and new names exist with different content: $($item.Old)"
        }
        $Planned += $item
    }
}

foreach ($item in $Planned) {
    Rename-Item -LiteralPath (Join-Path $LocalPapers $item.Old) -NewName $item.New
}
Write-Host ("Renamed locally: {0} of {1} verified files found in G:\paper" -f $Planned.Count, $RenameMap.Count) -ForegroundColor Green

Write-Host "[3/6] Identifying the new Sims paper..." -ForegroundColor Cyan
$SimsOld = Join-Path $LocalPapers "sims2002 (1).pdf"
$SimsNewName = "Sims (2002) - Solving Linear Rational Expectations Models [Computational Economics 20(1-2)].pdf"
$SimsNew = Join-Path $LocalPapers $SimsNewName

if ((Test-Path -LiteralPath $SimsOld -PathType Leaf) -and (Test-Path -LiteralPath $SimsNew -PathType Leaf)) {
    throw "Both old and final Sims filenames exist in G:\paper. Resolve manually before continuing."
}
if (Test-Path -LiteralPath $SimsOld -PathType Leaf) {
    Rename-Item -LiteralPath $SimsOld -NewName $SimsNewName
}
if (!(Test-Path -LiteralPath $SimsNew -PathType Leaf)) {
    throw "Could not find the new 146 KB Sims PDF under either expected name in G:\paper."
}

# The new file must differ from the already archived BPEA article.
$SimsBpea = Join-Path $RepoPapers "Sims (2002) - The Role of Models and Probabilities in the Monetary Policy Process [BPEA 2002(2)].pdf"
if (Test-Path -LiteralPath $SimsBpea -PathType Leaf) {
    if ((Get-Sha256 -Path $SimsNew) -eq (Get-Sha256 -Path $SimsBpea)) {
        throw "The new Sims PDF unexpectedly matches the BPEA PDF; refusing to add a duplicate."
    }
}

Write-Host "[4/6] Adding the distinct Sims paper to the repository..." -ForegroundColor Cyan
$RepoSims = Join-Path $RepoPapers $SimsNewName
if (Test-Path -LiteralPath $RepoSims -PathType Leaf) {
    if ((Get-Sha256 -Path $RepoSims) -ne (Get-Sha256 -Path $SimsNew)) {
        throw "A different file already occupies the final Sims filename in the repository."
    }
} else {
    Copy-Item -LiteralPath $SimsNew -Destination $RepoSims
}

Write-Host "[5/6] Rebuilding INDEX.md..." -ForegroundColor Cyan
$PdfFiles = @(Get-ChildItem -LiteralPath $RepoPapers -Filter "*.pdf" -File | Sort-Object Name)
$IndexLines = @(
    "# Research Papers Archive",
    "",
    "Total PDF files: $($PdfFiles.Count)",
    "",
    'Direct PDF links for the current archive on the `main` branch.',
    "",
    "## PDF files",
    ""
)
foreach ($pdf in $PdfFiles) {
    $safeName = $pdf.Name.Replace("\", "\\").Replace("[", "\[").Replace("]", "\]")
    $encodedName = [uri]::EscapeDataString($pdf.Name)
    $IndexLines += ('- [' + '`' + $safeName + '`' + '](https://raw.githubusercontent.com/sarmmscs/files/main/papers/' + $encodedName + ')')
}
$IndexLines += ""
Set-Content -LiteralPath (Join-Path $RepoPapers "INDEX.md") -Value ($IndexLines -join "`n") -Encoding UTF8

if (!(Test-Path -LiteralPath $RepoSims -PathType Leaf)) { throw "Sims file was not copied into the repository." }
if ($PdfFiles.Count -lt 1) { throw "Unexpected empty PDF archive." }

Write-Host "[6/6] Committing and pushing only the papers folder..." -ForegroundColor Cyan
Invoke-GitSafe -GitArgs @("add", "--all", "--", "papers")
$staged = @(& git diff --cached --name-only)
if ($LASTEXITCODE -ne 0) { throw "Could not inspect staged changes." }
if ($staged.Count -gt 0) {
    Invoke-GitSafe -GitArgs @("commit", "-m", "Add Sims 2002 rational expectations paper and refresh index")
    Invoke-GitSafe -GitArgs @("push", "origin", "main")
} else {
    Write-Host "No tracked changes needed; repository already matches the local archive." -ForegroundColor Yellow
}

Write-Host "`n--- Final archive count ---" -ForegroundColor Green
Write-Host "PDF files: $($PdfFiles.Count)"
Write-Host "New Sims file: $SimsNewName"
Write-Host "`n--- Latest commit ---" -ForegroundColor Cyan
Invoke-GitSafe -GitArgs @("log", "-1", "--oneline")
Write-Host "`n--- Git status ---" -ForegroundColor Cyan
Invoke-GitSafe -GitArgs @("status", "--short")
