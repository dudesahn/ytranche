# Seed Research

No CVE, GHSA, advisory, issue, release, package-version, or named vulnerability-family seed was supplied in the user request or discovered in the scan setup context.

The repository-wide discovery pass therefore proceeds from the threat model and first-party runtime inventory. The deterministic helper bundled with the Codex Security plugin does not include `.sol` in its source-like extension list in this environment, so the parent agent replaced the initial helper output with a deterministic first-party Solidity inventory from `src/**/*.sol` excluding `src/test/**`, plus `script/Deploy.s.sol`.
