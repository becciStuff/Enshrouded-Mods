# Kiln Updater — Development Process and Task Plan

**This is the single authoritative development document for the Kiln Updater.**

It defines both:
1. The mandatory process we follow for every change.
2. The agreed work required to complete the Updater MVP.

Do not create or maintain separate process, status, or MVP-roadmap documents. Update this document when a task is completed or the agreed scope changes.

---

# Part 1 — Mandatory Development Process

These rules apply to every development session and every code change.

## 1. Scope is controlled by the MVP task list

- Work only on tasks listed in Part 2.
- The current task must be agreed before editing begins.
- Do not introduce new architecture, modules, test infrastructure, documentation, features, or refactoring unless required by the current task.
- If a genuine blocker or necessary additional task is discovered, explain the concrete reason and impact, then ask Becci before expanding scope.
- The test harness exists to support delivery of the updater. It is not a separate product or an objective to maximise test counts.

## 2. Establish the actual repository state

Before proposing or making a change:

1. Confirm the current branch and working-tree state.
2. Identify the current commit.
3. Read the relevant production source files from the repository. Do not ask Becci to paste files that can be inspected directly.
4. Read the relevant existing tests and helpers.
5. Check the current task in Part 2 and the latest recorded checkpoint in this document.
6. Do not assume a function, file, script path, command, or implementation exists. Verify it.

When the working tree is clean and no code has changed since the last successful test run, do not rerun tests merely as ceremony.

## 3. Define one bounded task before editing

Before asking Becci to change code, state:

- **Task:** the specific Part 2 item being addressed.
- **Purpose:** the real updater behaviour being delivered or protected.
- **Production files:** exact files and functions involved.
- **Dependencies and risks:** what the change calls or could affect.
- **Tests:** which existing tests cover it and what additional targeted coverage is genuinely needed.
- **Completion criteria:** observable conditions that will make this task done.

Do not combine unrelated tasks. Do not start the next task until the current one is verified and recorded as complete.

## 4. Test real production behaviour

- Tests must execute the real production function or workflow wherever practical.
- Use realistic inputs and verify meaningful outputs.
- Test failure paths and side effects when they are relevant to the behaviour being changed.
- Verify filesystem effects, configuration preservation, backups, and cleanup where applicable.
- Do not create parallel test-only implementations of production logic and mistake them for production confidence.
- Do not add tests merely to increase the test count or test trivial implementation details.
- Reuse the existing Pester harness, fixtures, and helpers.
- Add or change test infrastructure only when the current production task exposes a specific limitation that prevents meaningful verification.
- Never weaken, skip, delete, or rewrite a valid test just to make a suite pass.

## 5. Implement narrowly

- Make the smallest change that completes the agreed task.
- Preserve existing behaviour unless an intentional behaviour change is explicitly agreed.
- Avoid unrelated formatting changes and opportunistic refactoring.
- Do not rename, move, or remove existing functions until their callers and dependencies have been checked.
- Give Becci precise instructions for every manual edit:
  1. Exact repository-relative file path.
  2. Exact function or text to find.
  3. Whether to insert, replace, or remove.
  4. Complete replacement code where appropriate.
  5. Why the change is needed.
  6. Exact verification command and expected result.
- Clearly distinguish instructions for production files from instructions for test files.
- Never ask Becci to repeat work already completed.

## 6. Verify before committing

For each task:

1. Run the targeted test file(s).
2. Run the full regression suite using the verified runner path:
   `.\AutoUpdate\Tests\Run-Tests.ps1 -Suite Regression`
3. Investigate failures against the actual source and test output. Do not guess or immediately propose workarounds.
4. Inspect the complete relevant Git diff, including untracked files.
5. Run `git diff --check`.
6. Confirm only the intended files changed.
7. Check that the implementation and tests meet the task's completion criteria.

If the runner path or invocation is uncertain, inspect the repository and verify it before giving Becci a command. Never invent a script path.

