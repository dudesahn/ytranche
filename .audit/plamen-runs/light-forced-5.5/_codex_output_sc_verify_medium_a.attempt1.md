H-10: CONFIRMED | [CODE-TRACE] | Withdrawal consumption mutates cooldown shares without a replayable lifecycle event.
H-2: CONFIRMED | [CODE-TRACE] | A rotated tranche-local keeper can revert the shared settle/report loop.
H-3: CONFIRMED | [CODE-TRACE] | Factory deployment defaults are separate from Authorizer role migration.
H-4: CONFIRMED | [CODE-TRACE] | Strategy-local management can replace the shared emergency admin.
H-5: CONFIRMED | [CODE-TRACE] | Pre-settlement deposits price against NAV excluding already-earned Yearn profit.
H-6: CONFIRMED | [CODE-TRACE] | Pending excess is excluded from tranche NAV and caps until report realizes it.
H-7: CONFIRMED | [CODE-TRACE] | Junior exits can occur before the controller applies the junior-first loss waterfall.
H-8: CONFIRMED | [CODE-TRACE] | `maxWithdraw()` uses lenient redeem capacity while standard withdraw defaults to zero loss.
H-9: CONFIRMED | [CODE-TRACE] | `ReserveSwept.amount` emits reserve-vault shares while reserve accounting is asset-denominated.