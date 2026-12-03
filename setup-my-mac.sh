#!/bin/bash

DOTFILES_URL="https://raw.githubusercontent.com/sprak3000/dotfiles/app-layout"

# Collected during the run for the final summary
FAILURES=()
WARNINGS=()
REPLACED=()

# Interface mode: "ui" (gum) or "plain"; asked during pre-flight unless a flag sets it
UI_MODE=""
REMOVE_GUM=0

# Groups to offer: each label goes with the function at the same position
GROUP_LABELS=(
  "Configure zsh: .zprofile, .zshrc"
  "Fonts: JetBrains Mono"
  "Security essentials: VeraCrypt"
  "Menu bar essentials: Jumpcut, Caffeine, f.lux, xbar, Vorssaint"
  "Hammerspoon: Hammerspoon, init.lua, ArrangeDesktop spoon"
  "CLI essentials: autojump, yt-dlp"
  "Fish shell: fish (default shell), config.fish, oh-my-fish, gitstatus theme"
  "iTerm2: iTerm2, settings"
  "Web browsers: Firefox Developer Edition, Chrome"
  "Chat clients: Slack, Discord"
  "JetBrains IDEs: WebStorm, PhpStorm, GoLand, DataGrip"
  "MacVim: MacVim, .vimrc, .gvimrc"
  "Developer tooling: git, gh, jq, vfox, tbls, go-task, revive"
  "GitHub setup: ~/github.com, git config, email, SSH key"
  "PHP: latest from shivammathur/php"
  "Docker: OrbStack"
  "Gaming: Rosetta, Steam, GOG Galaxy, Battle.net"
)
GROUP_FUNCTIONS=(
  configureZsh
  installFonts
  installSecurityEssentials
  installMenuBarEssentials
  installHammerspoon
  installCliEssentials
  installFishShell
  installIterm2
  installWebBrowsers
  installChatClients
  installJetBrainsIdes
  installMacVim
  installDeveloperTooling
  setUpGitHub
  installPhp
  installDocker
  installGaming
)

# Filled in by chooseGroups
SELECTED_LABELS=()
SELECTED_FUNCTIONS=()

for arg in "$@"; do
  case "$arg" in
    --ui)
      UI_MODE="ui"
      ;;
    --plain)
      UI_MODE="plain"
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

