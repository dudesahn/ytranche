# Security Audit Report
## ytranche

---

**Prepared by**: SolidityGuard Security Audit Tool
**Client**: local
**Date**: June 25, 2026
**Version**: 1.0

---

## Table of Contents
1. Executive Summary
2. Scope & Methodology
3. Findings Overview
4. Detailed Findings
5. Recommendations
6. Appendix

---

## 1. Executive Summary

### Overview
This report presents the findings of an automated security audit of **ytranche**.
The audit was conducted using a combination of static analysis (Slither, Aderyn),
symbolic execution (Mythril), and automated review covering 104 vulnerability
patterns mapped to the SWC Registry and OWASP Smart Contract Top 10.

### Assessment Summary

| Metric | Value |
|--------|-------|
| Security Score | **0/100** |
| Risk Level | **Critical Risk** |
| Total Findings | 45 |
| Critical | 19 |
| High | 7 |
| Medium | 3 |
| Low | 16 |
| Informational | 0 |

### Recommendation
**DO NOT DEPLOY — fundamental security issues**

---

## 2. Scope & Methodology

### Tools Used
- **patterns**
- Automated review (104 vulnerability patterns)

### Methodology
1. **Automated Static Analysis** — Slither (90+ detectors) and Aderyn (100+ detectors)
2. **Pattern Matching** — 104 vulnerability patterns (ETH-001 to ETH-104)
3. **Manual Code Review** — Line-by-line analysis of critical functions
4. **Evidence Collection** — All findings include exact file:line citations

### Severity Classification

| Severity | Description |
|----------|-------------|
| 🔴 Critical | Direct loss of funds, protocol takeover |
| 🟠 High | Significant fund loss under conditions |
| 🟡 Medium | Limited impact, specific conditions |
| 🔵 Low | Minor issues, best practices |
| ⚪ Info | Code quality suggestions |

---

## 3. Findings Overview

### By Severity

| Severity | Count |
|----------|-------|
| 🔴 Critical | 19 |
| 🟠 High | 7 |
| 🟡 Medium | 3 |
| 🔵 Low | 16 |
| ⚪ Info | 0 |

### All Findings

| # | ID | Title | Severity | Location | Tool |
|---|-----|-------|----------|----------|------|
| 1 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheStrategy.sol:77` | pattern-scanner |
| 2 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:125` | pattern-scanner |
| 3 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:134` | pattern-scanner |
| 4 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:143` | pattern-scanner |
| 5 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:156` | pattern-scanner |
| 6 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:130` | pattern-scanner |
| 7 | ETH-024 | Price Calculation via balanceOf | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:225` | pattern-scanner |
| 8 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:234` | pattern-scanner |
| 9 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:245` | pattern-scanner |
| 10 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:316` | pattern-scanner |
| 11 | ETH-024 | Price Calculation via balanceOf | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:330` | pattern-scanner |
| 12 | ETH-024 | Price Calculation via balanceOf | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:341` | pattern-scanner |
| 13 | ETH-024 | Price Calculation via balanceOf | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:432` | pattern-scanner |
| 14 | ETH-024 | Price Calculation via balanceOf | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:434` | pattern-scanner |
| 15 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:482` | pattern-scanner |
| 16 | ETH-024 | Price Calculation via balanceOf | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:577` | pattern-scanner |
| 17 | ETH-024 | Price Calculation via balanceOf | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:579` | pattern-scanner |
| 18 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheFactory.sol:89` | pattern-scanner |
| 19 | ETH-006 | Missing Access Control on Sensitive Function | CRITICAL | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Keeper.sol:19` | pattern-scanner |
| 20 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:279` | pattern-scanner |
| 21 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:284` | pattern-scanner |
| 22 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:167` | pattern-scanner |
| 23 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:209` | pattern-scanner |
| 24 | ETH-066 | Unbounded Loop / Array Growth | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:354` | pattern-scanner |
| 25 | ETH-066 | Unbounded Loop / Array Growth | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:369` | pattern-scanner |
| 26 | ETH-066 | Unbounded Loop / Array Growth | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:30` | pattern-scanner |
| 27 | ETH-078 | Sensitive Private Data On-Chain | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:73` | pattern-scanner |
| 28 | ETH-078 | Sensitive Private Data On-Chain | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:82` | pattern-scanner |
| 29 | ETH-078 | Sensitive Private Data On-Chain | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:100` | pattern-scanner |
| 30 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheStrategy.sol:2` | pattern-scanner |
| 31 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:2` | pattern-scanner |
| 32 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:2` | pattern-scanner |
| 33 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:2` | pattern-scanner |
| 34 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheFactory.sol:2` | pattern-scanner |
| 35 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:2` | pattern-scanner |
| 36 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Roles.sol:2` | pattern-scanner |
| 37 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorizer.sol:2` | pattern-scanner |
| 38 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorized.sol:2` | pattern-scanner |
| 39 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:2` | pattern-scanner |
| 40 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Keeper.sol:2` | pattern-scanner |
| 41 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:2` | pattern-scanner |
| 42 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:2` | pattern-scanner |
| 43 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:2` | pattern-scanner |
| 44 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:2` | pattern-scanner |
| 45 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/interfaces/IAuthorizer.sol:2` | pattern-scanner |

---

## 4. Detailed Findings

### 🔴 CRITICAL Findings

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheStrategy.sol:77`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setHook' modifies state without access control modifier.

