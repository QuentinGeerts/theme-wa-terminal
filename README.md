# Wa — terminal kit 🌸

A calm, minimal Windows terminal setup based on traditional Japanese colors:
sumi-ink backgrounds, washi-paper text, cherry-blossom accents. One script sets it all up on a new PC.

![Windows Terminal with the Wa color scheme: greeting, two-line prompt with Git status, colored ls and git output](images/terminal.png)

The matching VS Code theme (*Wa Dark* / *Wa Light*) has its own repository:
[theme-wa-vscode](https://github.com/QuentinGeerts/theme-wa-vscode).

| Part | What you get |
|---|---|
| **Fonts** | IBM Plex Mono (main) and JetBrains Mono (fallback for the prompt symbols) |
| **Windows Terminal** | *Wa* color scheme and window theme, PowerShell 7 profile (font, acrylic, 🌸 icon) |
| **PowerShell** | Two-line prompt with Git status and command duration, greeting with weather, colored `ls` (messages in French), suggestion list under the line, Tab completion for the `claude` command (Claude Code) |
| **VS Code** | Settings (clean JetBrains-like layout, terminal font) and extensions; the theme itself comes from [theme-wa-vscode](https://github.com/QuentinGeerts/theme-wa-vscode) |

## Palette

| Name | Hex | Meaning | Used for |
|---|---|---|---|
| Sakura | `#F596AA` | cherry blossom | accent, path, prompt, cursor |
| Shu | `#EB6E4B` | torii vermilion | errors, keywords, admin |
| Kin | `#E6B422` | gold | changes, command duration |
| Matcha | `#9CBB5C` | matcha tea | success, strings, executables |
| Asagi | `#48A6B8` | pale blue-green | folders, Git sync |
| Fuji | `#A59ACA` | wisteria | Git branch, types, links |
| Yamabuki | `#F8B500` | kerria yellow | host name |
| Kinari | `#E8DCC6` | washi paper | main text |
| Nibi | `#828282` | faded ink | frame, muted text, comments |
| Sumi | `#1C1B22` | sumi ink | terminal background |

The colors are defined in two places, kept by hand in step with each other:
the `$__Wa` table at the top of `powershell\Microsoft.PowerShell_profile.ps1` (prompt, `ls`, syntax highlighting)
and `windows-terminal\wa.json` (the 16 ANSI colors, background and cursor).
They match the VS Code theme, which keeps its own copy.

## Requirements

- Windows 10 or 11
- [PowerShell 7.2+](https://aka.ms/powershell): `winget install Microsoft.PowerShell`
- Windows Terminal (built into Windows 11): open it once, then close it, so it creates its settings file
- Git, to clone the kit: `winget install Git.Git`
- Optional: [VS Code](https://code.visualstudio.com) for its settings and extensions

## Installation

```powershell
git clone https://github.com/QuentinGeerts/theme-wa-terminal.git
cd theme-wa-terminal
pwsh -ExecutionPolicy Bypass -File .\install.ps1
```

Then **fully close Windows Terminal (and VS Code) and reopen them**: newly installed fonts only show up after a real restart.

Everything is installed for the current user, no administrator rights needed. Every file that gets replaced is backed up next to it first (`….backup-<date>`).

The VS Code settings select the *Wa Dark* theme: install it from [theme-wa-vscode](https://github.com/QuentinGeerts/theme-wa-vscode).

### If VS Code Settings Sync is on

Settings Sync already brings your VS Code settings and Marketplace extensions. Run:

```powershell
pwsh -ExecutionPolicy Bypass -File .\install.ps1 -WithSync
```

VS Code is then left to Settings Sync; fonts, Windows Terminal and the PowerShell profile are installed as usual.

### Options

| Option | Effect |
|---|---|
| `-WithSync` | VS Code: leave settings and extensions to Settings Sync |
| `-SkipFonts` | do not install the fonts |
| `-SkipVSCode` | leave VS Code alone |
| `-SkipExtensions` | copy the VS Code settings but do not install the extensions |
| `-SkipTerminal` | leave Windows Terminal alone |
| `-SkipProfile` | do not copy the PowerShell profile, its modules nor CompletionPredictor |

### What the installer does

1. **Fonts**: copies the `.ttf` files to `%LOCALAPPDATA%\Microsoft\Windows\Fonts` and registers them for the current user.
2. **VS Code**: installs the extensions listed in `vscode\extensions.txt`, then copies `vscode\settings.json`.
3. **Windows Terminal**: adds (or replaces) the *Wa* color scheme and window theme, applies the profile settings from `windows-terminal\wa.json` to the PowerShell 7 profile and makes it the default. The rest of your Terminal configuration is kept.
4. **PowerShell**: copies the profile to `$PROFILE` and the modules of `powershell\Modules\` next to it (`Documents\PowerShell\Modules`), then installs [CompletionPredictor](https://github.com/PowerShell/CompletionPredictor) from the PowerShell Gallery if it is missing.

### Completion for `claude`

When [Claude Code](https://code.claude.com/docs) is installed, the `ClaudeCompletion` module completes the `claude` command, with Tab and in the suggestion list under the line (CompletionPredictor):

| You type | You get |
|---|---|
| `claude plugin <Tab>` | subcommands, with their description |
| `claude plugin update <Tab>` | installed plugins (`name@marketplace`) |
| `claude plugin install form` | plugins offered by the known marketplaces |
| `claude plugin update -<Tab>` | options not typed yet |
| `claude plugin marketplace update <Tab>` | known marketplaces |

Subcommands and options are read from `claude … --help` and cached in `%LOCALAPPDATA%\ClaudeCompletion` until Claude Code is updated, so they follow the installed version. The suggestion list shows them once the next word is started (`claude plugin up`), not right after a space.

## Updating the kit

After changing something on your main PC (Terminal, VS Code settings, PowerShell profile):

1. **Make the change** on your PC as usual.
2. **Pull your current configuration into the kit:**

   ```powershell
   pwsh -File .\update-kit.ps1
   ```

   It copies your VS Code settings and extension list, Windows Terminal scheme/theme/profile, PowerShell profile and its modules into the kit, then shows what changed.
3. **Commit and push**, then on the other PC:

   ```powershell
   git pull
   pwsh -ExecutionPolicy Bypass -File .\install.ps1 -WithSync
   ```

Fonts are not picked up by `update-kit.ps1`: to change them, replace the files in `fonts\` and the font names in the settings.

## Layout

```
theme-wa-terminal/
├── install.ps1              installer
├── update-kit.ps1           pulls this PC's configuration into the kit
├── fonts/                   IBM Plex Mono and JetBrains Mono, with their licenses
├── images/                  README screenshots
├── windows-terminal/wa.json Windows Terminal color scheme, window theme and profile settings
├── powershell/              PowerShell profile
│   └── Modules/             modules loaded by the profile (ClaudeCompletion)
└── vscode/
    ├── settings.json        VS Code settings
    └── extensions.txt       extensions to install (one per line)
```

## License

[MIT](LICENSE).
[IBM Plex Mono](https://github.com/IBM/plex) and [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) are distributed under the SIL Open Font License 1.1; their licenses are in `fonts\`.
Colors are named after traditional Japanese colors (*nihon no dentō-shoku*).
