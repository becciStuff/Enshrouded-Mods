# WORK IN PROGRESS STILL NOT COMPLETED

# Kiln Development Updater

A PowerShell utility for maintaining a local Enshrouded mod development environment using Kiln. It checks and updates the standalone CLI, .NET project templates, VS Code extension and Kiln SDK references in mod projects.

**Status: Stage 3.1 — development preview, not yet ready for public release.** This README documents the current implementation and the remaining release checklist. It is a community utility, not an official Kiln updater.

## Quick start

### Requirements

*   Windows and PowerShell. Windows Terminal is recommended; PowerShell ISE has exhibited intermittent colour rendering issues.
*   GitHub CLI (`gh`), with access to `Kiln-Team/kiln` releases (authenticate if required).
*   .NET SDK appropriate for your Kiln projects (`dotnet`). The development environment tested uses .NET 10.
*   VS Code command-line tool (`code`) if you want extension updates. The extension update is skipped if this tool is unavailable.
*   Internet access to GitHub and the Kiln NuGet feed, plus write access to your development directories.

Check the tools with `gh --version`, `dotnet --version` and `code --version`.

### PowerShell execution policy

Windows may mark downloaded PowerShell scripts as originating from the internet. If your execution policy is `RemoteSigned`, this may prevent the updater from running because it is not digitally signed.

After reviewing the script and verifying that you trust its source, open PowerShell in the updater directory and run:

```
Unblock-File -LiteralPath .\Update-Kiln.ps1
```

You should then be able to launch the updater:

```
.\Update-Kiln.ps1
```

This removes the download marker from the updater script only. It does not change your system-wide PowerShell execution policy.

Do not disable PowerShell security or change your execution policy to `Unrestricted` simply to run this utility.

If your organisation enforces a signed-script policy, consult your system administrator.

### Suggested directory layout (this is just how I lay out my stuff)

```
Enshrouded Mods/
  AutoUpdate/
    Update-Kiln.ps1
    config.json
    README.md
  Tools/
    Kiln CLI/
      kiln.exe
  MyMod/
    MyMod.csproj
    nuget.config
  .kiln-updater-backups/   (created when needed)
```

This layout is an example, not a requirement. Put the script and configuration together, then adjust the paths to suit your environment. Keep your existing configuration when replacing the script. For a new installation, create `config.json` using the example below.

Open a PowerShell terminal in the `AutoUpdate` directory and run:

```
.\Update-Kiln.ps1
```

Start with option 5 to inspect the configuration, then option 6 to register projects, and option 1 to check for updates before making changes. If execution policy blocks the script, review the script and your organisation's policy before allowing it to run; do not disable execution policy globally.

## Interactive menus

| Key | Action |
| --- | --- |
| 1 | Check for updates without installing anything |
| 2 | Update to the latest release |
| 3 | Update to a specific version |
| 4 | Check a specific version |
| 5 | View configuration and local development tools |
| 6 | Manage mod projects |
| 0 | Exit |

The latest-release selection includes prereleases: the script selects the most recently published matching non-draft release from the latest 30 returned by GitHub CLI. It is not a stable-only selector. Specific versions can be used to target an older release; compatibility is not guaranteed.

### Manage projects (option 6)

Select a project number to inspect or change its enabled state, automatic update policy or project path. Other actions:

| Key | Action |
| --- | --- |
| A | Register an existing Kiln `.csproj` manually |
| R | Remove a project registration after confirmation |
| S | Scan for unregistered projects and review missing registrations |
| P | Add or remove search directories |
| D | Toggle automatic discovery |
| 0 | Return to main menu |

A missing registered project can be retained, removed or pointed at its new location. When registering or relocating a project outside the configured search roots, the updater offers to add its containing directory. This is optional.

Registration and discovery are independent. A registered project can be outside all search directories. Removing a registration does not delete files or search directories. Removing a search directory does not remove registrations or files. A removed project can be rediscovered if it remains inside a scanned directory; disable its registration instead if you want to exclude it from updates.

Automatic discovery recursively searches for `.csproj` files using a supported `Kiln.Sdk/<version>` SDK reference. Common generated, tool and backup directories are excluded, including paths containing `- Copy` or `- Backup`; explicitly registered projects can still be managed there. Missing search roots and missing registered projects are designed to be warned about and skipped during updates (upgrade-path runtime test outstanding).

## Command-line usage

All seven parameters below are present in the Stage 3.1 script. Direct commands bypass the main menu when an operating mode is specified.

