Our development workflow
1. Stage 1 — Establish the baseline
   - Confirm branch and working tree.
   - Identify latest commit.
   - Read relevant production files.
   - Identify existing tests.
   - Record the current passing test count.
2. Stage 2 — Define the change
   - State the behaviour we're changing.
   - Explain why the change is necessary.
   - Identify affected functions and dependencies.
   - Identify regression risks.
   - Agree on scope before editing.
3. Stage 3 — Test design
   - Tests must exercise production code.
   - Test realistic inputs and outcomes.
   - Test failure conditions.
   - Test side effects, including filesystem changes.
   - Avoid testing trivial implementation details.
4. Stage 4 — Implementation
   - Make the smallest necessary change.
   - No unrelated refactoring.
   - Preserve existing behaviour unless explicitly changing it.
5. Stage 5 — Verification
   - Run targeted tests.
   - Run the complete regression suite.
   - Review test failures rather than suppressing them.
   - Inspect the complete Git diff.
   - Check for accidental changes.
6. Stage 6 — Commit
   - Only commit after verification.
   - Record commit hash.
   - Confirm remote status.
   - Update outstanding work.