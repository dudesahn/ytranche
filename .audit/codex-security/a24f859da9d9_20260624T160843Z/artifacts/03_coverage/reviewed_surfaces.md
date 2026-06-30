# Reviewed Surfaces

| Surface | Risk Area | Outcome | Notes |
| --- | --- | --- | --- |
| Registered tranche to controller | Authz/accounting bypass | no_issue_found | Controller asset routing is gated by governance-registered `onlyTranche`; malicious governance registration is trusted-admin scope. |
| Keeper settlement and reserve loss handling | Waterfall accounting | needs_follow_up | `YTRANCHE-001` was rejected as intended retained-excess resurfacing; `YTRANCHE-008` remains deployment-dependent reserve follow-up. |
| External Yearn V3 vault boundary | Vault withdraw/deposit compatibility | no_issue_found | Local withdraw-limit mirroring matched inspected Yearn queue/loss semantics; residual risk is external compatibility. |
| Hook policy | Deposit/withdraw caps and rate buckets | reported | `YTRANCHE-004` and `YTRANCHE-005` became final findings. |
| Locked tranche cooldowns | Withdrawal-delay state machine | reported | `YTRANCHE-006` became a final finding. |
| Authorizer roles | Governance/default-admin handoff | reported | `YTRANCHE-002`, `YTRANCHE-003`, and `YTRANCHE-004` became final findings. |
| Emergency operations | Privileged action abuse | no_issue_found | Emergency entrypoints are role-gated locally and require external Yearn permissions for effect. |
| Permissionless factory and deployment | Initialization and canonicality | reported | `YTRANCHE-007` became a final finding; registry-only canonicality was rejected by governance-gated controller registration. |
| Reserve ERC4626 boundary | Reserve funding/draw/sweep | needs_follow_up | `YTRANCHE-008` remains follow-up until a supported reserve can be shown positive-valued but under-redeemable. |
| Classic web/runtime families | RCE, injection, SSRF, path traversal, parser, and database classes | not_applicable | The first-party runtime is Solidity with no off-chain file, process, network, database, XML, template, or archive sink. |