```
# Check latest release, without installing updates
.\Update-Kiln.ps1 -CheckOnly

# Update to latest release (confirmation prompts still apply)
.\Update-Kiln.ps1 -Update

# Check a specific version
.\Update-Kiln.ps1 -CheckOnly -Version '0.2.0-dev.33.42'

# Update to a specific version
.\Update-Kiln.ps1 -Update -Version '0.2.0-dev.33.42'

# Inspect local configuration without checking online releases
.\Update-Kiln.ps1 -ViewConfiguration

# Use another configuration file
.\Update-Kiln.ps1 -CheckOnly -ConfigPath 'D:\Mods\test-config.json'

# Override discovery root and CLI location for this invocation
.\Update-Kiln.ps1 -CheckOnly -ModRoot 'D:\Mods' -CliDirectory 'D:\Tools\Kiln CLI'
```

The version above is an example from development testing, not a claim about the latest available release.

| Parameter | Type | Behaviour |
| --- | --- | --- |
| `-CheckOnly` | Switch | Inspect release, installed components and projects; stop before feed validation and installation. |
| `-Update` | Switch | Run the update workflow directly. |
| `-ViewConfiguration` | Switch | Show local configuration and tool versions, then return. |
| `-Version` | String | Target a specific release; optional leading `v` accepted. Use with `-CheckOnly` or `-Update`. On its own it does not select a direct operating mode. |
| `-ConfigPath` | String | Select a configuration file; defaults to `config.json` alongside the script. |
| `-ModRoot` | String | Override the mod root and automatic discovery search roots for this invocation. Explicitly registered projects remain eligible. |
| `-CliDirectory` | String | Override the directory containing `kiln.exe` for this invocation. |

Do not combine `-CheckOnly` and `-Update`. Use `-ViewConfiguration` as a separate mode. Overrides do not themselves rewrite the JSON; explicit menu edits still save to the selected configuration file. Relative command-line override paths resolve from the current working directory; relative paths inside JSON resolve from the configuration file's directory.

**Direct update mode is not unattended mode.** CLI, template and extension changes require confirmation, and projects require confirmation unless their automatic update policy is enabled. There is currently no global `-Force`, `-Yes` or `-NonInteractive` parameter. Do not use this as an unattended scheduled update without further work.

## Configuration file

Example `config.json` (schema version 1):

```
{
  "schemaVersion": 1,
  "paths": {
    "modRoot": "..",
    "cliDirectory": "../Tools/Kiln CLI",
    "backupDirectory": "../.kiln-updater-backups"
  },
  "components": {
    "cli": true,
    "templates": true,
    "vscodeExtension": true
  },
  "projects": {
    "autoDiscover": true,
    "searchDirectories": [
      ".."
    ],
    "registered": []
  }
}
```

Use the menu to register your own projects, or add an entry to the `registered` array:

```
{
  "name": "MyMod",
  "path": "../MyMod/MyMod.csproj",
  "enabled": true,
  "automaticUpdate": false
}
```

| Setting | Purpose |
| --- | --- |
| `schemaVersion` | Configuration format; currently 1. |
| `paths.modRoot` | Default mod root and fallback discovery location. Must exist. |
| `paths.cliDirectory` | Standalone Kiln executable directory. |
| `paths.backupDirectory` | Root for update backups. |
| `components.cli` | Allow CLI updates. |
| `components.templates` | Allow Kiln template updates. |
| `components.vscodeExtension` | Allow VS Code extension updates. |
| `projects.autoDiscover` | Enable automatic project discovery. |
| `projects.searchDirectories` | Discovery roots, relative or absolute. |
| `projects.registered` | Explicit project registrations. |
| `enabled` | Whether the registered project is eligible for updates. |
| `automaticUpdate` | Whether that project can be updated without an individual confirmation. |

Component switches can currently be edited in JSON; the dedicated menu (option 7) is planned. Use JSON booleans, not quoted strings. Absolute Windows paths must escape backslashes in JSON (for example `D:\\Mods`).

The current saver uses two-space indentation, UTF-8 without BOM, round-trip validation and replacement with a backup. Object property order may change after menu edits; canonical ordering is planned before release. Array ordering should be preserved.

## Update behaviour and safety

The updater retrieves release information from `Kiln-Team/kiln` and uses the version-specific feed `https://frostdev.io/kiln/downloads/<version>/sdk/feed/index.json`. Update mode validates the feed before making installation changes.

For supported projects it expects a project-local `nuget.config` containing a package source named `kiln-local` and a `Kiln.*` mapping for that source. Projects with missing or unexpected NuGet configuration are skipped. The updater changes the SDK reference and feed URL, then runs `dotnet restore` and `dotnet build --no-restore`. It does not migrate arbitrary project layouts.

