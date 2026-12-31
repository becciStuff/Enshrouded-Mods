# Kiln Development Updater - Test Harness

## Purpose

Provide automated regression testing for the Kiln Development Updater, protecting existing functionality during development, maintenance and architectural restructuring.

The test harness is an independently maintained software component, not a collection of disposable development scripts.

## Environment

*   Primary runtime: Windows PowerShell 5.1.
*   Secondary runtime: PowerShell 7 (future compatibility testing).
*   Testing framework: Pester 6.3.0.
*   Initial updater baseline: 0.4.4.
*   Future continuous integration: GitHub Actions.

The Pester version is explicitly pinned to ensure reproducible test execution.

## Running tests

From the repository root:

```
.\AutoUpdate\Tests\Run-Tests.ps1
```

Explicitly run regression tests:

```
.\AutoUpdate\Tests\Run-Tests.ps1 -Suite Regression
```

Explicitly run integration tests:

```
.\AutoUpdate\Tests\Run-Tests.ps1 -Suite Integration
```

Integration tests are not included in the default test run.

Successful test execution returns exit code 0. Failed test execution returns exit code 1. Missing or empty test suites produce a terminating error.

## Directory structure

```
Tests/
    Run-Tests.ps1
    README.md
    Regression/
        Version.Tests.ps1
        Configuration.Tests.ps1
        ConfigurationDisplay.Tests.ps1
        ConfigurationDefaults.Tests.ps1
        ConfigurationOverrides.Tests.ps1
        RegisteredProjects.Tests.ps1
        Harness/
            CommandIsolation.Tests.ps1
            TestEnvironment.Tests.ps1
            TestFixtures.Tests.ps1
    Integration/
    Helpers/
        TestEnvironment.psm1
        TestFixtures.psm1
    Fixtures/
        Configurations/
            Valid.json
        RestoreManifests/
        Projects/
```

Additional files will be introduced as required.

Empty directories are not tracked by Git until they contain files.

## Architectural principles

### Separation of responsibilities

*   The test runner coordinates test execution only.
*   Regression suites contain tests for specific areas of updater functionality.
*   Harness tests verify the testing infrastructure itself.
*   Integration suites contain explicitly enabled live dependency tests.
*   Helpers provide reusable supporting functionality.
*   Fixtures contain static, non-production test data.

### Avoid monolithic files

Test suites and supporting modules must remain focused on individual responsibilities.

Suggested file-size review thresholds:

| Component | Review threshold |
| --- | --- |
| Test runner | 100 lines |
| Helper module | 200 lines |
| Individual test suite | 250 lines |

These are review thresholds, not mandatory limits. Files should be split according to responsibility and maintainability, rather than line count alone.

Avoid unnecessary abstractions and premature creation of supporting modules.

### Test independence

*   Tests must not depend on execution order.
*   Tests must not depend on another test succeeding.
*   Each test must establish its required state.
*   Shared setup and cleanup should use appropriate Pester lifecycle hooks.
*   Temporary resources must be cleaned up safely.

### Handling test failures

*   Never disable or remove a test simply because it fails.
*   Investigate whether the defect is in the updater or the test harness.
*   Never weaken assertions merely to achieve a passing result.
*   Strengthen assertions when they fail to detect incorrect behaviour.
*   Rerun the complete regression suite following a correction.
*   Document any intentional changes to expected behaviour.

## Mandatory safety requirements

Automated regression tests must never modify:

*   The live Kiln installation.
*   Real mod projects.
*   Production configuration files.
*   Production backup directories.
*   Production restore history.
*   Globally installed CLI tools.
*   Installed .NET templates.
*   Installed VS Code extensions.

Regression tests must use isolated temporary environments and explicitly supplied test configuration files.

External dependencies must be simulated where appropriate. Real filesystem operations should be used when testing file manipulation, backups and restoration.

Rollback verification must compare SHA256 hashes against independently established expected values.

Real downloads and builds belong in explicitly selected integration tests.

The test runner is not a security sandbox. Individual tests and supporting environment helpers are responsible for enforcing isolation.

### Current isolation implementation

*   Pester TestDrive provides temporary filesystem locations.
*   Each test environment receives a unique directory.
*   Configuration fixtures are copied into individual test environments.
*   Baseline fixtures contain no production paths.
*   Update components and automatic project discovery are disabled in the baseline fixture.
*   Pester mocks simulate unavailable external development tools during configuration display tests.
*   Command discovery interception has been verified across invoked script boundaries.
*   Unrelated named PowerShell command lookups remain available.

