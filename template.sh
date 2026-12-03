#!/bin/bash

DOTFILES_URL="https://raw.githubusercontent.com/<GitHub username>/<repo name>/<branch>"

# Collected during the run for the final summary
FAILURES=()
WARNINGS=()
# Files or apps to open once the summary has printed
OPEN_AFTER_SUMMARY=()
REPLACED=()

# Mode asked for by a flag or during pre-flight: "ui" (gum) or "plain"
REQUESTED_MODE=""
# Mode in use; switches to "ui" only once gum is installed
UI_MODE="plain"
REMOVE_GUM=0

# Groups to offer: each label goes with the function at the same position
GROUP_LABELS=()
GROUP_FUNCTIONS=()

# Filled in by chooseGroups
SELECTED_LABELS=()
SELECTED_FUNCTIONS=()

for arg in "$@"; do
  case "$arg" in
    --ui)
      REQUESTED_MODE="ui"
      ;;
    --plain)
      REQUESTED_MODE="plain"
      ;;
    *)
      echo "Unknown option: $arg. Use --ui or --plain."
      exit 1
      ;;
  esac
done

# Colors only when printing to a terminal, not when output goes to a file
if [[ -t 1 ]]; then
  RED=$'\033[31m'
  GREEN=$'\033[32m'
  YELLOW=$'\033[33m'
  BLUE=$'\033[34m'
  DIM=$'\033[2m'
  BOLD=$'\033[1m'
  RESET=$'\033[0m'
fi

# One log file per run; everything shown on screen and all command output goes here
LOG_FILE="$HOME/Library/Logs/setup-my-mac/$(date +%Y-%m-%d-%H%M%S).log"
mkdir -p "$(dirname "$LOG_FILE")"

function log() {
  printf '%s\n' "$1" >>"$LOG_FILE"
}

# Usage: banner "Line 1" "Line 2" ...
function banner() {
  local rule="━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  local line

  printf '\n%s%s%s\n' "$BOLD" "$BLUE" "$rule"
  log "$rule"

  for line in "$@"; do
    printf '  %s\n' "$line"
    log "  $line"
  done

  printf '%s%s\n' "$rule" "$RESET"
  log "$rule"
}

function section() {
  printf '\n%s==> %s%s\n' "$BOLD" "$1" "$RESET"
  log "==> $1"
}

function note() {
  printf '    %s\n' "$1"
  log "    $1"
}

function step() {
  printf '  %s→%s %s\n' "$BLUE" "$RESET" "$1"
  log "  → $1"
}

function ok() {
  printf '  %s✓%s %s\n' "$GREEN" "$RESET" "$1"
  log "  ✓ $1"
}

function skip() {
  printf '  %s↷%s %s\n' "$DIM" "$RESET" "$1"
  log "  ↷ $1"
}

function warn() {
  printf '  %s!%s %s\n' "$YELLOW" "$RESET" "$1"
  log "  ! $1"
  WARNINGS+=("$1")
}

function fail() {
  printf '  %s✗%s %s\n' "$RED" "$RESET" "$1"
  log "  ✗ $1"
  FAILURES+=("$1")
}

# Usage: runStep "In-progress title" "Done title" command [args...]
function runStep() {
  local title="$1"
  local doneTitle="$2"
  shift 2

  log "--- $title"

  "$@" >>"$LOG_FILE" 2>&1 &
  STEP_PID=$!
  spin "$STEP_PID" "$title"

  if wait "$STEP_PID"; then
    STEP_PID=""
    ok "$doneTitle"
    return 0
  fi

  STEP_PID=""
  fail "$title failed (see $LOG_FILE)"
  return 1
}

function spin() {
  local pid="$1"
  local title="$2"
  local frames=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
  local i=0

  if [[ "$UI_MODE" == "ui" ]]; then
    gum spin --title "$title" -- bash -c "while kill -0 $pid 2>/dev/null; do sleep 0.1; done"
    return
  fi

  while kill -0 "$pid" 2>/dev/null; do
    printf '\r  %s%s%s %s' "$BLUE" "${frames[i % 10]}" "$RESET" "$title"
    i=$((i + 1))
    sleep 0.1
  done

  printf '\r\033[K'
}

function onInterrupt() {
  trap '' TERM
  kill -TERM 0

  printf '\n'
  fail "Stopped by Ctrl-C (see $LOG_FILE)"
  removeGum
  exit 130
}

trap onInterrupt INT

function detectOS() {
  if [[ "$OSTYPE" =~ ^darwin ]]; then
    ok "macOS detected"
    return
  fi

  fail "You are not running on a macOS system. Exiting..."
  exit 1
}

function isInstalled() {
  local loc

  # It is not installed
  if ! loc="$(type -p "$1")" || [[ -z $loc ]]; then
    return 1
  fi

  # It is installed.
  return 0
}