## 7. Commit and record completion

- Only commit after the task's verification succeeds.
- Stage only the intended files.
- Use a commit message describing the completed production task.
- Push to the agreed feature branch.
- Confirm the resulting commit and clean working tree.
- Update the task checkboxes and checkpoint in Part 2 in the same task-completion cycle.
- Do not require a separate status-document update: this is the status record.
- Do not update this document for every incidental command; update it when a task or meaningful checkpoint changes.

## 8. Keep the collaboration focused

- Work in small, explicit steps.
- Do not give fragmented instructions that assume Becci knows which file is meant.
- Do not ask for repository contents that are accessible through the connected repository.
- If the current state is unclear, inspect it before asking Becci to do anything.
- If an earlier instruction was wrong, acknowledge it, re-check the source, and correct it plainly.
- Do not respond to a completed task by automatically inventing another task. Select the next item from Part 2 and explain why it is next.
- The goal is a working, maintainable updater delivered to the agreed MVP scope — not endless process management.

---

# Part 2 — Updater MVP Tasks

## 9. Objective

Safely split `AutoUpdate/Update-Kiln.ps1` into maintainable modules without changing existing updater behaviour.

The deliverable is a working modular Kiln updater. Automated tests provide confidence that the extraction preserves behaviour; they are a supporting mechanism, not the product.

## 10. Verified baseline and completed work

**Branch:** `feature/kiln-updater-refactor`  
**Latest code commit:** `19ffc1f` — Extract GitHub release retrieval; test fixtures corrected  
**Working tree at last user confirmation:** clean before Task 11.2 changes  
**Latest full regression result:** 114 passed, 0 failed, 0 skipped, 0 inconclusive, 0 not run  
**Environment:** Windows PowerShell 5.1; Pester 6.3.0

### Completed module extractions

- [x] Console functions — `KilnConsole.psm1` (commit `b9d3ed3`).
- [x] Local installation and version inspection — `KilnInstallation.psm1` (commit `4907403`).
- [x] Project discovery — `KilnProjects.psm1` (commit `89aba1f`).
- [x] Configuration/project-management helpers:
  - `Get-ConfiguredSearchRoots`
  - `Test-NewProjectPath`
  - `Request-ProjectSearchDirectory`
- [x] Configuration saving — `Save-ProjectSettings`, including atomic replacement and backup behaviour.
- [x] Regression coverage for project path validation, search-directory requests, and configuration saving.
- [x] Test harness with isolated configuration/test environments and external-command isolation.
- [x] Development process and MVP tasks consolidated into this document.

### Existing regression coverage

The previous confirmed complete run contained **110 passing tests**. The latest complete run contains **114 passing tests** after the interactive workflow coverage was added. Preserve all valid coverage; the number of tests is not itself a target.

## 11. Remaining MVP work

Tasks below are ordered by the original MVP work breakdown. Do not skip ahead without a concrete dependency reason.

### 11.1 Complete interactive configuration and project management

- [x] Inspect the remaining interactive configuration/project-management responsibilities in `Update-Kiln.ps1`.
- [x] Identify the cohesive production responsibility and its dependencies.
- [x] Check existing regression coverage before changing code.
- [x] Extract the remaining interactive project-management workflow into `KilnProjectManagement.psm1`, preserving behaviour.
- [x] Add targeted production regression tests for the demonstrated interactive-workflow coverage gaps.
- [x] Run targeted and full regression tests; review and commit.

**Verification:** the four new workflow tests passed, followed by the full regression suite: 114 passed, 0 failed, 0 skipped, 0 inconclusive, 0 not run (Windows PowerShell 5.1 / Pester 6.3.0).

**Scope note:** the read-only `Show-Configuration` overview remains in the entry-point script; it is not part of the interactive project-management workflow extracted by this task.

### 11.2 Extract GitHub release retrieval

