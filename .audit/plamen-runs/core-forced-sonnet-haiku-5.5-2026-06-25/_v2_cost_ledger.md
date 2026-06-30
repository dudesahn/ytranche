# Phase Cost Ledger

Cache columns explain where money went:
- InTok = raw input tokens billed at 1x
- OutTok = output tokens billed at 5x (sonnet)
- CacheRd = input tokens served from cache at 0.1x (savings)
- CacheWr = input tokens written to cache at 1.25x (one-time)
- TotalInTok = InTok + CacheRd + CacheWr (Anthropic long-context threshold: 200k)
- LongCtx = ⚠️ when TotalInTok > 200k (long-context pricing tier applies)
- High CacheRd / TotalInTok ratio = good cache reuse

| Phase | Attempt | Model | Dur(s) | Cost(USD) | Turns | InTok | OutTok | CacheRd | CacheWr | TotalInTok | LongCtx | CacheHit% | StopReason | Err |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| recon | 1 | gpt-5.5 | 991 | 4.3598 | 1 | 820675 | 8547 | 0 | 0 | 820675 | ⚠️ | 0% | end |  |
| instantiate | 1 | gpt-5.5 | 92 | 1.2082 | 1 | 215560 | 4345 | 0 | 0 | 215560 | ⚠️ | 0% | end |  |
| instantiate | 2 | gpt-5.5 | 80 | 1.0659 | 1 | 190692 | 3748 | 0 | 0 | 190692 |  | 0% | end |  |
| breadth | 1 | gpt-5.5 | 552 | 5.3720 | 1 | 1004222 | 11696 | 0 | 0 | 1004222 | ⚠️ | 0% | end |  |
| inventory_chunk_a | 1 | gpt-5.5 | 161 | 2.9041 | 1 | 536168 | 7443 | 0 | 0 | 536168 | ⚠️ | 0% | end |  |
| invariants | 1 | gpt-5.5 | 234 | 2.4358 | 1 | 413604 | 12261 | 0 | 0 | 413604 | ⚠️ | 0% | end |  |
| depth | 1 | gpt-5.5 | 1095 | 14.3660 | 1 | 2756397 | 19466 | 0 | 0 | 2756397 | ⚠️ | 0% | end |  |
| rag_sweep | 1 | gpt-5.5 | 54 | 0.7778 | 1 | 140725 | 2473 | 0 | 0 | 140725 |  | 0% | end |  |
| sc_semantic_dedup | 1 | gpt-5.5 | 157 | 1.0464 | 1 | 160167 | 8186 | 0 | 0 | 160167 |  | 0% | end |  |
| chain | 1 | gpt-5.5 | 238 | 2.0749 | 1 | 341593 | 12231 | 0 | 0 | 341593 | ⚠️ | 0% | end |  |
| chain_agent2 | 1 | gpt-5.5 | 148 | 1.5242 | 1 | 260885 | 7327 | 0 | 0 | 260885 | ⚠️ | 0% | end |  |
| sc_verify_crithigh | 1 | gpt-5.5 | 104 | 1.6454 | 1 | 299876 | 4868 | 0 | 0 | 299876 | ⚠️ | 0% | end |  |
| sc_verify_medium_a | 1 | gpt-5.5 | 141 | 2.0978 | 1 | 379539 | 6670 | 0 | 0 | 379539 | ⚠️ | 0% | end |  |
| sc_verify_aggregate | 1 | gpt-5.5 | 73 | 1.4359 | 1 | 270102 | 2845 | 0 | 0 | 270102 | ⚠️ | 0% | end |  |
| crossbatch | 1 | gpt-5.5 | 66 | 0.8430 | 1 | 149985 | 3104 | 0 | 0 | 149985 |  | 0% | end |  |
| report_index | 1 | gpt-5.5 | 178 | 1.7625 | 1 | 297239 | 9211 | 0 | 0 | 297239 | ⚠️ | 0% | end |  |
| report_body_writer_critical_high | 1 | gpt-5.5 | 95 | 1.4389 | 1 | 262306 | 4247 | 0 | 0 | 262306 | ⚠️ | 0% | end |  |
| report_body_writer_medium | 1 | gpt-5.5 | 78 | 0.8239 | 1 | 141281 | 3916 | 0 | 0 | 141281 |  | 0% | end |  |