### Current safety limitations

*   Command discovery mocking does not prevent direct executable invocation.
*   Disabling update components does not prevent local installation probes.
*   The environment helper is not a security sandbox.
*   Protection against unexpected external paths and filesystem junctions has not been established.
*   Update and rollback operations must not be tested until their required isolation safeguards have been established.

## Initial regression testing milestones

### Completed

* Verify Pester execution under Windows PowerShell 5.1.
* Verify updater version output.
* Verify version output without a configuration file.
* Verify version output does not create a configuration file.
* Establish modular directory structure.
* Establish reusable test runner.
* Establish reusable isolated test environment.
* Verify isolated configuration fixtures.
* Verify fixture integrity using SHA256.
* Verify configuration validation and rejection.
* Verify external command discovery mocking.
* Verify mocking across script boundaries.
* Verify configuration loading.
* Verify relative configuration path resolution.
* Verify read-only configuration file integrity.
* Verify explicit directory overrides.
* Verify registered project configuration.
* Verify backwards-compatible configuration defaults.

### Outstanding

* Establish direct executable invocation protection.
* Verify existing restore manifest compatibility.
* Verify project rollback.
* Verify exact SHA256 hashes following restoration.
* Verify runner failure handling.
* Verify compatibility under PowerShell 7.
* Integrate automated testing into GitHub Actions.

## Development workflow

1.  Inspect the existing updater implementation.
2.  Establish the expected behaviour.
3.  Define appropriate isolated test fixtures.
4.  Implement focused regression tests.
5.  Execute and verify the tests.
6.  Investigate failures before changing production code.
7.  Commit verified changes in small, coherent increments.

Existing updater behaviour must be preserved during test harness development.

Architectural restructuring of the updater must not begin until the initial regression testing milestones provide sufficient protection.

## Baseline verification

Initial successful regression test run:

*   Updater: 0.4.4.
*   PowerShell: 5.1.26100.9711.
*   Pester: 6.3.0.
*   Tests passed: 3.
*   Tests failed: 0.
*   Runner exit code: 0.
*   Git checkpoint: 17dae56.

## Latest verified test results

*   Updater: 0.4.4.
*   PowerShell: 5.1.26100.9711.
*   Pester: 6.3.0.
*   Test suites: 9.
*   Tests passed: 75.
*   Tests failed: 0.
*   Tests skipped: 0.
*   Tests inconclusive: 0.
*   Tests not run: 0.
*   Execution time: 2.54 seconds.

| Test suite                | Passing tests |
| ------------------------- | ------------- |
| Updater version           | 3             |
| Configuration validation  | 7             |
| Configuration display     | 6             |
| Configuration overrides   | 12            |
| Registered projects       | 15            |
| Configuration defaults    | 11            |
| Command isolation         | 6             |
| Isolated test environment | 6             |
| Configuration fixtures    | 9             |
| Total                     | 75            |

## Resolved test harness defects

During development, the command isolation tests identified several issues:

*   Pester required an explicit fallback for unmatched mock parameter filters.
*   Forwarding PSBoundParameters did not correctly preserve the requested command name.
*   Explicit null output produced unexpected null entries when invoking a separate script.
*   An initial assertion checked only for non-empty output and failed to detect incorrect command results.

These issues were corrected by:

*   Introducing an explicit fallback mock.
*   Passing the command name explicitly.
*   Returning without emitting a value.
*   Strengthening assertions to verify the expected command and result count.

All previously failing tests subsequently passed. No tests were removed, skipped or weakened.

## Current development status

The modular test harness foundation and planned initial
configuration regression coverage are established.

Configuration coverage includes validation, display, directory
overrides, registered projects and backwards-compatible defaults.

Read-only inspection tests verify configuration, project and
NuGet file integrity using SHA256.

All 75 regression tests pass without failures or skipped tests.

Repeated test setup, configuration serialisation and updater
invocation should be reviewed for reusable helper functionality
before expanding the harness further.

Direct executable invocation protection and filesystem isolation
safeguards remain outstanding.

Restore manifest compatibility, project rollback and exact
restoration integrity remain outstanding.

Runner failure handling, PowerShell 7 compatibility and GitHub
Actions integration remain outstanding.

The production updater has not been modified during test harness
development.