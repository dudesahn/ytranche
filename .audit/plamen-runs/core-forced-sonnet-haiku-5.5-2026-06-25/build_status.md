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
Compiling 2 files with Solc 0.8.23
Solc 0.8.23 finished in 2.03s
Compiler run successful!

```

## stderr (tail)
```
... [truncated] ...
Hook.t.sol:4:8
  |
4 | import "forge-std/Test.sol";
  |        ^^^^^^^^^^^^^^^^^^^^
  |
  = help: https://book.getfoundry.sh/reference/forge/forge-lint#unaliased-plain-import

warning[unsafe-typecast]: typecasts that can truncate values should be checked
   --> src/test/utils/Setup.sol:240:30
    |
240 |             uint256 amount = uint256(-_delta);
    |                              ^^^^^^^^^^^^^^^^
    |
    = note: consider disabling this lint if you're certain the cast is safe
            
            // casting to 'uint256' is safe because [explain why]
            // forge-lint: disable-next-line(unsafe-typecast)
            
            
    = help: https://book.getfoundry.sh/reference/forge/forge-lint#unsafe-typecast

note[unaliased-plain-import]: use named imports '{A, B}' or alias 'import ".." as X'
 --> src/test/Fork.t.sol:4:8
  |
4 | import "forge-std/Test.sol";
  |        ^^^^^^^^^^^^^^^^^^^^
  |
  = help: https://book.getfoundry.sh/reference/forge/forge-lint#unaliased-plain-import

note[unaliased-plain-import]: use named imports '{A, B}' or alias 'import ".." as X'
 --> src/test/Tranche.t.sol:4:8
  |
4 | import "forge-std/Test.sol";
  |        ^^^^^^^^^^^^^^^^^^^^
  |
  = help: https://book.getfoundry.sh/reference/forge/forge-lint#unaliased-plain-import

note[mixed-case-function]: function names should use mixedCase
  --> src/interfaces/IHook.sol:30:14
   |
30 |     function post_deposit(address sender, address receiver, uint256 assets, uint256 shares) external;
   |              ^^^^^^^^^^^^ help: consider using: `postDeposit`
   |
   = help: https://book.getfoundry.sh/reference/forge/forge-lint#mixed-case-function

note[mixed-case-function]: function names should use mixedCase
  --> src/interfaces/IHook.sol:31:14
   |
31 |     function post_withdraw(address sender, address receiver, address owner, uint256 assets, uint256 shares) external;
   |              ^^^^^^^^^^^^^ help: consider using: `postWithdraw`
   |
   = help: https://book.getfoundry.sh/reference/forge/forge-lint#mixed-case-function


```
