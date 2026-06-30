# Plamen Efficiency and Stage Timing Comparison

Date: 2026-06-25

Note: this compares three completed runs, not three distinct Plamen modes. The runs are:

- Light with parent sonnet tier forced to `gpt-5.5`
- Normal Core with default mixed routing
- Core with sonnet and haiku tiers forced to `gpt-5.5`

No Thorough run has been completed on this checkout yet.

## Recommendation

Use normal Core as the default serious Plamen run for `ytranche`.

Why:

- It was the cheapest completed run: `$29.8154`.
- It preserved the intended Core methodology instead of collapsing the experiment into pure model forcing.
- It produced the broadest serious-audit body: 5 High, 7 Medium, 2 Low.
- It was essentially the same wall/phase duration as forced Core: 75:01 vs 75:37.
- It avoided the extra cost of forcing every parent phase to `gpt-5.5`.

Use Light when the goal is fastest orientation or a cheap first smell test. It was clearly quickest at 47:03, but it skipped Core-only depth/quality behavior and should not be treated as the best serious audit pass.

Use forced Core only as a model-sensitivity run. It cost the most, took about the same time as normal Core, found a smaller body, and still did not produce executable PoCs. Its value is comparison/variance, not default coverage.

## Headline Efficiency

| Run | Critical | High | Medium | Low | Info | Phase Time | Cost | Best Use |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Light forced 5.5 | 0 | 1 | 9 | 3 | 0 | 47:03 | `$35.8090` | quickest orientation |
| Normal Core | 0 | 5 | 7 | 2 | 0 | 75:01 | `$29.8154` | best default serious audit |
| Forced Core 5.5 | 0 | 2 | 6 | 0 | 0 | 75:37 | `$47.1825` | model-sensitivity comparison |

Efficiency ratios:

- Light was 28:34 faster than forced Core and 27:58 faster than normal Core.
- Normal Core was `$17.3671` cheaper than forced Core.
- Normal Core was `$5.9936` cheaper than Light despite being slower, because normal Core preserved mixed model routing.
- Forced Core was the least efficient default: highest cost with no timing improvement and no executable PoCs.

## Grouped Stage Timings

These timings come from each run's `_v2_cost_ledger.md`. Duplicate attempts are included; for example, forced Core's failed `instantiate` attempt is counted.

| Stage | Light Time | Light Cost | Normal Core Time | Normal Core Cost | Forced Core Time | Forced Core Cost |
|---|---:|---:|---:|---:|---:|---:|
| Recon | 1:24 | `$2.1225` | 11:07 | `$1.7845` | 16:31 | `$4.3598` |
| Planning + Breadth | 11:05 | `$5.6459` | 11:40 | `$4.4703` | 12:04 | `$7.6461` |
| Inventory + Invariants | 2:30 | `$1.9759` | 7:25 | `$2.0094` | 6:35 | `$5.3399` |
| Depth / Niche | 7:29 | `$3.9882` | 13:22 | `$11.1128` | 18:15 | `$14.3660` |
| RAG / Dedup / Chain / Crossbatch | 7:56 | `$5.3095` | 12:50 | `$3.2242` | 11:03 | `$6.2663` |
| Verification | 8:39 | `$11.1360` | 7:56 | `$3.6494` | 5:18 | `$5.1791` |
| Reporting | 8:00 | `$5.6310` | 10:41 | `$3.5648` | 5:51 | `$4.0253` |
| Total | 47:03 | `$35.8090` | 75:01 | `$29.8154` | 75:37 | `$47.1825` |

## Phase Timings: Light Forced 5.5

| Phase | Time | Cost | Model |
|---|---:|---:|---|
| recon | 1:24 | `$2.1225` | gpt-5.5 |
| instantiate | 1:40 | `$1.0521` | gpt-5.5 |
| breadth | 9:25 | `$4.5938` | gpt-5.5 |
| inventory_chunk_a | 2:30 | `$1.9759` | gpt-5.5 |
| depth | 7:29 | `$3.9882` | gpt-5.5 |
| sc_semantic_dedup | 0:58 | `$0.9557` | gpt-5.5 |
| chain | 3:54 | `$2.6774` | gpt-5.5 |
| chain_agent2 | 3:04 | `$1.6764` | gpt-5.5 |
| sc_verify_crithigh | 1:25 | `$1.4813` | gpt-5.5 |
| sc_verify_medium_a | 6:14 | `$8.8123` | gpt-5.5 |
| sc_verify_aggregate | 1:00 | `$0.8424` | gpt-5.5 |
| report_index | 3:23 | `$2.0693` | gpt-5.5 |
| report_body_writer_critical_high | 1:12 | `$1.0903` | gpt-5.5 |
| report_body_writer_medium | 2:03 | `$1.5736` | gpt-5.5 |
| report_body_writer_low_info | 1:22 | `$0.8978` | gpt-5.5 |

