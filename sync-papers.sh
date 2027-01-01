#!/usr/bin/env bash
set -Eeuo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="/g/paper"
PAPERS_DIR="$REPO_DIR/papers"

echo "========================================"
echo "  RESEARCH PAPERS - TWO WAY SYNC"
echo "========================================"

# 1. Check paths
if [[ ! -d "$REPO_DIR/.git" ]]; then
    echo "ERROR: Git repository not found."
    exit 1
fi

if [[ ! -d "$SOURCE_DIR" ]]; then
    echo "ERROR: Source folder not found: $SOURCE_DIR"
    exit 1
fi

# 2. Protect repository changes, allowing our two local helper scripts
STATUS="$(git -C "$REPO_DIR" status --porcelain)"

UNEXPECTED="$(printf '%s\n' "$STATUS" | grep -Ev '^\?\? (Sync-New-Papers\.ps1|sync-papers\.sh)$' || true)"

if [[ -n "$UNEXPECTED" ]]; then
    echo "ERROR: Unexpected repository changes detected."
    echo "Nothing was uploaded."
    printf '%s\n' "$UNEXPECTED"
    exit 1
fi

# 3. Pull latest GitHub version
echo ""
echo "[1/5] Updating local repository from GitHub..."
git -C "$REPO_DIR" pull --ff-only origin main

# 4. Explicitly identify the six genuinely new PDFs

echo ""
echo "[2/5] Checking the six new PDFs..."

NEW_NAMES=(
"2a102d77-41eb-4c25-9680-2eb8a4a9bde6.pdf"
"341c0dfa-61f2-41f3-9efd-60c64835920a.pdf"
"631d0af0-ea92-4038-b191-47a2201e2daa.pdf"
"898f98a9-8ba3-45f3-a0d8-6035f8a12f8e.pdf"
"cdfa1db4-7d81-442a-9b61-01068823dee5.pdf"
"d901874b-7845-47bd-90e6-6f22becb1748.pdf"
)

NEW_LOCAL=()

for name in "${NEW_NAMES[@]}"; do
    if [[ ! -f "$SOURCE_DIR/$name" ]]; then
        echo "ERROR: Expected new PDF not found:"
        echo "$SOURCE_DIR/$name"
        exit 1
    fi

    if [[ -e "$PAPERS_DIR/$name" ]]; then
        echo "ERROR: This filename already exists in the repository:"
        echo "$name"
        exit 1
    fi

    NEW_LOCAL+=("$SOURCE_DIR/$name")
    echo "  VERIFIED: $name"
done

echo ""
echo "Exactly six new PDFs verified."

# 5. Copy and stage the six new PDFs
echo ""
echo "[3/5] Copying six PDFs into the repository..."

for file in "${NEW_LOCAL[@]}"; do
    name="${file##*/}"
    cp -- "$file" "$PAPERS_DIR/$name"
    git -C "$REPO_DIR" add -- "papers/$name"
done

# Commit and push only these six files
git -C "$REPO_DIR" commit -m "Add six newly received research papers"
echo ""
echo "Uploading six PDFs to GitHub..."
git -C "$REPO_DIR" push origin main

# 6. The 18 correctly identified papers uploaded this morning
MORNING_18=(
"Fernandez-Villaverde (2010) - The Econometrics of DSGE Models [SERIEs 1(1-2)].pdf"
"Gali-Gertler (1999) - Inflation Dynamics A Structural Econometric Analysis [JME 44(2)].pdf"
"Curdia-Woodford (2010) - Credit Spreads and Monetary Policy [JMCB 42(S1)].pdf"
"Vehtari et al (2021) - Rank-Normalization Folding and Localization An Improved R-hat for Assessing Convergence of MCMC [Bayesian Analysis 16(2)].pdf"
"Coibion-Gorodnichenko (2015) - Information Rigidity and the Expectations Formation Process [AER 105(8)].pdf"
"Druant et al (2012) - Firms Price and Wage Adjustment in Europe Survey Evidence on Nominal Stickiness [Labour Economics 19(5)].pdf"
"Erceg-Levin (2003) - Imperfect Credibility and Inflation Persistence [JME 50(4)].pdf"
"Fuhrer (2000) - Habit Formation in Consumption and Its Implications for Monetary Policy Models [AER 90(3)].pdf"
"Harvey-Leybourne-Newbold (1997) - Testing the Equality of Prediction Mean Squared Errors [International Journal of Forecasting 13(2)].pdf"
"Kass-Raftery (1995) - Bayes Factors [JASA 90(430)].pdf"
"McCallum (1988) - Robustness Properties of a Rule for Monetary Policy [Carnegie-Rochester 29].pdf"
"Nakamura-Steinsson (2008) - Five Facts About Prices A Reevaluation of Menu Cost Models [QJE 123(4)].pdf"
"Newey-West (2014) - A Simple Positive Semi-Definite Heteroskedasticity and Autocorrelation Consistent Covariance Matrix [Applied Econometrics 33(1)].pdf"
"Roberts (1995) - New Keynesian Economics and the Phillips Curve [JMCB 27(4)].pdf"
"Sims (2002) - Solving Linear Rational Expectations Models [Computational Economics 20(1-2)].pdf"
"Geweke (1991) - Evaluating the Accuracy of Sampling-Based Approaches to the Calculation of Posterior Moments [Minneapolis Fed Staff Report 148].pdf"
"Geweke (1998) - Using Simulation Methods for Bayesian Econometric Models [Minneapolis Fed Staff Report 249].pdf"
"Iskrev (2009) - Local Identification in DSGE Models [Banco de Portugal WP 2009-07].pdf"
)

# 7. Copy the 18 papers into G:\paper without overwriting local files
echo ""
echo "[4/5] Bringing the 18 morning papers into G:\\paper..."

for name in "${MORNING_18[@]}"; do
    if [[ ! -f "$PAPERS_DIR/$name" ]]; then
        echo "ERROR: Expected repository file missing:"
        echo "$name"
        exit 1
    fi

    cp -n -- "$PAPERS_DIR/$name" "$SOURCE_DIR/$name"
done

# Update the local index copy
if [[ -f "$PAPERS_DIR/INDEX.md" ]]; then
    cp -f -- "$PAPERS_DIR/INDEX.md" "$SOURCE_DIR/INDEX.md"
fi

# 8. Final verification
echo ""
echo "[5/5] Verification..."

PRESENT=0

for name in "${MORNING_18[@]}"; do
    if [[ -f "$SOURCE_DIR/$name" ]]; then
        PRESENT=$((PRESENT + 1))
    fi
done

REPO_COUNT="$(find "$PAPERS_DIR" -maxdepth 1 -type f -iname '*.pdf' | wc -l | tr -d ' ')"
LOCAL_COUNT="$(find "$SOURCE_DIR" -maxdepth 1 -type f -iname '*.pdf' | wc -l | tr -d ' ')"

echo ""
echo "========================================"
echo "             SYNC REPORT"
echo "========================================"
echo "New PDFs uploaded:       6"
echo "Morning PDFs present:    $PRESENT / 18"
echo "Repository PDF count:    $REPO_COUNT"
echo "Local G:\\paper count:    $LOCAL_COUNT"
echo ""
echo "The six new PDFs are still using their original names."
echo "INDEX.md will be updated after their identification"
echo "and final renaming."
echo "========================================"
