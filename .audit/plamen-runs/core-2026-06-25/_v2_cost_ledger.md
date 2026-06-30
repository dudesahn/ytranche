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
| recon | 1 | gpt-5.4 | 667 | 1.7845 | 1 | 659559 | 9040 | 0 | 0 | 659559 | ⚠️ | 0% | end |  |
| instantiate | 1 | gpt-5.4 | 122 | 0.5603 | 1 | 186805 | 6221 | 0 | 0 | 186805 |  | 0% | end |  |
| breadth | 1 | gpt-5.4 | 578 | 3.9100 | 1 | 1462703 | 16882 | 0 | 0 | 1462703 | ⚠️ | 0% | end |  |
| inventory_chunk_a | 1 | gpt-5.4 | 173 | 1.0595 | 1 | 372722 | 8515 | 0 | 0 | 372722 | ⚠️ | 0% | end |  |
| invariants | 1 | gpt-5.4 | 272 | 0.9499 | 1 | 293751 | 14371 | 0 | 0 | 293751 | ⚠️ | 0% | end |  |
| depth | 1 | gpt-5.5 | 802 | 11.1128 | 1 | 2105071 | 19580 | 0 | 0 | 2105071 | ⚠️ | 0% | end |  |
| rag_sweep | 1 | gpt-5.4 | 40 | 0.2313 | 1 | 80983 | 1926 | 0 | 0 | 80983 |  | 0% | end |  |
| sc_semantic_dedup | 1 | gpt-5.4 | 222 | 0.7970 | 1 | 248755 | 11677 | 0 | 0 | 248755 | ⚠️ | 0% | end |  |
| chain | 1 | gpt-5.4 | 250 | 1.0139 | 1 | 324818 | 13457 | 0 | 0 | 324818 | ⚠️ | 0% | end |  |
| chain_agent2 | 1 | gpt-5.4 | 180 | 0.6819 | 1 | 215656 | 9516 | 0 | 0 | 215656 | ⚠️ | 0% | end |  |
| sc_verify_crithigh | 1 | gpt-5.4 | 127 | 0.6033 | 1 | 203003 | 6384 | 0 | 0 | 203003 | ⚠️ | 0% | end |  |
| sc_verify_high_b | 1 | gpt-5.4 | 101 | 0.7868 | 1 | 290007 | 4121 | 0 | 0 | 290007 | ⚠️ | 0% | end |  |
| sc_verify_medium_a | 1 | gpt-5.4 | 219 | 2.2156 | 1 | 819773 | 11081 | 0 | 0 | 819773 | ⚠️ | 0% | end |  |
| sc_verify_aggregate | 1 | gpt-5.4-mini | 29 | 0.0437 | 1 | 52958 | 875 | 0 | 0 | 52958 |  | 0% | end |  |
| crossbatch | 1 | gpt-5.4 | 78 | 0.5001 | 1 | 179332 | 3454 | 0 | 0 | 179332 |  | 0% | end |  |
| report_index | 1 | gpt-5.4 | 297 | 1.4448 | 1 | 483928 | 15667 | 0 | 0 | 483928 | ⚠️ | 0% | end |  |
| report_body_writer_critical_high | 1 | gpt-5.4 | 128 | 0.7688 | 1 | 269310 | 6371 | 0 | 0 | 269310 | ⚠️ | 0% | end |  |
| report_body_writer_medium | 1 | gpt-5.4 | 149 | 0.9547 | 1 | 338750 | 7189 | 0 | 0 | 338750 | ⚠️ | 0% | end |  |
| report_body_writer_low_info | 1 | gpt-5.4 | 67 | 0.3965 | 1 | 138967 | 3274 | 0 | 0 | 138967 |  | 0% | end |  |
