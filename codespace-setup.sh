#!/usr/bin/env bash
# codespace-setup.sh  |  IIS 2026/27  |  Session 5
#
# Prepares a GitHub codespace for the agent task: R, the R packages of the
# project, Quarto and OpenCode 2. Then it runs the cleaning script and renders
# the report one time, to show that everything works.
#
# Run it in the Terminal of the codespace, in the folder of the repository:
#
#     bash codespace-setup.sh
#
# The first run takes about 5 to 8 minutes. You can run it again: it skips
# what is already installed. It asks for no password and no key.

set -euo pipefail

QUARTO_VERSION="1.10.19"
R_PACKAGES="tidyverse here janitor gtsummary rmarkdown knitr"

step() { printf '\n== %s\n' "$1"; }
ok()   { printf '   OK: %s\n' "$1"; }
fail() { printf '\n   STOP: %s\n' "$1" >&2; exit 1; }

cd "$(git rev-parse --show-toplevel 2>/dev/null)" || fail "Run this script in the folder of the repository."

# shellcheck disable=SC1091
. /etc/os-release
CODENAME="${VERSION_CODENAME:-}"
[ -n "$CODENAME" ] || fail "Unknown Ubuntu version. This script is for a GitHub codespace."

# 1. System libraries and R ----------------------------------------------------
step "1. R (Ubuntu $CODENAME)"
if command -v Rscript >/dev/null 2>&1; then
  ok "R is installed: $(Rscript --version 2>&1 | head -1)"
else
  sudo apt-get update -qq
  sudo apt-get install -y -qq --no-install-recommends \
    ca-certificates gnupg wget dirmngr software-properties-common
  # The CRAN repository for Ubuntu gives the current version of R.
  wget -qO- https://cloud.r-project.org/bin/linux/ubuntu/marutter_pubkey.asc \
    | sudo tee /etc/apt/trusted.gpg.d/cran_ubuntu_key.asc >/dev/null
  echo "deb https://cloud.r-project.org/bin/linux/ubuntu ${CODENAME}-cran40/" \
    | sudo tee /etc/apt/sources.list.d/cran-r.list >/dev/null
  sudo apt-get update -qq
  sudo apt-get install -y -qq --no-install-recommends r-base r-base-dev
  ok "R installed: $(Rscript --version 2>&1 | head -1)"
fi

# Libraries that the binary R packages need (text, fonts, images, web).
sudo apt-get install -y -qq --no-install-recommends \
  libcurl4-openssl-dev libssl-dev libxml2-dev libfontconfig1-dev \
  libharfbuzz-dev libfribidi-dev libfreetype6-dev libpng-dev libtiff-dev \
  libjpeg-dev libwebp-dev >/dev/null

# 2. R packages, as binaries from Posit Package Manager -------------------------
step "2. R packages: $R_PACKAGES"
sudo Rscript --vanilla -e "
  pkgs <- strsplit('$R_PACKAGES', ' ')[[1]]
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing) == 0) { cat('   OK: all packages are installed\n'); quit(save = 'no') }
  options(
    repos = c(CRAN = 'https://packagemanager.posit.co/cran/__linux__/$CODENAME/latest'),
    HTTPUserAgent = sprintf('R/%s R (%s)', getRversion(),
      paste(getRversion(), R.version['platform'], R.version['arch'], R.version['os'])),
    Ncpus = parallel::detectCores()
  )
  install.packages(missing, lib = .Library.site[1], quiet = TRUE)
  still <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(still) > 0) stop('Not installed: ', paste(still, collapse = ', '))
  cat('   OK: packages installed\n')
"

# 3. Quarto ---------------------------------------------------------------------
step "3. Quarto"
if command -v quarto >/dev/null 2>&1; then
  ok "Quarto is installed: $(quarto --version)"
else
  deb="/tmp/quarto-${QUARTO_VERSION}.deb"
  wget -q -O "$deb" \
    "https://github.com/quarto-dev/quarto-cli/releases/download/v${QUARTO_VERSION}/quarto-${QUARTO_VERSION}-linux-amd64.deb"
  sudo apt-get install -y -qq "$deb" >/dev/null
  rm -f "$deb"
  ok "Quarto installed: $(quarto --version)"
fi

# 4. OpenCode 2 -----------------------------------------------------------------
step "4. OpenCode"
export PATH="$HOME/.opencode/bin:$PATH"
if command -v opencode >/dev/null 2>&1; then
  ok "OpenCode is installed: $(opencode --version)"
else
  # The official install script of OpenCode 2. It puts the program in
  # ~/.opencode/bin and adds this folder to the PATH in ~/.bashrc and ~/.zshrc.
  curl -fsSL https://opencode.ai/v2/install | bash
  ok "OpenCode installed: $(opencode --version)"
fi

# 5. The rules for the agent ----------------------------------------------------
step "5. AGENTS.md and opencode.json"
[ -f AGENTS.md ] || fail "AGENTS.md is missing. Use a repository made from the project template."
[ -f opencode.json ] || fail "opencode.json is missing. Add it before you start the agent (worksheet, Part A, step 2)."
grep -q '"effect": "ask"' opencode.json || fail "opencode.json has no 'ask' rule. Copy the file of the worksheet again."
ok "AGENTS.md and opencode.json are in the repository"

# 6. Clean data and a first render ----------------------------------------------
step "6. Run the cleaning script and render the report"
if [ -f scripts/01-import-clean.R ]; then
  Rscript scripts/01-import-clean.R >/tmp/01-import-clean.log 2>&1 \
    || { tail -20 /tmp/01-import-clean.log; fail "scripts/01-import-clean.R stopped with an error."; }
  ls data/processed/*.csv >/dev/null 2>&1 || fail "data/processed/ is empty after the script."
  ok "data/processed/ has: $(cd data/processed && ls -- *.csv | tr '\n' ' ')"
else
  echo "   No scripts/01-import-clean.R: skipped."
fi
if [ -f report.qmd ] && grep -q '```{r' report.qmd; then
  quarto render report.qmd --to html --quiet >/tmp/render.log 2>&1 \
    || { tail -20 /tmp/render.log; fail "report.qmd does not render."; }
  ok "report.qmd renders to report.html"
fi

# 7. Free models ----------------------------------------------------------------
step "7. Free models of OpenCode (no key, no account)"
free_models=$(opencode models 2>/dev/null | grep -- '-free' || true)
if [ -n "$free_models" ]; then
  printf '%s\n' "$free_models" | head -8 | sed 's/^/   /'
else
  echo "   No free model in the list now. In OpenCode, type /connect."
fi

cat <<'EOF'

== Ready.

Next steps:
  1. Open a new Terminal (or type: source ~/.bashrc), so that it finds opencode.
  2. git switch -c agent-add-plot
  3. git log --oneline -1          (write down the start commit)
  4. opencode                      (then /models, and give the task)
EOF
