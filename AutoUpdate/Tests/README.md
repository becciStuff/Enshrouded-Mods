# Kiln Development Updater — Test Harness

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
    Integration/
    Helpers/
    Fixtures/
        Configurations/
        RestoreManifests/
        Projects/
```

Additional files will be introduced as required.

## Architectural principles

### Separation of responsibilities

*   The test runner coordinates test execution only.
*   Regression suites contain tests for specific areas of updater functionality.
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

## Initial regression testing milestones

*   Verify Pester execution under Windows PowerShell 5.1.
*   Verify updater version output.
*   Verify version output without a configuration file.
*   Verify version output does not create a configuration file.
*   Establish modular directory structure.
*   Establish reusable test runner.
*   Establish reusable isolated test environment.
*   Verify configuration loading.
*   Verify existing restore manifest compatibility.
*   Verify project rollback.
*   Verify exact SHA256 hashes following restoration.
*   Verify runner failure handling.
*   Verify compatibility under PowerShell 7.
*   Integrate automated testing into GitHub Actions.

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

This establishes the initial working test harness baseline. It does not yet establish coverage of configuration loading, restore manifests or rollback functionality.