- [ ] Inspect the current release retrieval implementation and its callers.
- [ ] Identify external-command/network boundaries and existing coverage.
- [ ] Extract the production responsibility without changing behaviour.
- [ ] Add targeted tests for meaningful success and failure behaviour where needed.
- [ ] Run targeted and full regression tests; review and commit.

### 11.2a Correct release discovery using Kiln channel manifests (immediate priority)

**Agreed 31 December 2026:** correct release discovery now, before component-update extraction. This supersedes the earlier tag-pattern-first proposal. Kiln's launcher documentation and KilnBot identify dedicated channel manifests. Both current public and beta GitHub releases are marked prerelease, so newest publication and GitHub prerelease flags are not reliable public-release selectors.

- [ ] Default to Release: query stable first, use dev when stable is confirmed not published (404). Distinguish network/invalid-response failures from confirmed absence; do not silently switch channels on an inconclusive response.
- [ ] Offer explicit opt-in Beta; retain manual specific-version selection.
- [ ] Use the official manifests as primary version discovery: `https://frostdev.io/kiln/updates/stable/latest.json`, `https://frostdev.io/kiln/updates/dev/latest.json`, `https://frostdev.io/kiln/updates/beta/latest.json`.
- [ ] Use documented same-channel GitHub manifest backups: `https://github.com/Kiln-Team/kiln/releases/latest/download/latest.json`, `https://github.com/Kiln-Team/kiln/releases/download/updates-dev/latest.json`, `https://github.com/Kiln-Team/kiln/releases/download/updates-beta/latest.json`, respectively. Retain configurable tag-pattern fallback only when explicitly selected; never silently select a different channel.
- [ ] Validate manifest contents and channel identity; normalise beta manifest identifiers (e.g. `1.0.1+beta.1`) to download/tag identifiers (`1.0.1-beta.1`). Preserve explicit beta opt-in; never automatically downgrade or switch projects between release and beta.
- [ ] Compare versions numerically, including beta counters; distinguish ordinary updates from explicitly authorised channel switches.
- [ ] Resolve the selected version's actual component assets. Public SDK packages may be attached to GitHub; beta SDK packages use `https://frostdev.io/kiln/downloads/<version>/sdk/feed/index.json`. Verify required packages and CLI availability before mutation. Do not assume future stable releases retain current public asset layouts.
- [ ] Add targeted tests for stable availability, stable 404 with dev fallback, same-channel source failure/fallback, invalid manifests, beta opt-in and identifier conversion, numeric comparison, no silent channel switch, and explicit version selection. Verify read-only behaviour and full regression suite before proceeding to 11.3. Observe safe execution boundaries before mutating tests.

