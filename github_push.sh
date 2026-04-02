#!/usr/bin/env bash
# =============================================================================
# github_push.sh — Initialise repo and push to GitHub
# Usage:
#   chmod +x github_push.sh
#   ./github_push.sh <your-github-username> <repo-name>
# Example:
#   ./github_push.sh nitish AXI4_UVM_Verification
# =============================================================================
set -euo pipefail

GITHUB_USER="${1:-}"
REPO_NAME="${2:-AXI4_UVM_Verification}"

if [[ -z "$GITHUB_USER" ]]; then
    echo "Usage: $0 <github-username> [repo-name]"
    echo "Example: $0 nitish AXI4_UVM_Verification"
    exit 1
fi

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

echo "================================================"
echo " GitHub Push Script"
echo " User : $GITHUB_USER"
echo " Repo : $REPO_NAME"
echo " Dir  : $PROJECT_DIR"
echo "================================================"

# ---- Create .gitignore ---------------------------------------------------
cat > .gitignore << 'EOF'
# Simulation outputs
sim/out/
*.vcd
*.vvp
*.fst
*.log
*.ucdb

# EDA tool artefacts
work/
csrc/
simv
simv.daidir/
xcelium.d/
cov_work/
DVEfiles/
*.vpd
*.vdb
*.fsdb
*.diag
*.key
AN.DB
novas.*
transcript
vsim.wlf
urgReport/
EOF

echo "[OK] .gitignore created"

# ---- Initialise git if needed --------------------------------------------
if [[ ! -d ".git" ]]; then
    git init
    echo "[OK] git init done"
fi

# ---- Stage all files -----------------------------------------------------
git add .
git status --short

# ---- Commit --------------------------------------------------------------
git commit -m "Initial commit: AXI4-Lite UVM-style verification environment

- AXI4-Lite slave RAM DUT (256x32, synthesizable)
- UVM-style TB: driver, monitor, scoreboard, coverage
- 6 test cases: write, read, rw, stress, error, strobe
- iverilog + GTKWave compatible
- Makefile with all_tests, waves targets" \
  --allow-empty

echo "[OK] Commit done"

# ---- Set branch to main --------------------------------------------------
git branch -M main

# ---- Add remote (skip if already exists) ---------------------------------
if git remote get-url origin &>/dev/null; then
    echo "[INFO] Remote 'origin' already set: $(git remote get-url origin)"
else
    git remote add origin "https://github.com/${GITHUB_USER}/${REPO_NAME}.git"
    echo "[OK] Remote added: https://github.com/${GITHUB_USER}/${REPO_NAME}.git"
fi

# ---- Push ----------------------------------------------------------------
echo ""
echo "================================================"
echo " Pushing to GitHub..."
echo " Make sure you have created the repo first at:"
echo " https://github.com/new"
echo " Repo name: $REPO_NAME"
echo " Visibility: Public"
echo " Do NOT initialise with README (we have one)"
echo "================================================"
echo ""
read -p "Press ENTER when repo is created on GitHub..."

git push -u origin main

echo ""
echo "================================================"
echo " SUCCESS!"
echo " Repo URL: https://github.com/${GITHUB_USER}/${REPO_NAME}"
echo "================================================"