function isAppInstalled() {
  local app_name="$1"

  # Check common application directories
  if [[ -d "/Applications/${app_name}.app" ]] || [[ -d "$HOME/Applications/${app_name}.app" ]]; then
    return 0
  fi

  # Not installed
  return 1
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

function installHomebrewFormula() {
  local formula_name="$1"
  local app_name="$2"

  if isInstalled "${app_name}"; then
    echo "✅ ${app_name} already installed! Skipping..."
    return
  fi

  echo "🛠 Installing ${app_name}..."
  brew install "${formula_name}"
  echo "✅ ${app_name} installed!"
}

function installHomebrewCask() {
  local cask_name="$1"
  local app_name="$2"

  if isAppInstalled "${app_name}"; then
    echo "✅ ${app_name} already installed! Skipping..."
    return
  fi

  echo "🛠 Installing ${app_name}..."
  brew install --cask "${cask_name}"
  echo "✅ ${app_name} installed!"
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

### Groups ###

function configureZsh() {
  section "Configure zsh"
  placeConfig "zsh/.zprofile" "$HOME/.zprofile"
  placeConfig "zsh/.zshrc" "$HOME/.zshrc"
}

function fontsBrewfile() {
  cat <<'EOF'
cask "font-jetbrains-mono"
EOF
}

function installFonts() {
  section "Fonts"
  brewBundle "Fonts" fontsBrewfile
}

function securityEssentialsBrewfile() {
  cat <<'EOF'
cask "veracrypt-fuse-t"
EOF
}

function installSecurityEssentials() {
  section "Security essentials"
  sudo -v
  brewBundle "Security essentials" securityEssentialsBrewfile
}

function menuBarEssentialsBrewfile() {
  cat <<'EOF'
cask "jumpcut"
cask "caffeine"
cask "flux-app"
cask "xbar"
cask "vorssaint"
EOF
}

function installMenuBarEssentials() {
  section "Menu bar essentials"
  brewBundle "Menu bar essentials" menuBarEssentialsBrewfile
}

function hammerspoonBrewfile() {
  cat <<'EOF'
cask "hammerspoon"
EOF
}

function installHammerspoon() {
  local spoonsFolder="$HOME/.hammerspoon/Spoons"
  local archive

  section "Hammerspoon"

  if ! brewBundle "Hammerspoon" hammerspoonBrewfile; then
    return 1
  fi

  if ! placeConfig "hammerspoon/init.lua" "$HOME/.hammerspoon/init.lua"; then
    return 1
  fi

  if [[ -d "$spoonsFolder/ArrangeDesktop.spoon" ]]; then
    skip "The ArrangeDesktop spoon is already installed"
  else
    if ! createDirectory "$spoonsFolder"; then
      return 1
    fi

    archive="$(mktemp -d)/ArrangeDesktop.spoon.zip"

    if ! downloadFile "$archive" "https://github.com/Hammerspoon/Spoons/raw/master/Spoons/ArrangeDesktop.spoon.zip" "ArrangeDesktop spoon"; then
      return 1
    fi

    if ! runStep "Installing the ArrangeDesktop spoon" "Installed the ArrangeDesktop spoon" \
      unzip -q "$archive" -d "$spoonsFolder"; then
      return 1
    fi
  fi

  warn "Open Hammerspoon and give it Accessibility access in System Settings > Privacy & Security"
}

function cliEssentialsBrewfile() {
  cat <<'EOF'
brew "autojump"
brew "yt-dlp"
EOF
}

function installCliEssentials() {
  section "CLI essentials"
  brewBundle "CLI essentials" cliEssentialsBrewfile
}

function fishShellBrewfile() {
  cat <<'EOF'
brew "fish"
EOF
}

function installFishShell() {
  local fishPath="/opt/homebrew/bin/fish"
  local installer

  section "Fish shell"

  if ! brewBundle "Fish shell" fishShellBrewfile; then
    return 1
  fi

  if grep -qxF "$fishPath" /etc/shells; then
    skip "$fishPath is already in /etc/shells"
  else
    sudo -v

    if ! runStep "Adding $fishPath to /etc/shells" "Added $fishPath to /etc/shells" \
      sudo sh -c "printf '%s\n' '$fishPath' >> /etc/shells"; then
      return 1
    fi
  fi

  if [[ "$(dscl . -read "/Users/$USER" UserShell)" == "UserShell: $fishPath" ]]; then
    skip "fish is already your default shell"
  else
    step "Making fish your default shell"

    if ! chsh -s "$fishPath"; then
      fail "Could not make fish your default shell"
      return 1
    fi

    ok "Made fish your default shell"
  fi

  if ! placeConfig "fish/config.fish" "$HOME/.config/fish/config.fish"; then
    return 1
  fi

  if [[ -d "$HOME/.local/share/omf" ]]; then
    skip "oh-my-fish already installed"
  else
    installer="$(mktemp -d)/install"

    if ! downloadFile "$installer" "https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install" "oh-my-fish installer"; then
      return 1
    fi

    if ! runStep "Installing oh-my-fish" "Installed oh-my-fish" \
      fish "$installer" --noninteractive; then
      return 1
    fi
  fi

  if [[ -d "$HOME/.local/share/omf/themes/gitstatus" ]]; then
    skip "The gitstatus theme is already installed"
  elif ! runStep "Installing the gitstatus theme" "Installed the gitstatus theme" \
    fish --command "omf install gitstatus"; then
    return 1
  fi

  runStep "Setting the gitstatus theme" "Set the gitstatus theme" \
    fish --command "omf theme gitstatus"
}

function iterm2Brewfile() {
  cat <<'EOF'
cask "iterm2"
EOF
}

function installIterm2() {
  local settingsFolder="$HOME/.iterm2"

  section "iTerm2"

  if ! brewBundle "iTerm2" iterm2Brewfile; then
    return 1
  fi

  if ! placeConfig "iterm2/com.googlecode.iterm2.plist" "$settingsFolder/com.googlecode.iterm2.plist"; then
    return 1
  fi

  if ! runStep "Setting iTerm2's settings folder to $settingsFolder" "Set iTerm2's settings folder to $settingsFolder" \
    defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$settingsFolder"; then
    return 1
  fi

  runStep "Telling iTerm2 to load settings from that folder" "Told iTerm2 to load settings from that folder" \
    defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true
}

function webBrowsersBrewfile() {
  cat <<'EOF'
cask "firefox@developer-edition"
cask "google-chrome"
EOF
}

function installWebBrowsers() {
  section "Web browsers"
  brewBundle "Web browsers" webBrowsersBrewfile
}

function chatClientsBrewfile() {
  cat <<'EOF'
cask "slack"
cask "discord"
EOF
}

function installChatClients() {
  section "Chat clients"
  brewBundle "Chat clients" chatClientsBrewfile
}

function jetBrainsIdesBrewfile() {
  cat <<'EOF'
cask "webstorm"
cask "phpstorm"
cask "goland"
cask "datagrip"
EOF
}

function installJetBrainsIdes() {
  section "JetBrains IDEs"
  brewBundle "JetBrains IDEs" jetBrainsIdesBrewfile
}

function macVimBrewfile() {
  cat <<'EOF'
cask "macvim-app"
EOF
}

function installMacVim() {
  section "MacVim"

  if ! brewBundle "MacVim" macVimBrewfile; then
    return 1
  fi

  placeConfig "vim/.vimrc" "$HOME/.vimrc"
  placeConfig "vim/.gvimrc" "$HOME/.gvimrc"
}

function developerToolingBrewfile() {
  cat <<'EOF'
brew "git"
brew "gh"
brew "jq"
brew "vfox"
brew "tbls"
brew "go-task"
brew "revive"
EOF
}

function installDeveloperTooling() {
  section "Developer tooling"
  brewBundle "Developer tooling" developerToolingBrewfile
}

function keyHasPassphrase() {
  ! ssh-keygen -y -P "" -f "$1" >/dev/null 2>&1
}

function createGitHubKey() {
  local key="$1"
  local email="$2"

  if [[ -f "$key" ]]; then
    skip "The $key key already exists"

    if ! keyHasPassphrase "$key"; then
      fail "The $key key has no passphrase. Add one with: ssh-keygen -p -f $key"
      return 1
    fi

    return 0
  fi

  while true; do
    step "Creating the $key key"
    ssh-keygen -t ed25519 -f "$key" -C "$email"

    if keyHasPassphrase "$key"; then
      ok "Created the $key key"
      return 0
    fi

    warn "The key needs a passphrase. Creating it again."
    rm -f "$key" "$key.pub"
  done
}

function setUpGitHubSsh() {
  local email="$1"
  local sshConfig="$HOME/.ssh/config"
  local keyName
  local key
  local output

  if ! isInstalled "gh"; then
    fail "The SSH steps need gh. Pick Developer tooling too."
    return 1
  fi

  if ! createDirectory "$HOME/.ssh"; then
    return 1
  fi

  if ! runStep "Making $HOME/.ssh private" "Made $HOME/.ssh private" chmod 700 "$HOME/.ssh"; then
    return 1
  fi

  if ! placeConfig "ssh/config" "$sshConfig"; then
    return 1
  fi

  ask "Name for the GitHub SSH key (id_<name>_ed25519)? [github]"
  keyName="${ANSWER:-github}"
  key="$HOME/.ssh/id_${keyName}_ed25519"

  cat >>"$sshConfig" <<EOT

Host github.com
  AddKeysToAgent yes
  UseKeychain yes
  IdentityFile ~/.ssh/id_${keyName}_ed25519
EOT
  ok "Added the github.com block to $sshConfig"

  if ! createGitHubKey "$key" "$email"; then
    return 1
  fi

  step "Saving the key's passphrase to Keychain"
  if ! ssh-add --apple-use-keychain "$key"; then
    fail "Could not save the key's passphrase to Keychain"
    return 1
  fi
  ok "Saved the key's passphrase to Keychain"

  if gh auth status --hostname github.com >/dev/null 2>&1; then
    skip "gh is already signed in to GitHub"
  else
    step "Signing in to GitHub with gh"
    if ! gh auth login --hostname github.com --git-protocol ssh --web --skip-ssh-key --scopes admin:public_key; then
      fail "Could not sign in to GitHub with gh"
      return 1
    fi
    ok "Signed in to GitHub with gh"
  fi

  if ! runStep "Uploading the key to GitHub" "Uploaded the key to GitHub" \
    gh ssh-key add "$key.pub" --title "$(scutil --get ComputerName)"; then
    return 1
  fi

  output="$(ssh -T -o StrictHostKeyChecking=accept-new git@github.com 2>&1)"
  log "$output"

  if [[ "$output" != *"successfully authenticated"* ]]; then
    fail "Could not connect to GitHub over SSH (see $LOG_FILE)"
    return 1
  fi

  ok "Connected to GitHub over SSH"
}

function setUpGitHub() {
  local gitConfig="$HOME/.config/git/config"
  local email

  section "GitHub setup"
  createDirectory "$HOME/github.com"

  if ! placeConfig "git/config" "$gitConfig"; then
    return 1
  fi

  ask "Email for git commits?"
  email="$ANSWER"

  if [[ -z "$email" ]]; then
    warn "No git email set. Set it later with: git config --global user.email you@example.com"
  elif ! runStep "Setting the git email" "Set the git email to $email" \
    git config --file "$gitConfig" user.email "$email"; then
    return 1
  fi

  setUpGitHubSsh "$email"
}

function phpBrewfile() {
  cat <<'EOF'
brew "shivammathur/php/php"
EOF
}

function installPhp() {
  section "PHP"
  brewBundle "PHP" phpBrewfile
}

function dockerBrewfile() {
  cat <<'EOF'
cask "orbstack"
EOF
}

function installDocker() {
  section "Docker"
  brewBundle "Docker" dockerBrewfile
}

function gamingBrewfile() {
  cat <<'EOF'
cask "steam"
cask "gog-galaxy"
cask "battle-net"
EOF
}

function installGaming() {
  section "Gaming"
  sudo -v

  if ! installRosetta; then
    return 1
  fi

  brewBundle "Gaming" gamingBrewfile
}

### >>> Installation steps <<< ###

whoami=$(whoami)
userdir="/Users/$whoami"

banner "Set up my Mac" "https://github.com/sprak3000/setup-my-mac" "Installs your selected groups and their configuration"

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

if [[ -z "$UI_MODE" ]]; then
  note "UI mode provides menus and nicer prompts."
  note "It installs gum for this run only and removes it when setup finishes."

  if confirm "Use UI mode?" yes; then
    UI_MODE="ui"
  else
    UI_MODE="plain"
  fi
fi

if [[ "$UI_MODE" == "ui" ]] && ! isInstalled "gum"; then
  if runStep "Installing gum" "Installed gum" brew install gum; then
    REMOVE_GUM=1
  else
    warn "Could not install gum. Continuing in plain mode."
    UI_MODE="plain"
  fi
fi

section "Choose what to install"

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

for groupFunction in "${SELECTED_FUNCTIONS[@]}"; do
  "$groupFunction"
done

# installRosetta

# ### Fonts ###

# foundJetBrainsMonoFont=false
# for font in ~/Library/Fonts/*JetBrains* /Library/Fonts/*JetBrains*; do
#   if [[ -e "$font" ]]; then
#     foundJetBrainsMonoFont=true
#     break
#   fi
# done

# if [[ "$foundJetBrainsMonoFont" == "true" ]]; then
#   echo "✅ JetBrains Mono fonts already installed! Skipping..."
# else
#   echo "🛠  Installing JetBrains Mono font..."
#   brew install --cask font-jetbrains-mono
#   echo "✅ JetBrains Mono font installed!"
# fi

# ### Fish shell ###

# installHomebrewFormula "fish" "fish"

# if [ 1 = "$(grep --count fish /etc/shells)" ]; then
#   echo "✅ fish is already in list of allowed shells! Skipping..."
# else
#   echo "🛠  Adding fish shell to list of allowed shells..."
#   command -v fish | sudo tee -a /etc/shells
#   echo "✅ fish shell added to the list of allowed shells!"
# fi

# if [ 1 = "$(dscl . -read "$userdir" UserShell | grep --count fish)" ]; then
#   echo "✅ fish is already the default shell! Skipping..."
# else
#   chsh -s "$(command -v fish)"
#   echo "✅ fish is now the default shell!"
# fi

# downloadFile "$userdir/.config/fish/config.fish" "https://raw.githubusercontent.com/sprak3000/dotfiles/refs/heads/main/private_dot_config/private_fish/config.fish" "fish configuration file"

# if  [[ -d "$userdir/.local/share/omf" ]]; then
#   echo "✅ oh-my-fish is already installed! Skipping..."
# else
#   echo "🛠 Installing oh-my-fish..."
#   curl -sL https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install > /tmp/omf-install
#   fish /tmp/omf-install --noninteractive
#   rm /tmp/omf-install
#   echo "✅ oh-my-fish installed!"
# fi

# if [[ -d "$userdir/.local/share/omf/pkg/bass" ]]; then
#   echo "✅ The oh-my-fish bass package is already installed! Skipping..."
# else
#   echo "🛠  Installing oh-my-fish bass package..."
#   fish --command="omf install bass"
#   echo "✅ oh-my-fish package bass installed!"
# fi

# if [[ -d "$userdir/.local/share/omf/themes/gitstatus" ]]; then
#   echo "✅ The oh-my-fish gitstatus theme is already installed! Skipping..."
# else
#   echo "🛠  Installing oh-my-fish gitstatus theme..."
#   fish --command="omf install gitstatus"
#   echo "✅ oh-my-fish gitstatus theme installed!"
# fi

# if fileExists "$userdir/.config/omf/theme" && [[ "$(cat "$userdir/.config/omf/theme")" == "gitstatus" ]]; then
#   echo "✅ fish theme already set to gitstatus! Skipping..."
# else
#   echo "🛠  Setting fish theme to gitstatus..."
#   fish --command="omf theme gitstatus"
#   echo "✅ fish theme set to gitstatus!"
# fi

# ### Terminal & utilities ###

# installHomebrewCask "iTerm2" "iTerm"
# downloadFile "$userdir/.zprofile" "https://raw.githubusercontent.com/sprak3000/dotfiles/refs/heads/main/dot_zprofile" ".zprofile file"
# downloadFile "$userdir/.zshrc" "https://raw.githubusercontent.com/sprak3000/dotfiles/refs/heads/main/dot_zshrc" ".zshrc file"

# installHomebrewFormula "autojump" "autojump"
# installHomebrewFormula "vfox" "vfox"
# installHomebrewFormula "yt-dlp" "yt-dlp"
# installHomebrewFormula "jq" "jq"
# installHomebrewFormula "tbls" "tbls"
# installHomebrewFormula "go-task" "task"
# installHomebrewFormula "revive" "revive"

# ### System utilities ###

# installHomebrewCask "jumpcut" "Jumpcut"
# installHomebrewCask "caffeine" "Caffeine"
# installHomebrewCask "flux-app" "Flux"
# installHomebrewCask "veracrypt" "VeraCrypt"
# #installHomebrewCask "logi-options+" "logioptionsplus"

# installHomebrewCask "xbar" "xbar"
# #if [[ -d "$userdir/.xbar" ]]; then
# #  echo "✅ $userdir/.xbar directory already exists! Skipping..."
# #else
# #  echo "🛠  Creating $userdir/.xbar directory..."
# #  ln -s ~/Library/Application\ Support/xbar/plugins ~/.xbar
# #  echo "✅ $userdir/.xbar directory created!"
# #fi

# installHomebrewCask "hammerspoon" "Hammerspoon"
# createDirectory "$userdir/.hammerspoon/Spoons"
# downloadFile "$userdir/.hammerspoon/init.lua" "https://raw.githubusercontent.com/sprak3000/dotfiles/refs/heads/main/dot_hammerspoon/init.lua" "Hammerspoon configuration file"
# if [[ -d "$userdir/.hammerspoon/Spoons/ArrangeDesktop.spoon" ]]; then
#   echo "✅ ArrangeDesktop spoon already installed! Skipping..."
# else
#   downloadFile "/tmp/ArrangeDesktop.spoon.zip" "https://github.com/Hammerspoon/Spoons/raw/master/Spoons/ArrangeDesktop.spoon.zip" "ArrangeDesktop spoon archive file"
#   unzip /tmp/ArrangeDesktop.spoon.zip -d "$userdir/.hammerspoon/Spoons/"
#   rm /tmp/ArrangeDesktop.spoon.zip
#   echo "✅ ArrangeDesktop spoon installed!"
# fi

# ### Web browsers ###

# installHomebrewCask "firefox@developer-edition" "Firefox Developer Edition"
# installHomebrewCask "google-chrome" "Google Chrome"

# ### Chat clients ###

# installHomebrewCask "slack" "Slack"
# installHomebrewCask "discord" "Discord"
# installHomebrewCask "zoom" "zoom.us"

# ### IDEs ###

# installHomebrewCask "webstorm" "WebStorm"
# installHomebrewCask "phpstorm" "PHPStorm"
# installHomebrewCask "goland" "GoLand"
# installHomebrewCask "datagrip" "DataGrip"

# installHomebrewCask "macvim" "MacVim"
# downloadFile "$userdir/.gvimrc" "https://raw.githubusercontent.com/sprak3000/dotfiles/refs/heads/main/dot_gvimrc" ".gvimrc" ".gvimrc file"
# downloadFile "$userdir/.vimrc" "https://raw.githubusercontent.com/sprak3000/dotfiles/refs/heads/main/dot_vimrc" ".vimrc" ".vimrc file"

# ### Docker ###

# installHomebrewCask "orbstack" "OrbStack"

# ### PHP ###

# if [[ -d "$(brew --repository)/Library/Taps/shivammathur/homebrew-php" ]]; then
#   echo "✅ shivammathur/php tap already installed! Skipping..."
# else
#   echo "🛠  Installing shivammathur/php tap..."
#   brew tap shivammathur/php
#   echo "✅ shivammathur/php installed!"
# fi

# installHomebrewFormula "shivammathur/php/php@8.5" "PHP"

# ### Gaming ###

# installHomebrewCask "gog-galaxy" "GOG Galaxy"
# installHomebrewCask "steam" "Steam"
# installHomebrewCask "battle-net" "Battle.net"

# ### GitHub ###

# createDirectory "$userdir/github.com"

# ### Wallpapers ###

# createDirectory "$userdir/Pictures/wallpaper"

section "Wrapping up"
removeGum

printSummary

if [[ ${#FAILURES[@]} -gt 0 ]]; then
  exit 1
fi

exit 0
