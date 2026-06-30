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
| recon | 1 | gpt-5.5 | 84 | 2.1225 | 1 | 401330 | 3862 | 0 | 0 | 401330 | ⚠️ | 0% | end |  |
| instantiate | 1 | gpt-5.5 | 100 | 1.0521 | 1 | 181299 | 4852 | 0 | 0 | 181299 |  | 0% | end |  |
| breadth | 1 | gpt-5.5 | 565 | 4.5938 | 1 | 858429 | 10055 | 0 | 0 | 858429 | ⚠️ | 0% | end |  |
| inventory_chunk_a | 1 | gpt-5.5 | 150 | 1.9759 | 1 | 353435 | 6959 | 0 | 0 | 353435 | ⚠️ | 0% | end |  |
| depth | 1 | gpt-5.5 | 449 | 3.9882 | 1 | 735278 | 10394 | 0 | 0 | 735278 | ⚠️ | 0% | end |  |
| sc_semantic_dedup | 1 | gpt-5.5 | 58 | 0.9557 | 1 | 176556 | 2432 | 0 | 0 | 176556 |  | 0% | end |  |
| chain | 1 | gpt-5.5 | 234 | 2.6774 | 1 | 464697 | 11796 | 0 | 0 | 464697 | ⚠️ | 0% | end |  |
| chain_agent2 | 1 | gpt-5.5 | 184 | 1.6764 | 1 | 278483 | 9467 | 0 | 0 | 278483 | ⚠️ | 0% | end |  |
| sc_verify_crithigh | 1 | gpt-5.5 | 85 | 1.4813 | 1 | 273829 | 3739 | 0 | 0 | 273829 | ⚠️ | 0% | end |  |
| sc_verify_medium_a | 1 | gpt-5.5 | 374 | 8.8123 | 1 | 1676905 | 14259 | 0 | 0 | 1676905 | ⚠️ | 0% | end |  |
| sc_verify_aggregate | 1 | gpt-5.5 | 60 | 0.8424 | 1 | 152885 | 2600 | 0 | 0 | 152885 |  | 0% | end |  |
| report_index | 1 | gpt-5.5 | 203 | 2.0693 | 1 | 365653 | 8036 | 0 | 0 | 365653 | ⚠️ | 0% | end |  |
| report_body_writer_critical_high | 1 | gpt-5.5 | 72 | 1.0903 | 1 | 198997 | 3178 | 0 | 0 | 198997 |  | 0% | end |  |
| report_body_writer_medium | 1 | gpt-5.5 | 123 | 1.5736 | 1 | 278790 | 5988 | 0 | 0 | 278790 | ⚠️ | 0% | end |  |
| report_body_writer_low_info | 1 | gpt-5.5 | 82 | 0.8978 | 1 | 156525 | 3840 | 0 | 0 | 156525 |  | 0% | end |  |
