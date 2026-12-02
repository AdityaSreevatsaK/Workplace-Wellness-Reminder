# Deep Research security findings: remediation and release gates

**Source assessment:** _Security Assessment of Workplace Wellness Reminder v0.3.4_,
provided 2 December 2026. **Assessment baseline:** commit
\`3d0b329b37b24d248dcf0efafdd2d1d5c8b72d3a9ee8a7ffbe821246f10cab98\`.
**Implementation target:** v0.3.5, unsigned engineering candidate.

## Finding dispositions

| Finding | Disposition | Evidence / outstanding risk |
|---|---|---|
| High: unsigned distribution and unauthenticated publisher | **BLOCKED, IT-owned** | Optional installer signer pin and an unsigned-package rejection gate are implemented, but the executable and scripts remain unsigned. IT must provide legitimate Authenticode signing, trusted identity, certificate custody and distribution. No SmartScreen/EDR bypass. |
| Medium: same-user reparse/TOCTOU path races | **Partially mitigated; workplace blocker remains** | PowerShell checks source/destination ancestors and rejects junction inputs; source/destination may still be replaced between operations. Managed package or native handle-based deployment is required for stronger guarantees. |
| Low–medium: predictable named mutex | **Code fixed; dynamic CI test required** | Replaced historical named mutex with a per-user exclusive file lock, automatically released after termination. Same-user processes can still deny availability, not privilege escalation. |
| Low: spoofable WM_COMMAND | **Code fixed; dynamic CI test required** | Menu selections use \`TPM_RETURNCMD\` and direct dispatch; hidden window no longer accepts WM_COMMAND changes/exit. Same-user tray/session/timer message nuisance is not eliminated. |
| Low: unrestrained DLL search | **Code fixed; desktop test required** | Process calls \`SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_SYSTEM32)\` at startup. Import allow-list retained. Dynamic decoy-DLL testing on clean Windows still recommended. |
| Medium: incomplete CI provenance/governance | **Partially implemented** | A separate main-branch-only GitHub build attestation job, pinned actions and CODEOWNERS added. Ruleset enforcement, required independent review, secure release tags, signing workflow and secret policy require repository-owner/IT action. |
| Coverage: no full Win32 dynamic sanitiser and C++/PS SAST | **Automated checks added; first run pending** | CI builds/runs Windows-native AddressSanitizer smoke, CodeQL C++ scanning and pinned PSScriptAnalyzer; verify actual successful jobs and investigate findings. |
| Coverage: missing adversarial VM and network observation | **OPEN** | Real Windows 11 VM tests needed: file races, message fuzzing, DLL decoys, crash consistency, EDR, network trace, battery, lock/sleep and sign-in. |

## Release-blocking acceptance criteria

1. **Source checks**: all Windows, Linux, CodeQL and PowerShell security jobs pass at the reviewed source SHA; triage any high/critical findings.
2. **Publisher identity**: IT signs final EXE *and* any distributed scripts. An independent verifier rejects unsigned, altered and wrong-publisher files. No signing key in ordinary CI or PR workflows.
3. **Traceable provenance**: attestation verifies the exact distributed binary hash against the reviewed repository and protected workflow/commit. The attestation does **not** substitute for Authenticode.
4. **Deployment**: IT selects, packages, tests and approves a trusted Win32/MSI/MSIX/Intune-compatible route. The per-user PowerShell scripts are engineering references, not final release trust boundaries.
5. **Repository controls**: protected master and release tags, enforced review by an actual second reviewer, no unsafe force pushes, protected signing/release environment. CODEOWNERS alone does not enforce reviews.
6. **Clean-room Windows 11 verification**: normal/short reminders, sign-in, lock/sleep/Explorer/RDP, test of malicious local messages and junctions, outbound network trace, acceptable sustained CPU/memory/battery and accessibility.
7. **Independent IT/security review**: actual signed package and endpoint controls approved without bypassing SmartScreen, WDAC, AppLocker or EDR.

## Test evidence policy

The 0.3.4 [baseline CI](https://github.com/AdityaSreevatsaK/Workplace-Wellness-Reminder/actions/runs/46825913578) passed previously.
A successful v0.3.5 workflow is required to assert the **new** code and checks pass.
Tests of a user-session process under hosted Windows CI do not establish behaviour
on a managed employee laptop.

**Disposition:** no organisational or employee deployment authorised.
Zero exploitable vulnerabilities cannot be guaranteed by source audit or CI.