function createDirectory() {
  # Directory already exists
  if [[ -d "$1" ]]; then
    skip "$1 directory already exists"
    return 0
  fi

  if ! runStep "Creating $1 directory" "Created $1 directory" mkdir -p "$1"; then
    return 1
  fi

  return 0
}

function fileExists() {
  # File does not exist
  if [[ ! -f "$1" ]]; then
    return 1
  fi

  # File exists
  return 0
}

function installRosetta() {
  if /usr/bin/pgrep -q oahd; then
    skip "Rosetta 2 already installed"
    return 0
  fi

  if ! runStep "Installing Rosetta 2" "Installed Rosetta 2" softwareupdate --install-rosetta --agree-to-license; then
    return 1
  fi

  return 0
}

function installHomebrew() {
  if isInstalled "brew"; then
    skip "Homebrew already installed"
    return 0
  fi

  local installer

  sudo -v

  installer="$(mktemp -d)/install.sh"

  if ! downloadFile "$installer" "https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh" "Homebrew installer"; then
    return 1
  fi

  if ! runStep "Installing Homebrew" "Installed Homebrew" \
    env NONINTERACTIVE=1 /bin/bash "$installer"; then
    return 1
  fi

  # Add Homebrew to PATH for the current session
  eval "$(/opt/homebrew/bin/brew shellenv)"

  return 0
}

function downloadFile() {
  local output="$1"
  local url="$2"
  local description="$3"

  if fileExists "${output}"; then
    skip "The ${description} already exists"
    return 0
  fi

  if ! runStep "Downloading the ${description}" "Downloaded the ${description}" \
    curl --fail --silent --show-error --location --retry 3 --create-dirs --output "${output}" "${url}"; then
    rm -f "${output}"
    return 1
  fi

  return 0
}

# Usage: brewBundle "Group name" brewfileFunction
function brewBundle() {
  local name="$1"
  local brewfileFunction="$2"
  local brewfile

  brewfile="$(mktemp)"
  "$brewfileFunction" >"$brewfile"

  if brew bundle check --file="$brewfile" >>"$LOG_FILE" 2>&1; then
    skip "Everything in the $name group is already installed"
    rm -f "$brewfile"
    return 0
  fi

  if ! runStep "Installing items for the $name group" "Installed items for the $name group" \
    brew bundle --file="$brewfile"; then
    rm -f "$brewfile"
    return 1
  fi

  if ! runStep "Verifying items for the $name group" "Verified items for the $name group" \
    brew bundle check --verbose --file="$brewfile"; then
    rm -f "$brewfile"
    return 1
  fi

  rm -f "$brewfile"
  return 0
}

# Usage: confirm "Question?" yes|no  (returns 0 for yes, 1 for no)
function confirm() {
  local question="$1"
  local default="$2"
  local choices="[y/N]"
  local answer

  if [[ "$UI_MODE" == "ui" ]]; then
    local gumDefault="--default=false"

    if [[ "$default" == "yes" ]]; then
      gumDefault="--default=true"
    fi

    local status

    gum confirm "$gumDefault" "$question"
    status=$?

    if [[ $status -eq 130 ]]; then
      onInterrupt
    fi

    if [[ $status -eq 0 ]]; then
      log "  ? $question yes"
      return 0
    fi

    log "  ? $question no"
    return 1
  fi

  if [[ "$default" == "yes" ]]; then
    choices="[Y/n]"
  fi

  read -r -p "  ? $question $choices " answer
  log "  ? $question $choices $answer"

  if [[ -z "$answer" ]]; then
    answer="$default"
  fi

  if [[ "$answer" =~ ^[Yy] ]]; then
    return 0
  fi

  return 1
}

# Usage: ask "Question?"  (the answer is put in ANSWER)
function ask() {
  local question="$1"
  local status

  ANSWER=""

  if [[ "$UI_MODE" == "ui" ]]; then
    ANSWER="$(gum input --header "$question")"
    status=$?

    if [[ $status -eq 130 ]]; then
      onInterrupt
    fi
  else
    read -r -p "  ? $question " ANSWER
  fi

  log "  ? $question $ANSWER"
}

function removeGum() {
  if [[ "$REMOVE_GUM" -eq 1 ]]; then
    UI_MODE="plain"
    REMOVE_GUM=0
    runStep "Removing gum" "Removed gum" brew uninstall gum
  fi
}

