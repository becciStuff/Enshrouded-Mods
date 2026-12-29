# Kiln Updater — Development Status

**Branch:** `feature/updater-test-harness`  
**Last confirmed commit:** `cf82564`  
**Status:** Test harness development in progress

## 1. Current objectives

Build a reliable automated test harness for the Kiln Updater, with meaningful regression coverage of production functionality.

The priority is confidence in actual updater behaviour, not simply increasing test counts.

## 2. Existing test coverage

The last confirmed full regression run reported:

- 105 tests passed
- 0 failed
- 0 skipped

Additional configuration-saving tests have subsequently been added.

### Recently extracted production functions

- `Get-ConfiguredSearchRoots`
- `Test-NewProjectPath`
- `Request-ProjectSearchDirectory`
- `Save-ProjectSettings`

These functions are in `KilnProjectManagement.psm1`.

## 3. Latest verification

`Save-ProjectSettings.Tests.ps1`:

- 5 tests passed
- 0 failed

The complete regression suite has not yet been rerun following this addition.

## 4. Outstanding work

1. Verify the actual existing test runner and its invocation.
2. Run the complete regression suite.
3. Review the current uncommitted changes.
4. Commit the configuration-saving extraction and its tests.
5. Continue improving meaningful production regression coverage.
6. Establish GitHub Actions integration for automated regression testing.

## 5. Development safeguards

Follow `DEVELOPMENT-PROTOCOL.md` for all changes.

Never assume:
- A file exists without checking.
- A function is still in its original location.
- A test exercises production functionality without verifying its execution path.
- A successful targeted test means the complete suite passes.

## 6. Important principle

The purpose of this project is to produce a reliable updater.

Test coverage must demonstrate that real functionality works, including failure handling and side effects. Test counts alone are not evidence of quality.