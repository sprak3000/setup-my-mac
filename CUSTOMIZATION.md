# Customization

This tutorial builds your own setup from `template.sh`, a copy of the setup script with all the tooling but no
groups. Each step adds to a made-up Writing tools group.

> [!NOTE]
> This tutorial covers a sub-set of functionality available. Refer to the [full list of Helpers](#helpers) for
> additional tools to use.

## 1. Start from the template

Fork this repo on GitHub, clone your fork, and replace the setup script with the template:

```shell
git clone git@github.com:<GitHub username>/<repo name>.git
cd <repo name>
cp template.sh setup-my-mac.sh
```

In `setup-my-mac.sh`, replace the placeholders in `DOTFILES_URL` and in the `banner` line with your own GitHub
username, repo name, and branch.

## 2. Run it with no groups

Run the script from your clone to see the flow:

```shell
bash setup-my-mac.sh --ui
```

Setup installs Homebrew if needed, then shows:

```
==> Choose what to install
  ↷ No groups defined. Add some to GROUP_LABELS and GROUP_FUNCTIONS.
```

Run the file from your clone while you work on it. The curl command in the README downloads the script from GitHub,
so it only picks up changes you have pushed.

## 3. Add your first group

A group is usually two functions: one that prints a [Brewfile](https://docs.brew.sh/Brew-Bundle-and-Brewfile), and one
that installs it. Add them below `### Groups ###`:

```bash
function writingToolsBrewfile() {
  cat <<'EOF'
cask "obsidian"
EOF
}

function installWritingTools() {
  section "Writing tools"
  brewBundle "Writing tools" writingToolsBrewfile
}
```

`brewBundle` installs everything in the Brewfile, then checks that it all installed.

Then add the group to the two lists at the top of the script:

```bash
GROUP_LABELS=(
  "Writing tools: Obsidian"
)

GROUP_FUNCTIONS=(
  installWritingTools
)
```

Each label and its function must sit at the same position in both lists. The order of the lists is both the menu
order and the order the groups run in.

Run the script again and pick Writing tools.

> [!TIP]
> Keep groups self-contained. A group installs everything it needs itself, even if another group installs the same
> thing. Homebrew skips anything already installed, and every group works no matter which others are picked.

## 4. Add a config file

Setup copies configuration files from a dotfiles repo. `DOTFILES_URL` is the raw base URL of that repo and branch.
`placeConfig` takes a path relative to `DOTFILES_URL` and the place to put the file:

```bash
function writingToolsBrewfile() {
  cat <<'EOF'
cask "obsidian"
brew "pandoc"
EOF
}

function installWritingTools() {
  section "Writing tools"

  if ! brewBundle "Writing tools" writingToolsBrewfile; then
    return 1
  fi

  placeConfig "pandoc/defaults.yaml" "$HOME/.local/share/pandoc/defaults.yaml"
}
```

If a file already exists at the destination, `placeConfig` backs it up first and lists it in the summary.

Returning `1` stops the rest of the group. The helpers already print the failure and add it to the summary.

## 5. Add a post-install step

`runStep` runs any command with a spinner and logs its output. `warn` prints a reminder and repeats it in the
summary at the end:

```bash
function installWritingTools() {
  local notesFolder="$HOME/Documents/notes"

  section "Writing tools"

  if ! brewBundle "Writing tools" writingToolsBrewfile; then
    return 1
  fi

  if ! placeConfig "pandoc/defaults.yaml" "$HOME/.local/share/pandoc/defaults.yaml"; then
    return 1
  fi

  if ! createDirectory "$notesFolder"; then
    return 1
  fi

  if ! runStep "Creating a welcome note" "Created a welcome note" \
    touch "$notesFolder/Welcome.md"; then
    return 1
  fi

  warn "Open Obsidian and choose $notesFolder as your vault"
}
```

## 6. Ask a question

`ask` puts the answer in `ANSWER`. `confirm` asks a yes/no question with a default, and returns 0 for yes. Replace
the notes folder and welcome note steps with:

```bash
  ask "Folder for your notes? [$HOME/Documents/notes]"
  notesFolder="${ANSWER:-$HOME/Documents/notes}"

  if ! createDirectory "$notesFolder"; then
    return 1
  fi

  if confirm "Create a welcome note?" no; then
    runStep "Creating a welcome note" "Created a welcome note" \
      touch "$notesFolder/Welcome.md"
  fi
```

Both work in UI mode and plain mode.

## 7. Steps that need your password

Some casks use installer packages, which ask for your password. Run `sudo -v` right before them, so the prompt shows
up where you expect it:

```bash
function installWritingTools() {
  section "Writing tools"
  sudo -v
  brewBundle "Writing tools" writingToolsBrewfile
}
```

## 8. Check your changes

Check the script for syntax errors and common mistakes with [ShellCheck](https://www.shellcheck.net/):

```shell
bash -n setup-my-mac.sh
shellcheck setup-my-mac.sh
```

## 9. Update the docs

Update `README.md` and `WHAT-I-USE.md` to describe your own setup, including the curl commands in the README.

## 10. Run your fork

Once your changes are pushed, run setup on a new Mac with the README command, pointed at your fork and branch:

```shell
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/<GitHub username>/<repo name>/refs/heads/<branch>/setup-my-mac.sh)" setup-my-mac --ui
```

## Helpers

|        Helper        | Usage                                           | What it does                                                                                                   |
|:--------------------:|-------------------------------------------------|----------------------------------------------------------------------------------------------------------------|
|      `section`       | `section "Name"`                                | Prints a group heading                                                                                         |
|     `brewBundle`     | `brewBundle "Name" brewfileFunction`            | Installs the Brewfile, then verifies everything in it installed. Skips both if everything is already installed |
|    `placeConfig`     | `placeConfig "path/in/dotfiles" "destination"`  | Backs up any existing file, then downloads the file from your dotfiles                                         |
|  `createDirectory`   | `createDirectory "path"`                        | Creates a directory, skipping it if it already exists                                                          |
|    `downloadFile`    | `downloadFile "output" "url" "description"`     | Downloads a file, skipping it if it already exists                                                             |
|      `runStep`       | `runStep "Doing it" "Did it" command [args...]` | Runs a command with a spinner and logs its output                                                              |
|        `ask`         | `ask "Question?"`                               | Asks for text and puts the answer in `ANSWER`                                                                  |
|      `confirm`       | `confirm "Question?" yes\|no`                   | Asks a yes/no question with the given default; returns 0 for yes                                               |
|        `warn`        | `warn "Message"`                                | Prints a warning and repeats it in the summary                                                                 |
|   `installRosetta`   | `installRosetta`                                | Installs Rosetta 2 if it isn't already installed                                                               |
| `OPEN_AFTER_SUMMARY` | `OPEN_AFTER_SUMMARY+=("path")`                  | Opens the file or app after the summary prints                                                                 |
