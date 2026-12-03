# Security policy

Workplace Wellness Reminder is a **public, unsigned engineering prototype**,
not an employer- or IT-approved product.

## Reporting a potential vulnerability

If this GitHub repository has private vulnerability reporting enabled, use
GitHub's **Report a vulnerability** feature from its Security tab. Otherwise,
contact the repository owner through an existing private, approved channel
rather than posting an exploit or sensitive information in a public issue.
Do not include private employee, customer or endpoint information.

For non-sensitive functional defects, open a normal repository issue.

## Security boundaries

- Do not install on organisation-managed devices without IT approval.
- Do not bypass enterprise application controls, PowerShell policy or SmartScreen.
- The unsigned binary has **no verified publisher identity**.
- The deployment helpers act on the invoking user's HKCU and local profile without elevation. They are reference tools, not a security-hardened enterprise installer.
- Source-code/static analysis and CI provide useful engineering evidence, not
  an independent security assessment.

## Release authenticity

The hosted build is unsigned; its source commit and SHA-256 are helpful traceability
information, not proof of an IT-approved publisher. Do not execute a package
delivered through an untrusted channel. A formal employee pilot must use an
IT-approved, verified signing identity and managed distribution. Provenance
attestations and CODEOWNERS alone do not replace those controls.

Never rely on `.gitignore` alone to prevent secret commits. Review diffs, use GitHub's secret-scanning controls when available, and keep certificate private keys outside source control and ordinary CI.
