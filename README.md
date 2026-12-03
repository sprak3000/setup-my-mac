# Set up my Mac

This is a repeatable and semi-automated process to set up and customize a new Mac with the
[software I use](./WHAT-I-USE.md). [Learn how](./CUSTOMIZATION.md) to customize this for your own needs.

> [!IMPORTANT]
> Setup requires [Homebrew](https://brew.sh/) to be installed. If you decline to install it, the setup process ends.

> [!TIP]
> - Existing configuration files are backed up before being replaced.
> - Each run is logged to `~/Library/Logs/setup-my-mac/`.

> [!NOTE]
> - **Latest silicon used:** Apple M4 Max
> - **Latest macOS version used:** `Tahoe 26.0.1`

> [!WARNING]
> Known issues:
>
> - The Battle.net Homebrew cask drops a manual installer on the system. You need to examine the output to find the
    command to run.

## Steps

1. Power on the machine and run through the [initial boot up](./INITIAL-BOOT-UP.md) steps.
2. Make my preferred [system settings changes](./SYSTEM-SETTINGS.md).
3. Open up `Terminal` and run:

   ```shell
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/sprak3000/setup-my-mac/refs/heads/master/setup-my-mac.sh)" setup-my-mac --ui
   ```

   [Alternate ways](#running-setup) to run setup exist.
4. Review the summary at the end of the run and the full log in `~/Library/Logs/setup-my-mac/` for any warnings or
   failures.

## Running setup

### UI mode

Provides graphical menus and spinners via [gum](https://github.com/charmbracelet/gum). If gum isn't installed, the
script installs it and removes it at the end.

```shell
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/sprak3000/setup-my-mac/refs/heads/master/setup-my-mac.sh)" setup-my-mac --ui
```

### Plain mode

Uses plain text prompts and installs nothing extra.

```shell
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/sprak3000/setup-my-mac/refs/heads/master/setup-my-mac.sh)" setup-my-mac --plain
```

### Ask each time

Asks which mode to use when the script starts.

```shell
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/sprak3000/setup-my-mac/refs/heads/master/setup-my-mac.sh)"
```