**Evidence:** [Kiln launcher self-update documentation](https://github.com/Kiln-Team/kiln/blob/v1.0.1-beta.1/docs/kiln/launcher/releasing.md#the-self-update) documents channel feeds, GitHub backups, beta identifiers and update/switch rules. KilnBot reports dev `0.2.0-dev.33.44`, beta `1.0.1+beta.1`, stable HTTP 404. Live manifest responses, beta SDK availability and beta CLI distribution still require direct verification. The launcher feeds are documented for its own use, not guaranteed as a third-party API; retain configurable fallback settings. See also [beta SDK documentation](https://github.com/Kiln-Team/kiln/blob/v1.0.1-beta.1/docs/kiln/modding/mdk.md#a-test-builds-sdk).

**Stage 1 complete (31 December 2026):** production manifest discovery `1080d6a`, regression changes `3227980`, checkpoint `b5a2f2f`. Becci verified 12/12 targeted tests and 126/126 full regression tests (18 files, 5.17 seconds, Windows PowerShell 5.1.26100.9711, Pester 6.3.0). Live menu option 1 selected `0.2.0-dev.33.44` from installed `0.2.0-dev.33.42`, displayed the corresponding SDK feed, reported VS Code 0.1.0 already up to date, discovered BecciSigns and reported no changes made. Both stable sources must return 404 before dev fallback; the individual live HTTP responses were not captured. Beta selection, configurable fallback, version comparison and SDK/component distribution verification remain outstanding. Next: Stage 2 channel selection; do not mark 11.2a complete or proceed to 11.3 yet.

**Stage 2 agreed scope (31 December 2026):** implement configurable channel selection and manifest endpoints together.

- [ ] Add optional `releaseDiscovery.channel` with values `release` (default; stable then dev only on confirmed absence), `stable` (production only; report absence without dev fallback), and `beta` (explicit test-build opt-in).
- [ ] Add optional `releaseDiscovery.manifests.<channel>.primary` and `.fallback` for each of stable, dev and beta. Defaults are the six documented endpoints above. Support individual overrides and validate absolute HTTPS URLs; retain manifest identity/version validation for overrides.
- [ ] Preserve existing configuration files without rewriting them merely to apply defaults. Persist explicit channel changes using existing safe configuration-saving mechanisms.
- [ ] Display selected channel in main menu and configuration view; use option 7 for channel management. Keep explicit specific-version checks available.
- [ ] Normalise beta manifest identifiers to tag/download identifiers; handle final release offers on the beta channel according to documented semantics. Prevent unintended channel switches or downgrades.
- [ ] Keep beta installation blocked; installation support is explicitly deferred under section 12. Add targeted regression coverage for configuration defaults, partial overrides, invalid settings, selection and persistence, channel routing and update safeguards; run full suite and live read-only checks.
- [ ] Stage 3: make GitHub repository, NuGet feed and SDK download URL patterns configurable separately from release discovery; verify component availability before mutation.

**Stage 2 implementation checkpoint:** configuration defaults/validation `3c9e433`, channel discovery `28dc5cd`, menu and beta installation block `f82138a`, targeted tests `cd315fe`. Expected targeted 20 and full 134 tests; pending local verification. URL overrides are editable in JSON; menu option 7 selects channel. Numeric comparison, downgrade/channel-switch safeguards, explicit tag-pattern fallback, persistence workflow regression and live checks remain outstanding. Do not attempt installations until safeguards and distribution verification are complete.

**Stage 2 verification (31 December 2026):** repaired source replacement corruption in `7546e7b`; Becci verified 20/20 targeted tests (272 ms) and 134/134 full regression tests (18 files, 4.91 seconds, Windows PowerShell 5.1, Pester 6.3.0). Live option 7 saved channel selection with a configuration backup; main menu reflected selected channel. Option 1 on stable reported no stable manifest; beta selected `1.0.1-beta.1` and corresponding SDK feed URL, extension availability unknown; release selected `0.2.0-dev.33.44`, extension 0.1.0 up to date. Both successful checks reported no changes made. Restart persistence, custom endpoint live verification, numeric comparison, downgrade/channel-switch safeguards and automated persistence workflow coverage remain outstanding. No installation attempted; keep updates untested until safety and distribution work is complete.

**Additional agreed Stage 2 work:** Becci confirmed both release and beta selections persist across updater restarts. Add `-ReleaseChannel` as a temporary override for explicit check/update modes (no configuration write), and `-SetReleaseChannel` as a standalone persistent selection using the existing atomic save/backup mechanism. Reject conflicting modes and invalid channel values; preserve beta installation blocking. Add isolated regression tests before completing remaining safeguards.

**Command-line channel selection completed and verified (31 December 2026):** implementation `c2744a5`, regression tests `8cdbdce`. Becci confirmed 13/13 targeted tests (850 ms) and 141/141 full regression tests (18 files, 4.99 seconds, PowerShell 5.1, Pester 6.3.0). Live `-SetReleaseChannel Release` correctly reported the existing selection; `-CheckOnly -ReleaseChannel Beta` selected `1.0.1-beta.1`; subsequent `-CheckOnly` selected `0.2.0-dev.33.44`. Both checks reported no changes made. Automated persistence and backup preservation passed. Next: numeric version comparison and downgrade/channel-switch safeguards. No installation attempted.

**Numeric comparison implementation checkpoint:** `612cd1b` adds exported `Compare-KilnVersion` to KilnReleases; `b939899` adds 14 targeted cases. Compare numeric base, dev segments and beta counters; final supersedes beta of the same base/build. For equal numeric base, non-dev supersedes dev; longer equal-prefix dev segment sequences sort later (local ordering decisions). Accept CLI/tag prefixes and both beta notations; reject unsupported versions. Pending local verification: 34 targeted and 155 full regression tests expected. Comparison is not yet wired into installation decisions; downgrade/channel-switch safeguards remain next. No installation attempted.

**Numeric comparison verified:** Becci confirmed 34/34 targeted tests (327 ms) and 155/155 full regression tests (18 files, 5.11 seconds, PowerShell 5.1, Pester 6.3.0). Comparison function verified; integration into update decisions and channel-switch safeguards remain outstanding. No installation attempted.

**Transition safety checkpoint:** `e7f2ed9` classifies transitions, `d019769` adds pre-mutation authorisation prompts and operation-only `-AllowDowngrade` / `-AllowChannelSwitch` switches, `eed378f` adds 11 classification tests. Becci verified 45/45 targeted (347 ms) and 166/166 full regression tests (18 files, 5.24 seconds). Intentional downgrades and beta/public switches are supported by explicit consent, subject to distribution support. Actual authorisation/cancellation workflow tests and safe execution boundaries remain outstanding; beta installation remains blocked. No installation attempted.

**Authorisation workflow verification:** Live read-only checks confirmed downgrade warnings for 33.42 to 33.39 and channel-switch warnings for 33.42 to 1.0.1-beta.1 across CLI, templates and BecciSigns. Isolated workflow tests (`ea4b7d9`, mock correction `0119789`) passed 5/5 in 477 ms; full regression passed 171/171 across 19 files in 5.54 seconds on PowerShell 5.1 / Pester 6.3.0. Cancellation and independent permissions verified through the pre-mutation feed boundary. Actual installation and rollback remain untested. Next: explicitly selected configurable tag-pattern fallback, then distribution support.

**Explicit tag discovery verified:** configuration `ffaa39b`, discovery `9f3ab99`, integration `d5c9bdd`, tests `fa6bae2`, PowerShell 5.1 JSON array correction `571c342`. Optional `releaseDiscovery.method` defaults to `manifest`; explicit `tags` uses configurable `tagPatterns.stable`, `.dev`, `.beta`, paginated GitHub releases and numeric ordering, excludes drafts and enforces version-family boundaries independently of regex. Release prefers stable then dev; explicit beta tags select beta builds only (unlike beta manifests which can offer final builds). Becci verified 52/52 targeted tests (404 ms), 178/178 full regression tests (19 files, 5.71 seconds), and live production-module GitHub queries returning release `0.2.0-dev.33.44` and beta `1.0.1-beta.1`. No configuration changes or installations required for the live module checks. Next: Stage 3 distribution settings and component availability verification; beta installation remains blocked.

**Stage 3 checkpoint:** distribution configuration and integration through `302ca47` verified by Becci (57/57 targeted, 183/183 full regression, 5.84 seconds). Live HEAD checks returned HTTP 200 for beta `1.0.1-beta.1` hosted kiln.exe, all four SDK packages and feed, and public `0.2.0-dev.33.44` hosted kiln.exe, templates and feed. Hosted CLI configuration `6c5b14b` and installation changes `3dca8ed` passed 183/183 existing regression tests (19 files, 5.98 seconds). Actual download, executable version, template installation and rollback remain unverified; beta installation remains blocked. Next: controlled public Release installation verification; Beta installation is deferred under section 12. Template recovery remains version-only; cryptographic integrity verification is not implemented.

**Agreed scope adjustment (31 December 2026):** Becci explicitly paused Beta installation work to finish the public Release path and return to the refactoring MVP. Preserve Beta discovery, configuration, check-only support and the existing installation guard. Live temporary downloads of both executables succeeded: public `0.2.0-dev.33.44` reports `kiln 0.2.0-dev.33.44`; Beta `1.0.1-beta.1` reports `kiln 1.0.1`; both exit 0. Exact Beta identity cannot be established from that output alone. Do not weaken version verification or remove the guard.

- [ ] Verify the public Release CLI and template download/install path with controlled execution, observing section 11.4 safety boundaries before any mutating test.
- [ ] Record public Release verification and remaining limitations, then close the Release scope of 11.2a and resume 11.3. Deferred Beta installation is not a prerequisite.

**Live Release verification and agreed stopping point (31 December 2026):** Release discovery selected `0.2.0-dev.33.45`. CLI updated successfully from 33.42; hosted template download and installation succeeded but left duplicate packages and verification stopped the update. Becci verified manual uninstall by package ID removed both versions, then installed 33.45 alone. A subsequent explicit-version update skipped current CLI/templates/extension, restored BecciSigns packages and built net10.0 successfully, with project backup recorded. No game deployment or runtime verification performed.

**Template replacement correction:** `775d66b` downloads and validates target and previous-version recovery packages before uninstalling, refuses multiple detected versions, verifies exactly one installed target version, and retains the previous package for manual recovery. Restore-menu integration and automatic recovery remain incomplete; package identity validation is not cryptographic authenticity verification. Becci verified 183/183 existing regression tests across 19 files in 6.07 seconds on Windows PowerShell 5.1.26100.9711 / Pester 6.3.0 after pulling through `6d17282`. Live verification of the corrected automatic replacement path remains outstanding; the existing suite does not exercise actual template replacement.

**Agreed pause — active (31 December 2026):** regression verification passed; updater development is paused and Becci can return to mod creation. The remaining refactoring tasks, Beta installation and restore-menu template recovery remain incomplete; do not mark the MVP complete. The current development environment is usable.

### 11.3 Extract component and project updates

- [ ] Inspect update orchestration, component updates, project updates, and their dependencies.
- [ ] Separate responsibilities only where the production boundaries are real and useful.
- [ ] Preserve existing update ordering, user prompts, error handling, and behaviour.
- [ ] Add targeted tests for actual regression risks and side effects.
- [ ] Run targeted and full regression tests; review and commit.

### 11.4 Verify safe execution boundaries

- [ ] Before mutating workflow tests are introduced or run, establish exactly which paths and resources production code can modify.
- [ ] Verify that tests cannot affect live Kiln installations, real mod projects, production restore history, or global components.
- [ ] Do not assume that command-discovery mocking or a temporary test directory is a filesystem sandbox.
- [ ] Use isolated fixtures and explicit path redirection; verify the boundaries before running mutating tests.

### 11.5 Extract and verify backup, history, and restoration

- [ ] Inspect current backup, history, and restore implementations and their dependencies.
- [ ] Verify backup creation in an isolated environment.
- [ ] Check compatibility with existing restore manifests and previously created backups.
- [ ] Verify rollback/restoration in an isolated environment.
- [ ] Compare restored files using SHA256 and verify unrelated files are preserved.
- [ ] Test failure handling and cleanup without touching production restore history.
- [ ] Extract the production responsibility without changing behaviour.
- [ ] Run targeted and full regression tests; review and commit.

### 11.6 Review remaining updater responsibilities and finalise MVP

- [ ] Inspect the remaining `Update-Kiln.ps1` responsibilities.
- [ ] Confirm which code appropriately remains in the entry-point script.
- [ ] Confirm module imports, exported functions, dependencies, and execution flow.
- [ ] Verify the modular updater retains the original user-visible behaviour.
- [ ] Run the complete regression suite.
- [ ] Review the final diff and commit the completed MVP.

## 12. Explicitly deferred — not MVP prerequisites

Do not start these unless Becci explicitly changes the MVP scope or a specific task proves they are necessary:

- GitHub Actions integration.
- PowerShell 7 compatibility.
- General-purpose test-framework expansion.
- Additional helper/module extraction that does not support a remaining MVP task.
- Coverage percentage targets, performance testing, and broad exhaustive edge-case campaigns.
- Live download integration tests.
- Unrelated updater features or defects.

These may be worthwhile later. They must not delay completion of the agreed MVP.

### Agreed follow-up — Beta installation (incomplete, deferred)

- [ ] Establish whether Kiln provides an official receipt, manifest or checksum for identifying exact installed standalone Beta builds.
- [ ] If necessary, design hash-bound distribution-version metadata and include it in backup/restoration; do not assume the reported base version uniquely identifies a Beta.
- [ ] Verify Beta CLI and template installation, exact version identification, subsequent update decisions, intentional channel switches and recovery.
- [ ] Remove the Beta installation guard only after these requirements are satisfied.

Existing Beta discovery and read-only checks remain supported. Hosted Beta endpoints and temporary executable execution were verified, but installation was not. This follow-up must not delay public Release verification or the remaining refactoring MVP.

### Agreed follow-up — VS Code extension update detection

Becci approved this behaviour change on 31 December 2026. Keep it separate from the current behaviour-preserving extraction; implement after the refactoring MVP unless explicitly agreed otherwise.

- [ ] Retain installed extension detection using `code --list-extensions --show-versions` and the extension ID `kiln.kiln-vscode`.
- [ ] Verify Kiln's extension distribution and compatibility requirements before choosing an independent release lookup strategy.
- [ ] Check for the latest compatible extension independently of the selected Kiln release where supported; do not assume that every release includes a VSIX.
- [ ] Distinguish an absent VSIX in the selected release, no newer compatible extension found, and an unsuccessful or inconclusive lookup.
- [ ] Update only when necessary; do not reinstall an identical version during a normal update. Preserve explicit recovery behaviour.
- [ ] Keep extension updates optional; a missing extension asset must not block otherwise valid CLI, SDK or template updates.
- [ ] Add targeted regression coverage for these behaviours and verify the read-only check before testing any installation changes.

**Evidence:** the installed extension is `0.1.0`; release `v0.2.0-dev.33.44` contains `kiln-vscode-0.1.0.vsix`, while `v1.0.1-beta.1` has no matching VSIX asset. The current lookup searches only the selected release, producing `Available: Unknown` for that beta. Independent compatibility and distribution rules still require verification.

## 13. Scope-change rule

A proposed addition to the task list must include:
1. The concrete production behaviour or risk that requires it.
2. Why the existing implementation/tests are insufficient.
3. Why it must be addressed before the MVP can be completed.
4. The smallest possible change.

Becci must explicitly agree before it becomes a task. Otherwise, record it as deferred only if useful, and return to the current MVP task.

---

# 14. Current checkpoint — what happens next

**Current code checkpoint:** `c955ab7` — release retrieval JSON parsing updated for multiline CLI output; targeted regression verification pending  
**Current regression baseline:** 114 passed, 0 failed, 0 skipped, 0 inconclusive, 0 not run (Windows PowerShell 5.1 / Pester 6.3.0)  
**Completed task:** 11.1 — interactive project-management workflow extracted and verified.  
**Next task:** 11.2 — extract GitHub release retrieval.

### Next action

Pull commit `c955ab7` on `feature/kiln-updater-refactor`. Run the targeted `KilnReleases.Tests.ps1` file, then the full regression suite. If both pass, run the updater in check-only mode to verify live release and VS Code asset retrieval, then record Task 11.2 as complete. Do not begin Task 11.2a until Task 11.2 is verified and recorded as complete. Complete Task 11.2a before beginning Task 11.3.

**Do not restart the test-harness project, create more planning documents, or begin unrelated refactoring.**
