# IT and information-security review checklist

**Status: not submitted, not approved.** Public repository holds generic prototype code only. It is not an employer-sponsored distribution channel.

## Intended boundaries

- Windows 11 x64 interactive per-user process; no service.
- No elevation, network services, telemetry, user IDs, location access, activity tracking, cloud storage or employee monitoring.
- Per-user registry keys for simple preferences and sign-in autostart.
- Included PowerShell helpers are not a managed deployment mechanism.
- CI artefacts are unsigned. No binaries should be distributed broadly without IT approval.

## Review gate

1. Check C++ source, build inputs, compiled binary, imports, hashes, runtime dependencies and static CRT patching.
2. Decide code signing, EDR/allowlisting, approved software distribution, managed updates and rollback.
3. Measure on Windows 11: idle CPU, private working set, handles, installed size, start time, battery impact.
4. Validate notification UX, policies, accessibility, quiet-time behaviour, lock/suspend/reconnect and remote sessions.
5. Verify per-user sign-in startup, opt-out, uninstall and support ownership.
6. Establish a voluntary pilot with a clear feedback mechanism and no identifiable employee usage data.
7. Approve only after these checks pass. This prototype makes no claim of enterprise suitability.

## Known limitations

- Legacy Shell_NotifyIconW information balloons may not provide acceptable Windows 11 notifications. A modern notification framework is a measured fallback, not an MVP dependency.
- Scripts do not offer an atomic update or centrally managed rollback.
- OS resource consumption and all device-level behaviour remain unmeasured.
- The repository is public and must never contain employer/client material.

## v0.3 resource identity

The Windows build embeds original icon, product/version metadata and an asInvoker/no-uiAccess manifest. These are application identity details, not security approval, code signing or SmartScreen bypass. Evaluate [IT/security release note](IT_SECURITY_RELEASE_NOTE.md) before any managed pilot.

## v0.3.2 launch and installation clarity

The script optionally displays a local installation confirmation after verifying the copied file and HKCU Run registration. IT automation can pass `-Quiet`. Manual EXE launch does not install the app, and no new background service is added. Only a small controlled pilot after formal IT approval is contemplated.

## Pilot packaging acceptance

GitHub Actions may publish a separate **unsigned** optional pilot package alongside the portable executable. It is not a signed installer, does not grant permission to distribute it to employees, and must never circumvent PowerShell execution policies or SmartScreen. Windows CI may test copy/startup/uninstall using an ephemeral user context; this does not replace enterprise validation. Intune-managed deployment should operate non-interactively: any employee-facing notification or success acknowledgement must follow the organisation's approved software distribution experience rather than a blocking installer dialogue.

## v0.3.3 candidate checks (pending first CI verification)

- Per-user install/upgrade now stages copies, validates the source's product metadata and file hashes, records ownership and attempts rollback if a step fails.
- Uninstallation requires a matching ownership marker and file hash, refuses running binaries and preserves unrelated same-name processes and unknown files. Older pilot installations require explicit IT-managed migration.
- CI adds MSVC static analysis, Clang sanitizer tests, direct network DLL import inspection, invalid source/modified-file/rollback/upgrade checks, user-context detection and a longer process-footprint sample. None represents an endpoint-security audit.
- Optional pilot package includes an unsigned executable, install/uninstall/detect scripts, instructions and BUILD-INFO.txt with version, source commit and SHA-256. This is **not** signed release evidence.
- See [RELEASE_REVIEW.md](RELEASE_REVIEW.md) for authorisation and acceptance gates.

## CI validation result for v0.3.3

[Windows/Linux CI run 46823934667](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46823934667) passed build, CTest, Clang ASan/UBSan, MSVC static analysis, direct PE import check, invalid/unowned/modified installation safeguards, upgrade/rollback, same-named process preservation, registry canary preservation, detection, uninstallation and package upload.

Windows runner probe: 45 samples over 92.5 seconds; private bytes maximum 1.547 MiB, working set maximum 7.945 MiB and sampled CPU 0%. These figures are *not* a day-long Windows 11 laptop or battery test. Real user-session validation, security sign-off and signing remain outstanding.

## Additional candidate safeguards (v0.3.4, pending CI)

- Installer accepts an optional independently sourced expected SHA-256; unsigned package metadata is **not** publisher authentication.
- Installation rejects reparse-point source/destination paths. Uninstallation preserves unknown preferences and refuses marker records with unknown values/subkeys rather than deleting potentially future-owned data.
- Reminder timer failures are detected; tray re-registration is retried after a transient Explorer restart. Validate both cases on a real Windows 11 desktop.
- Win32 executable built with Control Flow Guard, ASLR and DEP options; CI checks PE header flags. Toolchain/action source versions are pinned; PR workflows do not publish downloadable unsigned packages.
- Further details: [SECURITY_AUDIT_2026-12-02.md](SECURITY_AUDIT_2026-12-02.md).

## Independent v0.3.4 assessment and v0.3.5 action

Two release-blocking areas remain: (1) authenticated publisher signing and trusted
distribution; (2) the PowerShell script's same-user filesystem races. The latter
cannot be fixed reliably with further string-based path checks. Use the enterprise
packaging method chosen by IT, keeping the app process non-elevated and offline.

The reference installer now accepts an optional independent signer thumbprint
in addition to SHA-256, but neither mode confers a trusted publisher without
separately authenticated delivery of the scripts. Build provenance attestation
proves its documented source/workflow lineage, **not** software safety or signer
identity.

Verify repository rulesets and actual branch protection with a second reviewer
before enforcing CODEOWNERS. Do not set a mandatory self-approval rule that
prevents legitimate emergency security patches in a solo-maintained repository.
