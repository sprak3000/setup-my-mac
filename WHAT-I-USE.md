# What I use

### Computer name

This group asks for a name and sets it as the computer name. The network name uses the same name with dashes in place
of spaces.

### Dock

This group removes the Apple apps I don't use from the Dock, sets the icon size to 46, and turns off suggested and
recent apps.

|                        Name                       | Description                                             | Installation |
|:-------------------------------------------------:|---------------------------------------------------------|:------------:|
| [dockutil](https://github.com/kcrawford/dockutil) | Removes apps from the Dock; uninstalled after the group |   Homebrew   |

### Finder

This group hides hard disks, external disks, CDs, and connected servers on the desktop.

### Date & time

This group turns on 24-hour time and sets the date format to `YYYY/M/D`.

### Desktop & windows

This group hides widgets on the desktop and turns off tiling by dragging windows to the screen edges or the menu bar.

### zsh configuration

`.zprofile` and `.zshrc` contain my customized settings for the default macOS shell.

### Fonts

|                         Name                         | Description              |  Installation |
|:----------------------------------------------------:|--------------------------|:-------------:|
| [JetBrains Mono](https://www.jetbrains.com/lp/mono/) | Programmer friendly font | Homebrew Cask |

### Setup Pictures directories

This group creates the `avatar`, `wallpaper`, and `meeting-backgrounds` directories in `~/Pictures`. I keep those
images in cloud storage, and these directories give them a consistent place on each Mac.

### Security essentials

|                        Name                        | Description                                                  |  Installation |
|:--------------------------------------------------:|--------------------------------------------------------------|:-------------:|
| [VeraCrypt](https://www.veracrypt.fr/en/Home.html) | Disk encryption software                                     | Homebrew Cask |
|         [FUSE-T](https://www.fuse-t.org/)          | Allows VeraCrypt to mount volumes without a kernel extension | Homebrew Cask |

### Menu bar essentials

|                             Name                            | Description                                         |  Installation |
|:-----------------------------------------------------------:|-----------------------------------------------------|:-------------:|
|         [Jumpcut](https://github.com/snark/jumpcut)         | Clipboard manager                                   | Homebrew Cask |
| [Caffeine](https://intelliscapesolutions.com/apps/caffeine) | Prevents your Mac from automatically going to sleep | Homebrew Cask |
|              [f.lux](https://justgetflux.com/)              | Adjust the screen colors based on time of day       | Homebrew Cask |
|                 [xbar](https://xbarapp.com/)                | Put the output of a script into your menu bar       | Homebrew Cask |
|  [Vorssaint](https://github.com/vorssaint/vorssaint-utils)  | Free and open-source macOS menu bar toolkit         | Homebrew Cask |

### Hammerspoon

|                                   Name                                   | Description                                   |          Installation         |
|:------------------------------------------------------------------------:|-----------------------------------------------|:-----------------------------:|
|               [Hammerspoon](https://www.hammerspoon.org/)                | LUA based automation tool                     |         Homebrew Cask         |
| [ArrangeDesktop](https://www.hammerspoon.org/Spoons/ArrangeDesktop.html) | Spoon for saving and restoring window layouts | Hammerspoon Spoons repository |

### CLI essentials

|                      Name                     | Description                                                           | Installation |
|:---------------------------------------------:|-----------------------------------------------------------------------|:------------:|
| [autojump](https://github.com/wting/autojump) | Utility for quickly changing to previously visited directories        |   Homebrew   |
|   [yt-dlp](https://github.com/yt-dlp/yt-dlp)  | Utility for downloading videos from YouTube and other streaming sites |   Homebrew   |

### Fish shell

|                            Name                            | Description                                                                            |     Installation     |
|:----------------------------------------------------------:|----------------------------------------------------------------------------------------|:--------------------:|
|            [fish shell](https://fishshell.com/)            | My preferred shell these days                                                          |       Homebrew       |
|   [oh-my-fish](https://github.com/oh-my-fish/oh-my-fish)   | Package manager for fish shell used to install themes and fish shell related utilities | oh-my-fish installer |
| [gitstatus](https://github.com/oh-my-fish/theme-gitstatus) | oh-my-fish theme showing git status in the prompt                                      |      oh-my-fish      |

### iTerm2

|              Name             | Description                                             |  Installation |
|:-----------------------------:|---------------------------------------------------------|:-------------:|
| [iTerm2](https://iterm2.com/) | My preferred replacement for the macOS terminal program | Homebrew Cask |

### Web browsers

|                                      Name                                     | Description                                  |  Installation |
|:-----------------------------------------------------------------------------:|----------------------------------------------|:-------------:|
| [Firefox Developer Edition](https://www.mozilla.org/en-US/firefox/developer/) | Version of Firefox geared towards developers | Homebrew Cask |
|                [Google Chrome](https://www.google.com/chrome/)                | Google's web browser                         | Homebrew Cask |

### Chat clients

|               Name              | Description                 |  Installation |
|:-------------------------------:|-----------------------------|:-------------:|
|   [Slack](https://slack.com/)   | Team communication platform | Homebrew Cask |
| [Discord](https://discord.com/) | Voice, video, and text chat | Homebrew Cask |

### JetBrains IDEs

|                       Name                      | Description                                  |  Installation |
|:-----------------------------------------------:|----------------------------------------------|:-------------:|
| [WebStorm](https://www.jetbrains.com/webstorm/) | JetBrains IDE for JavaScript development     | Homebrew Cask |
| [PhpStorm](https://www.jetbrains.com/phpstorm/) | JetBrains IDE for PHP development            | Homebrew Cask |
|     [GoLand](https://www.jetbrains.com/go/)     | JetBrains IDE for Go development             | Homebrew Cask |
| [DataGrip](https://www.jetbrains.com/datagrip/) | JetBrains IDE for SQL / database development | Homebrew Cask |

### MacVim

|                      Name                      | Description |  Installation |
|:----------------------------------------------:|-------------|:-------------:|
| [MacVim](https://macvim-dev.github.io/macvim/) | Text editor | Homebrew Cask |

### Developer tooling

|                     Name                    | Description                                         | Installation |
|:-------------------------------------------:|-----------------------------------------------------|:------------:|
|         [git](https://git-scm.com/)         | Version control system                              |   Homebrew   |
|        [gh](https://cli.github.com/)        | GitHub command-line tool                            |   Homebrew   |
|      [jq](https://jqlang.github.io/jq/)     | Command-line JSON processor                         |   Homebrew   |
|   [vfox](https://vfox.lhan.me/index.html)   | Version manager for programming languages and tools |   Homebrew   |
|    [tbls](https://github.com/k1LoW/tbls)    | Database documentation tool                         |   Homebrew   |
|       [go-task](https://taskfile.dev/)      | Task runner / build tool                            |   Homebrew   |
| [revive](https://github.com/mgechev/revive) | Go linter                                           |   Homebrew   |

### GitHub setup

I prefer to organize my cloned repositories into `~/github.com`. Setup also configures everything I need for day to
day development -- commit email address, SSH key setup, etc.

### PHP

|             Name            | Description                     |           Installation          |
|:---------------------------:|---------------------------------|:-------------------------------:|
| [PHP](https://www.php.net/) | Latest PHP programming language | Homebrew (shivammathur/php tap) |

### Docker

|                Name               | Description                                          |  Installation |
|:---------------------------------:|------------------------------------------------------|:-------------:|
| [OrbStack](https://orbstack.dev/) | Fast, lightweight Docker and Linux container runtime | Homebrew Cask |

### Gaming

|                                 Name                                 | Description                                                           |  Installation  |
|:--------------------------------------------------------------------:|-----------------------------------------------------------------------|:--------------:|
|         [Rosetta 2](https://support.apple.com/en-us/102527)          | Runs Intel apps on Apple silicon, needed by Battle.net and many games | softwareupdate |
|               [Steam](https://store.steampowered.com/)               | Platform for a variety of games                                       | Homebrew Cask  |
|               [GOG Galaxy](https://www.gog.com/galaxy)               | Platform for older games                                              | Homebrew Cask  |
| [Battle.net](https://www.blizzard.com/en-us/apps/battle.net/desktop) | Blizzard gaming client                                                | Homebrew Cask  |
