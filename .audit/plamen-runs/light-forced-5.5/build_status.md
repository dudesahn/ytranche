<!-- plamen-prepass v1: mechanical pre-pass output; safe to overwrite while marker is present -->
# Build Status

**Tool**: evm_forge
**Command**: `forge build --no-auto-detect`
**CWD**: `/Users/dudesahn/Documents/GitHub/codex/review/ytranche`
**Timeout**: 120s
**Exit Code**: 0
**Status**: SUCCESS

## stdout (tail)
```
No files changed, compilation skipped

```

## stderr (tail)
```
... [truncated] ...
nd: uint64(cooldownEnd), windowEnd: uint64(windowEnd), shares: uint128(_shares)});
    |                                                                                                   ^^^^^^^^^^^^^^^^
    |
    = note: consider disabling this lint if you're certain the cast is safe
            
            // casting to 'uint128' is safe because [explain why]
            // forge-lint: disable-next-line(unsafe-typecast)
            
            
    = help: https://book.getfoundry.sh/reference/forge/forge-lint#unsafe-typecast

note[unaliased-plain-import]: use named imports '{A, B}' or alias 'import ".." as X'
 --> script/Deploy.s.sol:4:8
  |
4 | import "forge-std/Script.sol";
  |        ^^^^^^^^^^^^^^^^^^^^^^
  |
  = help: https://book.getfoundry.sh/reference/forge/forge-lint#unaliased-plain-import

warning[unsafe-typecast]: typecasts that can truncate values should be checked
   --> src/LockedTrancheStrategy.sol:209:32
    |
209 |             cooldown.shares -= uint128(_shares);
    |                                ^^^^^^^^^^^^^^^^
    |
    = note: consider disabling this lint if you're certain the cast is safe
            
            // casting to 'uint128' is safe because [explain why]
            // forge-lint: disable-next-line(unsafe-typecast)
            
            
    = help: https://book.getfoundry.sh/reference/forge/forge-lint#unsafe-typecast

note[unaliased-plain-import]: use named imports '{A, B}' or alias 'import ".." as X'
 --> src/test/Hook.t.sol:4:8
  |
4 | import "forge-std/Test.sol";
  |        ^^^^^^^^^^^^^^^^^^^^
  |
  = help: https://book.getfoundry.sh/reference/forge/forge-lint#unaliased-plain-import

note[mixed-case-function]: function names should use mixedCase
  --> src/interfaces/IHook.sol:31:14
   |
31 |     function post_withdraw(address sender, address receiver, address owner, uint256 assets, uint256 shares) external;
   |              ^^^^^^^^^^^^^ help: consider using: `postWithdraw`
   |
   = help: https://book.getfoundry.sh/reference/forge/forge-lint#mixed-case-function


```