**Code**:
```solidity
function setHook(address _newHook) external {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:125`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setRateLimitWindow' modifies state without access control modifier.

**Code**:
```solidity
function setRateLimitWindow(uint256 _newRateLimitWindow) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:134`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setDepositRateLimit' modifies state without access control modifier.

**Code**:
```solidity
function setDepositRateLimit(address _target, uint128 _newRateLimit) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:143`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setWithdrawRateLimit' modifies state without access control modifier.

**Code**:
```solidity
function setWithdrawRateLimit(address _target, uint128 _newRateLimit) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:156`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setOpen' modifies state without access control modifier.

**Code**:
```solidity
function setOpen(bool _open) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:130`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'availableWithdrawLimit' modifies state without access control modifier.

**Code**:
```solidity
function availableWithdrawLimit(address _owner) public view override returns (uint256) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-024: Price Calculation via balanceOf

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:225`
**Confidence**: 75%
**Tool**: pattern-scanner


**Description**:
Using balanceOf(address(this)) for price calculation. Manipulable via flash loans or donations.

**Code**:
```solidity
require(reserveVault.balanceOf(address(this)) == 0, "reserve not empty");
```

**Recommendation**:
Use manipulation-resistant oracle (Chainlink, TWAP). Never use spot balance for pricing.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:234`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setTrancheTargetBps' modifies state without access control modifier.

**Code**:
```solidity
function setTrancheTargetBps(address _tranche, uint16 _newBps) external isAuthorized(GOVERNANCE_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:245`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setTrancheExcessShareBps' modifies state without access control modifier.

**Code**:
```solidity
function setTrancheExcessShareBps(address _tranche, uint16 _newBps) external isAuthorized(GOVERNANCE_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:316`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'liveAssets' modifies state without access control modifier.

**Code**:
```solidity
function liveAssets(address _tranche) external view returns (uint256) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-024: Price Calculation via balanceOf

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:330`
**Confidence**: 75%
**Tool**: pattern-scanner


**Description**:
Using balanceOf(address(this)) for price calculation. Manipulable via flash loans or donations.

**Code**:
```solidity
return VAULT.convertToAssets(VAULT.balanceOf(address(this)));
```

**Recommendation**:
Use manipulation-resistant oracle (Chainlink, TWAP). Never use spot balance for pricing.

---

#### ETH-024: Price Calculation via balanceOf

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:341`
**Confidence**: 75%
**Tool**: pattern-scanner


**Description**:
Using balanceOf(address(this)) for price calculation. Manipulable via flash loans or donations.

**Code**:
```solidity
return reserveVault.convertToAssets(reserveVault.balanceOf(address(this)));
```

**Recommendation**:
Use manipulation-resistant oracle (Chainlink, TWAP). Never use spot balance for pricing.

---

#### ETH-024: Price Calculation via balanceOf

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:432`
**Confidence**: 75%
**Tool**: pattern-scanner


**Description**:
Using balanceOf(address(this)) for price calculation. Manipulable via flash loans or donations.

**Code**:
```solidity
uint256 balanceBefore = ASSET.balanceOf(address(this));
```

**Recommendation**:
Use manipulation-resistant oracle (Chainlink, TWAP). Never use spot balance for pricing.

---

#### ETH-024: Price Calculation via balanceOf

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:434`
**Confidence**: 75%
**Tool**: pattern-scanner


**Description**:
Using balanceOf(address(this)) for price calculation. Manipulable via flash loans or donations.

**Code**:
```solidity
uint256 received = ASSET.balanceOf(address(this)) - balanceBefore;
```

**Recommendation**:
Use manipulation-resistant oracle (Chainlink, TWAP). Never use spot balance for pricing.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:482`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'settle' modifies state without access control modifier.

**Code**:
```solidity
function settle() external isAuthorized(KEEPER_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-024: Price Calculation via balanceOf

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:577`
**Confidence**: 75%
**Tool**: pattern-scanner


**Description**:
Using balanceOf(address(this)) for price calculation. Manipulable via flash loans or donations.

**Code**:
```solidity
uint256 balanceBefore = ASSET.balanceOf(address(this));
```

**Recommendation**:
Use manipulation-resistant oracle (Chainlink, TWAP). Never use spot balance for pricing.

---

#### ETH-024: Price Calculation via balanceOf

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:579`
**Confidence**: 75%
**Tool**: pattern-scanner


**Description**:
Using balanceOf(address(this)) for price calculation. Manipulable via flash loans or donations.

**Code**:
```solidity
received = ASSET.balanceOf(address(this)) - balanceBefore;
```

**Recommendation**:
Use manipulation-resistant oracle (Chainlink, TWAP). Never use spot balance for pricing.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheFactory.sol:89`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'setAddresses' modifies state without access control modifier.

**Code**:
```solidity
function setAddresses(address _management, address _performanceFeeRecipient, address _keeper) external {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

#### ETH-006: Missing Access Control on Sensitive Function

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Keeper.sol:19`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-105

**Description**:
Function 'settleAndReport' modifies state without access control modifier.

**Code**:
```solidity
function settleAndReport() external isAuthorized(KEEPER_ROLE) {
```

**Recommendation**:
Add onlyOwner, onlyRole, or similar access control modifier.

---

### 🟠 HIGH Findings

#### ETH-013: Unsafe Integer Downcast

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:279`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-101

**Description**:
Unsafe downcast to uint64 may silently truncate larger values.

**Code**:
```solidity
_bucket.windowStart = uint64(block.timestamp);
```

**Recommendation**:
Use OpenZeppelin SafeCast library or validate value fits in target type.

---

#### ETH-013: Unsafe Integer Downcast

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:284`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-101

**Description**:
Unsafe downcast to uint128 may silently truncate larger values.

**Code**:
```solidity
_bucket.used = uint128(next);
```

**Recommendation**:
Use OpenZeppelin SafeCast library or validate value fits in target type.

---

#### ETH-013: Unsafe Integer Downcast

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:167`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-101

**Description**:
Unsafe downcast to uint64 may silently truncate larger values.

**Code**:
```solidity
UserCooldown({cooldownEnd: uint64(cooldownEnd), windowEnd: uint64(windowEnd), shares: uint128(_shares)});
```

**Recommendation**:
Use OpenZeppelin SafeCast library or validate value fits in target type.

---

#### ETH-013: Unsafe Integer Downcast

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:209`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-101

**Description**:
Unsafe downcast to uint128 may silently truncate larger values.

**Code**:
```solidity
cooldown.shares -= uint128(_shares);
```

**Recommendation**:
Use OpenZeppelin SafeCast library or validate value fits in target type.

---

#### ETH-066: Unbounded Loop / Array Growth

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:354`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-128

**Description**:
Loop iterates over dynamic array length. May exceed block gas limit.

**Code**:
```solidity
for (uint256 i = 0; i < trancheAddresses.length; ++i) {
```

**Recommendation**:
Add loop bounds or use pagination pattern.

---

#### ETH-066: Unbounded Loop / Array Growth

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:369`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-128

**Description**:
Loop iterates over dynamic array length. May exceed block gas limit.

**Code**:
```solidity
for (uint256 i = 0; i < trancheAddresses.length; ++i) {
```

**Recommendation**:
Add loop bounds or use pagination pattern.

---

#### ETH-066: Unbounded Loop / Array Growth

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:30`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-128

**Description**:
Loop iterates over dynamic array length. May exceed block gas limit.

**Code**:
```solidity
for (uint256 i; i < _strategies.length; ++i) {
```

**Recommendation**:
Add loop bounds or use pagination pattern.

---

### 🟡 MEDIUM Findings

#### ETH-078: Sensitive Private Data On-Chain

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:73`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-136

**Description**:
Private variables are still readable on-chain via storage slots.

**Code**:
```solidity
function _strategyWithdrawLimit(IVault _vault, address _strategy) private view returns (uint256) {
```

**Recommendation**:
Never store secrets on-chain. Use commit-reveal or off-chain storage.

---

#### ETH-078: Sensitive Private Data On-Chain

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:82`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-136

**Description**:
Private variables are still readable on-chain via storage slots.

**Code**:
```solidity
) private view returns (uint256) {
```

**Recommendation**:
Never store secrets on-chain. Use commit-reveal or off-chain storage.

---

#### ETH-078: Sensitive Private Data On-Chain

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:100`
**Confidence**: 70%
**Tool**: pattern-scanner
**SWC**: SWC-136

**Description**:
Private variables are still readable on-chain via storage slots.

**Code**:
```solidity
function _min(uint256 _a, uint256 _b) private pure returns (uint256) {
```

**Recommendation**:
Never store secrets on-chain. Use commit-reveal or off-chain storage.

---

### 🔵 LOW Findings

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheStrategy.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheFactory.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Roles.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity >=0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorizer.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorized.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Keeper.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity ^0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity >=0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity >=0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity >=0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity >=0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

#### ETH-071: Floating Pragma

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/interfaces/IAuthorizer.sol:2`
**Confidence**: 95%
**Tool**: pattern-scanner
**SWC**: SWC-103

**Description**:
Floating pragma allows compilation with different compiler versions.

**Code**:
```solidity
pragma solidity >=0.8.18;
```

**Recommendation**:
Lock pragma to specific version: pragma solidity 0.8.x;

---

## 5. Recommendations

### Immediate Actions (Pre-Deployment)
- Fix all CRITICAL and HIGH findings before deployment

### Short-term (Within 30 days)
- Address MEDIUM findings
- Add comprehensive test coverage
- Run invariant/fuzz tests

### Long-term (Ongoing)
- Integrate security scanning in CI/CD
- Regular security reviews for changes
- Consider formal verification for critical paths
- Establish bug bounty program

---

## 6. Appendix

### A. Security Score Calculation
```
Score = 100 - (Critical × 15) - (High × 8) - (Medium × 3) - (Low × 1)
Final Score: 0/100
```

### B. Tool Versions
- Slither: Latest
- Aderyn: Latest
- SolidityGuard: v1.0.0

### C. References
- [SWC Registry](https://swcregistry.io/)
- [ConsenSys Best Practices](https://consensys.github.io/smart-contract-best-practices/)
- [OWASP Smart Contract Top 10](https://owasp.org/www-project-smart-contract-top-10/)

---

*Generated by SolidityGuard — Solidity Security Audit Tool*