*   Existing CLI and project configuration files are backed up before replacement; update backups use timestamped directories under the configured backup root.
*   Configuration menu saves create a separate `config.json.<guid>.backup` alongside the JSON file.
*   A failed project restore/build restores its original `.csproj` and `nuget.config`; generated build files may need rebuilding. A project failure can stop the remaining update run.
*   CLI replacement includes version verification and rollback handling. Templates and extension installation are not covered by a full transactional rollback.
*   The updater does not deploy mods or launch the game. Test in-game behaviour separately using Kiln Launcher.
*   Keep your own source-control commits and backups. This utility is not a substitute for them.

To recover a configuration backup, exit the updater, retain a copy of the current JSON, and copy the desired `.backup` file over `config.json`. For project recovery, inspect the timestamped backup directory and restore the matching files if needed. There is no dedicated restore menu yet.

## Development status and release checklist

### Stage 3.1 — implemented and tested in the development environment

*   Interactive main menu and direct parameter modes implemented.
*   CLI, template and SDK update workflow previously exercised; current Stage 3.1 same-version update checked successfully.
*   Configuration viewer and local tool health checks.
*   Project registration, discovery controls and search directory management.
*   Missing registration detection and removal.
*   Relocate a registered project and optionally add its external directory; JSON persistence verified.
*   Dedicated project removal and independent search directory removal; final JSON verified.
*   Main menu, project management and search directory visual improvements tested in Terminal.
*   Explicit menu-label foreground colour, improved separators, display-only version formatting and project spacing applied locally.

### Stage 3.1 — remaining work

*   Use the latest locally edited `Update-Kiln.ps1` as the baseline; preserve all manual UI improvements.
*   Redesign configuration viewer with consistent sections, status colours, readable paths and full diagnostic details.
*   Redesign check/update output with component and project summaries, actual updated/skipped/failed counts, and detailed progress when changes occur.
*   Polish individual project submenu: consistent numbered options, Enabled/Disabled terminology, spacing and separators.
*   Review remaining prompts and scan/removal screens for consistent presentation and long-path handling.
*   Standardise JSON property order centrally: `schemaVersion`, `paths`, `components`, `projects`; within projects use `autoDiscover`, `searchDirectories`, `registered`. Preserve unknown properties, array order, two-space indentation, UTF-8, validation and backups. No schema bump needed for ordering alone.
*   Test missing enabled projects and unavailable search directories during an actual update; ensure valid projects continue.
*   Test fresh discovery of an external search directory containing a normally named project (the relocation test used a backup-copy folder, which is excluded by automatic scanning).

### Stage 4 — component configuration

*   Add option 7: Configure update components.
*   Allow CLI, templates and VS Code extension to be toggled independently and saved to existing JSON switches.
*   Verify disabled components are not modified and settings persist across restarts.

### Before first public release

*   Test all direct command examples and menu paths, including alternate config and overrides.
*   Test a real version upgrade and failure/rollback scenarios using disposable projects, including disabled and automatic-update policies.
*   Test clean setup, missing prerequisites, inaccessible feed, invalid paths/config, missing CLI and absent VS Code.
*   Review automatic discovery exclusions and overlapping directories; confirm no duplicate updates.
*   Verify configuration save/backup recovery, canonical ordering and preservation of unknown properties.
*   Test Windows PowerShell and PowerShell 7 in Terminal; document supported versions. ISE colour glitches are not a release blocker if Terminal works.
*   Prepare a clean distribution ZIP with script, generic example configuration and README; remove personal paths and test projects.
*   Decide release versioning, licence and support/issue reporting location; do not imply official Kiln endorsement.
*   Review this README against the final script and update the status before publishing.

## Troubleshooting

*   **Invisible character error at line 1:** an earlier development ZIP contained a duplicate UTF-8 BOM. Use the corrected script; do not change the JSON to fix this.
*   **Colour bleeding in PowerShell ISE:** use Windows Terminal. The same menus rendered correctly there in development testing.
*   **Project not discovered:** check automatic discovery, search roots, exclusion patterns and the SDK reference. Register it explicitly if appropriate.
*   **Project marked missing:** use project management to correct its path, keep it or remove its registration.
*   **Unexpected NuGet configuration:** inspect the project-local `nuget.config`; do not blindly replace other package sources.
*   **Update reports everything current:** no installation is needed. A same-version check is not evidence of a successful actual upgrade.

## Documentation baseline

Parameter names and update behaviour were checked against `KilnUpdater-Stage3.1-ConsoleUI.zip`. Subsequent manual UI edits and successful menu tests are recorded from the development session; the latest locally edited script has not yet been uploaded for a fresh inspection. This document does not claim that every parameter combination or pending release test has been executed.

Save all project files before updating or rolling back. Reload externally modified files in your editor after the operation completes.
