# CI execution time

CI_WINS: 0
Verified savings per run are 0 seconds. Queue time excluded. Static review only. Nix and runner timing data were unavailable in the VM.

- test.yml runs seven Linux implementations and a separate flake and coverage job. PR concurrency cancels superseded runs. Each job has a 30 minute timeout.
- ci-macos.yml runs four implementations weekly or manually, cancels by ref and limits jobs to 60 minutes.
- Both use tagged checkout and Nix installer actions. Neither specifies a persistent runner cache, a serial job cap, Cargo, or a source build of CI tools. Nix can substitute store paths from binary caches. No measured restore or build delta supports another cache.
- Test and example steps share a job's Nix store. The SBCL overlay check verifies both overlay outputs, the app checks the CLI, and coverage requires instrumented recompilation. Removing any of these loses distinct coverage. The duplicate launcher definitions in flake.nix do not establish duplicate execution.

WORKFLOW_ACTIONS_LOCK_NEEDED: no