function chooseGroups() {
  local i
  local picked=""

  SELECTED_LABELS=()
  SELECTED_FUNCTIONS=()

  if [[ "$UI_MODE" == "ui" ]]; then
    picked="$(printf '%s\n' "${GROUP_LABELS[@]}" | gum choose --no-limit --header "Pick the groups to install")"

    if [[ $? -eq 130 ]]; then
      onInterrupt
    fi
  fi

  for i in "${!GROUP_LABELS[@]}"; do
    if [[ "$UI_MODE" == "ui" ]]; then
      if ! grep -qxF "${GROUP_LABELS[i]}" <<<"$picked"; then
        continue
      fi
      log "  ? Picked ${GROUP_LABELS[i]}"
    elif ! confirm "Install ${GROUP_LABELS[i]}?" no; then
      continue
    fi

    SELECTED_LABELS+=("${GROUP_LABELS[i]}")
    SELECTED_FUNCTIONS+=("${GROUP_FUNCTIONS[i]}")
  done
}

function printSummary() {
  local item

  banner "Summary"
  step "Full log: $LOG_FILE"

  for item in "${FAILURES[@]}"; do
    fail "$item"
  done

  for item in "${WARNINGS[@]}"; do
    warn "$item"
  done

  for item in "${REPLACED[@]}"; do
    warn "$item"
  done
}

# Usage: placeConfig "path/in/dotfiles" "destination"
function placeConfig() {
  local source="$1"
  local destination="$2"
  local backup=""

  if [[ -f "$destination" ]]; then
    backup="$destination.backup-$(date +%Y-%m-%d-%H%M%S)"

    if ! runStep "Backing up the existing $destination to $backup" "Backed up the existing $destination to $backup" \
      mv "$destination" "$backup"; then
      return 1
    fi
  fi

  if ! downloadFile "$destination" "$DOTFILES_URL/$source" "$source file"; then
    if [[ -n "$backup" ]]; then
      mv "$backup" "$destination"
      warn "Restored the original $destination from $backup"
    fi

    return 1
  fi

  if [[ -n "$backup" ]]; then
    REPLACED+=("Replaced $destination. Find the original backed up to $backup")
  fi

  return 0
}

# Usage: setDefault domain key bool|int|string value
function setDefault() {
  local domain="$1"
  local key="$2"
  local type="$3"
  local value="$4"
  local expected="$value"
  local actual

  defaults write "$domain" "$key" "-$type" "$value"

  if [[ "$type" == "bool" ]]; then
    [[ "$value" == "true" ]] && expected="1" || expected="0"
  fi

  actual="$(defaults read "$domain" "$key" 2>/dev/null)"

  if [[ "$actual" == "$expected" ]]; then
    ok "Set $domain $key to $value"
  else
    warn "$domain $key did not stick (wanted $expected, got ${actual:-nothing}). Set it in System Settings."
  fi
}

### Groups ###

### >>> Installation steps <<< ###

banner "Set up my Mac" "https://github.com/<GitHub username>/<repo name>" "Installs your selected groups and their configuration"

section "Pre-flight checks"
detectOS

if ! isInstalled "brew"; then
  note "This script relies on Homebrew for software installation."
  note "Installing Homebrew also installs Apple's command line tools and will ask you for your password."
  note "If you do not install Homebrew, the setup process will end."

  if ! confirm "Install Homebrew?" yes; then
    fail "Homebrew installation declined. Setup aborted."
    exit 1
  fi
fi

if ! installHomebrew; then
  fail "Homebrew could not be installed. Setup aborted."
  exit 1
fi

runStep "Turning off Homebrew analytics" "Turned off Homebrew analytics" brew analytics off

if [[ -z "$REQUESTED_MODE" ]]; then
  note "UI mode provides menus and nicer prompts."
  note "It installs gum for this run only and removes it when setup finishes."

  if confirm "Use UI mode?" yes; then
    REQUESTED_MODE="ui"
  else
    REQUESTED_MODE="plain"
  fi
fi

if [[ "$REQUESTED_MODE" == "ui" ]]; then
  if isInstalled "gum"; then
    UI_MODE="ui"
  elif runStep "Installing gum" "Installed gum" brew install gum; then
    REMOVE_GUM=1
    UI_MODE="ui"
  else
    warn "Could not install gum. Continuing in plain mode."
  fi
fi

section "Choose what to install"

if [[ ${#GROUP_LABELS[@]} -eq 0 ]]; then
  skip "No groups defined. Add some to GROUP_LABELS and GROUP_FUNCTIONS."
else
  while true; do
    chooseGroups

    if [[ ${#SELECTED_LABELS[@]} -eq 0 ]]; then
      skip "No groups selected"
      break
    fi

    for label in "${SELECTED_LABELS[@]}"; do
      step "$label"
    done

    if confirm "Start installing?" no; then
      break
    fi
  done
fi

for groupFunction in "${SELECTED_FUNCTIONS[@]}"; do
  "$groupFunction"
done

section "Wrapping up"
removeGum

printSummary

for path in "${OPEN_AFTER_SUMMARY[@]}"; do
  open "$path"
done

if [[ ${#FAILURES[@]} -gt 0 ]]; then
  exit 1
fi

exit 0