## Phase Timings: Normal Core

| Phase | Time | Cost | Model |
|---|---:|---:|---|
| recon | 11:07 | `$1.7845` | gpt-5.4 |
| instantiate | 2:02 | `$0.5603` | gpt-5.4 |
| breadth | 9:38 | `$3.9100` | gpt-5.4 |
| inventory_chunk_a | 2:53 | `$1.0595` | gpt-5.4 |
| invariants | 4:32 | `$0.9499` | gpt-5.4 |
| depth | 13:22 | `$11.1128` | gpt-5.5 |
| rag_sweep | 0:40 | `$0.2313` | gpt-5.4 |
| sc_semantic_dedup | 3:42 | `$0.7970` | gpt-5.4 |
| chain | 4:10 | `$1.0139` | gpt-5.4 |
| chain_agent2 | 3:00 | `$0.6819` | gpt-5.4 |
| sc_verify_crithigh | 2:07 | `$0.6033` | gpt-5.4 |
| sc_verify_high_b | 1:41 | `$0.7868` | gpt-5.4 |
| sc_verify_medium_a | 3:39 | `$2.2156` | gpt-5.4 |
| sc_verify_aggregate | 0:29 | `$0.0437` | gpt-5.4-mini |
| crossbatch | 1:18 | `$0.5001` | gpt-5.4 |
| report_index | 4:57 | `$1.4448` | gpt-5.4 |
| report_body_writer_critical_high | 2:08 | `$0.7688` | gpt-5.4 |
| report_body_writer_medium | 2:29 | `$0.9547` | gpt-5.4 |
| report_body_writer_low_info | 1:07 | `$0.3965` | gpt-5.4 |

## Phase Timings: Forced Core 5.5

| Phase | Time | Cost | Model |
|---|---:|---:|---|
| recon | 16:31 | `$4.3598` | gpt-5.5 |
| instantiate | 2:52 | `$2.2741` | gpt-5.5, includes retry |
| breadth | 9:12 | `$5.3720` | gpt-5.5 |
| inventory_chunk_a | 2:41 | `$2.9041` | gpt-5.5 |
| invariants | 3:54 | `$2.4358` | gpt-5.5 |
| depth | 18:15 | `$14.3660` | gpt-5.5 |
| rag_sweep | 0:54 | `$0.7778` | gpt-5.5 |
| sc_semantic_dedup | 2:37 | `$1.0464` | gpt-5.5 |
| chain | 3:58 | `$2.0749` | gpt-5.5 |
| chain_agent2 | 2:28 | `$1.5242` | gpt-5.5 |
| sc_verify_crithigh | 1:44 | `$1.6454` | gpt-5.5 |
| sc_verify_medium_a | 2:21 | `$2.0978` | gpt-5.5 |
| sc_verify_aggregate | 1:13 | `$1.4359` | gpt-5.5 |
| crossbatch | 1:06 | `$0.8430` | gpt-5.5 |
| report_index | 2:58 | `$1.7625` | gpt-5.5 |
| report_body_writer_critical_high | 1:35 | `$1.4389` | gpt-5.5 |
| report_body_writer_medium | 1:18 | `$0.8239` | gpt-5.5 |

## Best-Run Takeaway

- Quickest: Light forced 5.5.
- Cheapest: Normal Core.
- Best serious audit value: Normal Core.
- Best variance/model-sensitivity data point: Forced Core 5.5.

Normal Core is the best default because it gives the Core methodology at the lowest cost and produced the richest serious-audit report. Light is the right first-pass runner. Forced Core should stay a comparison tool unless there is a specific reason to spend more for all-5.5 routing.
