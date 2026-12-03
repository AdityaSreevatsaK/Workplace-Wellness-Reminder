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
- `tests/clock_schedule_tests.cpp`: local wall-clock boundaries, pauses, midnight and DST-like backtracking.
- `tests/windows_resource_tests.cpp`: embedded icon/version/manifest resources.
- `tests/test_*.py`: asset and PE fixture integrity.
- `tests/windows/Test-*.ps1`: Windows-only CI installation, rollback, process/resource, message-spoofing and unsigned-package rejection.
- `tools/Measure-Resources.ps1`: optional local sampling helper; Windows CI also runs `tests/windows/Test-Process-CI.ps1`.

The pipelines enforce compiler warnings, Linux/Windows sanitiser checks, MSVC static analysis, CodeQL and PSScriptAnalyzer. Build jobs produce time-limited unsigned artefacts on `master` and a separate provenance attestation. Check both workflows and the **exact** commit before describing verification as complete.

## Working conventions

Keep `README.md` short, link detailed information here, preserve approved icons and do not add unnecessary runtime dependencies. Make changes in cohesive commits. Investigate failures from real job logs, record exact run IDs in [test report](TEST_REPORT.md), and do not mark unresolved IT device/security acceptance completed.

Do not turn unsigned reference scripts into a managed release, bypass system policies, or store signing keys in PR-visible CI.
