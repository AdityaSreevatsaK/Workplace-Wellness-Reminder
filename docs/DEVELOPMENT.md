# Development and testing

## Prerequisites

Windows build: Visual Studio 2022 C++ toolchain, CMake ≥ 3.20, Python 3 (for **build-time** resource conversion). Linux C++ tests: CMake and a C++17 compiler; optional Clang for sanitisers.

~~~powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
python -m unittest discover -s tests -p 'test_*.py' -v
~~~

Test the actual Windows notifications on an authorised desktop:

~~~powershell
.\build\Release\WorkplaceWellnessReminder.exe --dev-test
~~~

Exit the current tray instance before starting another. Use the two preview options and the sound toggle for immediate UI checks. **No test script belongs in a distributed pilot ZIP.**

## Where tests live

- `tests/scheduler_tests.cpp`: pure monotonic developer scheduler.
- `tests/clock_schedule_tests.cpp`: local wall-clock boundaries, pauses, midnight, DST-like backtracking and large clock rollbacks.
- `tests/windows_resource_tests.cpp`: embedded icon/version/manifest resources.
- `tests/test_*.py`: asset and PE fixture integrity.
- `tests/windows/Test-*.ps1`: Windows-only CI installation, rollback, process/resource, message-spoofing and unsigned-package rejection.
- `tools/Measure-Resources.ps1`: optional local sampling helper; Windows CI also runs `tests/windows/Test-Process-CI.ps1`.

The pipelines enforce compiler warnings, Linux/Windows sanitiser checks, MSVC static analysis, CodeQL and PSScriptAnalyzer. Build jobs produce time-limited unsigned artefacts on `master` and a separate provenance attestation. Check both workflows and the **exact** commit before describing verification as complete.

## Working conventions

Keep `README.md` short, link detailed information here, preserve approved icons and do not add unnecessary runtime dependencies. Make changes in cohesive commits. Investigate failures from real job logs, record exact run IDs in [test report](TEST_REPORT.md), and do not mark unresolved IT device/security acceptance completed.

Do not turn unsigned reference scripts into a managed release, bypass system policies, or store signing keys in PR-visible CI.

## Local core tests (Linux)

~~~bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
python3 -m unittest discover -s tests -p 'test_*.py' -v
~~~

Linux does not build or exercise the Win32 executable. CMake statically links the MSVC runtime in Windows builds; rebuild for runtime security fixes. Python uses standard-library build tooling only. Windows runtime uses native shell/user/registry/session APIs; no separate runtime service or package manager.

## CI and troubleshooting

| Symptom / task | Check |
| --- | --- |
| Missing banner or audio | Exit duplicate instance; use tray previews and `--dev-test`. Check Windows per-app Notifications, sound and DND, active session and paused/enabled settings. Do not override policy. |
| Timing differs from launch | Normal scheduling is local-clock aligned, not a countdown. The 30s/60s developer mode is intentionally different. No catch-up. A clock rollback of 75 minutes or less can delay reminders until local time catches up. |
| Tray icon absent | At sign-in, the app retries for about two minutes, then shows an error and exits. After an Explorer restart, inspect tray registration/recovery and the Windows session; do not kill unrelated processes. |
| Installer refuses source or uninstall | Follow [pilot instructions](../deploy/README-PILOT.md); inspect ownership/hash, links and running instance. Never force-delete unknown files or registry values. |
| Detection reports not detected | Read the reason on standard error. Use the packaged script, which carries its build version, or pass `-ExpectedVersion`. |
| CI failure | Inspect exact SHA, failed step and logs; run matching tests, preserve negative-case and rollback assertions. |
| CI process probe says NOT VERIFIED | The runner had no usable notification area, so nothing was measured. The job still passes; do not count it as evidence. |

| Workflow | Runs on | Notes |
| --- | --- | --- |
| Build and test | Pull requests, pushes to `master`, manual dispatch | Runs on `master` upload two unsigned artefacts for seven days. Only `master` pushes are attested. Pull requests do not publish binaries. |
| Security analysis | As above, plus Wednesdays at 03:23 UTC | CodeQL and PSScriptAnalyzer. Pull requests from forks skip CodeQL and are analysed after merging; those from this repository, including Dependabot's, run it. |

A branch without a pull request starts no run unless one is dispatched manually. A newer run cancels an older one on the same ref, except on `master`. Weekly Dependabot groups action updates; review pins, runner compatibility and CI before merge. No release or live deployment workflow exists. Keep diagnostic evidence and do not publish sensitive device traces.
