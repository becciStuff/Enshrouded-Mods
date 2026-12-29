# Kiln Updater — MVP and Scope Boundary

## Objective

Safely split `AutoUpdate/Update-Kiln.ps1` into maintainable modules without changing existing behaviour. The test harness supports this objective; it is not a separate development project.

## Existing baseline — preserve all work

*   Automated regression runner and isolated test environments.
*   Configuration fixtures and configuration helper.
*   Version, validation, display, defaults, directory override and registered project coverage.
*   External command discovery mocking.
*   First configuration helper migration.
*   83 passing tests across 10 suites; zero failed, skipped, inconclusive or not run (PowerShell 5.1, Pester 6.3.0; 2.65 seconds).

The latest helper work has passed testing but its commit is not yet confirmed. The previous committed checkpoint is `186c985` on `feature/updater-test-harness`.

## MVP 1 — First working extraction (today's target)

- [x] Review the working-tree changes and commit the existing 83-test baseline and configuration helper work.
- [x] Inspect the updater source and identify a self-contained configuration section, checking its dependencies and existing test coverage.
- [x] Extract that section into a separate module without changing behaviour.
- [x] Run the complete regression suite; investigate any failures without weakening or skipping tests.
- [x] Commit and push the first working modular version.

**Definition of done:** A real section of the production updater has been extracted, all 83 existing tests still pass, and the change is committed and pushed. No additional preparation phase is required unless a concrete blocker is identified.

## ## MVP 2 — Complete the updater split

- [ ] **2.1 — Extract the remaining logical sections individually, preserving behaviour.**
    - [x] **2.1.1** — Console functions — `KilnConsole.psm1` (`b9d3ed3`).
    - [x] **2.1.2** — Local installation and version inspection — `KilnInstallation.psm1` (`4907403`).
    - [x] **2.1.3** — Project discovery — `KilnProjects.psm1` (`89aba1f`).
    - [ ] **2.1.4** — Interactive configuration and project management.
    - [ ] **2.1.5** — GitHub release retrieval.
    - [ ] **2.1.6** — Component and project updates.
    - [ ] **2.1.7** — Backup, history and restoration.
    - [ ] **2.1.8** — Review remaining main updater responsibilities.
- [ ] **2.2 — Safe execution boundaries.** Before executing mutating tests, establish and verify safe execution boundaries that protect live Kiln installations, real mod projects, production restore history and global components.
- [ ] **2.3 — Backup and restoration verification.** Before extracting backup/restoration functionality, verify backup creation, compatibility with existing restore manifests and rollback in an isolated environment. Compare restored files using SHA256 and check unrelated files are preserved.
- [ ] **2.4 — Targeted regression coverage.** Add targeted regression coverage alongside each extraction only where a concrete gap exists.
- [ ] **2.5 — Final verification.** Verify the completed modular updater against the original behaviour and commit the result.

### Extraction cycle

1. Identify the section and its dependencies.
2. Check existing coverage.
3. Add a targeted test only if needed to protect behaviour affected by the extraction.
4. Extract without unrelated changes.
5. Run regression tests and investigate failures.
6. Commit the verified change.

## Explicitly deferred — not MVP prerequisites

*   Remaining configuration helper migrations.
*   Additional shared helper modules or general-purpose test framework development.
*   Refactoring existing passing tests for elegance.
*   GitHub Actions integration and PowerShell 7 compatibility.
*   Dedicated runner failure-handling tests, live download integration tests, coverage percentage targets and performance testing.
*   Exhaustive edge-case testing, unrelated defect fixes and new updater features.

Deferred work is not abandoned, but must not delay the MVP.

## Scope control and safety

Before proposing additional work, identify the specific updater behaviour at risk, explain why the current extraction could break it, and establish why existing coverage is insufficient. If the work is not necessary for the current extraction or its safety, defer it. Any expansion of the MVP requires Becci's explicit agreement.

Never skip, remove or weaken a test simply to obtain a passing result. Preserve all existing test work. Do not run mutating tests against live installations, real projects or production restore history. Command discovery mocking alone does not prevent direct executable invocation, and the existing temporary environment helper is not a filesystem sandbox.

The precise first extraction and its dependencies still require source inspection. Do not assume that a particular section is independent until checked.

## Immediate next action

**RUN — PowerShell, from the repository root:**

```
git status --short
git diff --stat
git diff --check
```

Review the results, commit the existing work, then proceed directly to source inspection and the first extraction. The successful baseline need not be rerun before committing if no files have changed since the last test run.

**Measure progress by working updater modules delivered, not by the number of tests or helpers created.**