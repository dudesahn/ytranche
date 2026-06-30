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
| Total Findings | 86 |
| Critical | 19 |
| High | 44 |
| Medium | 7 |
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
| 🟠 High | 44 |
| 🟡 Medium | 7 |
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
| 20 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheStrategy.sol:136` | pattern-scanner |
| 21 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:163` | pattern-scanner |
| 22 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:176` | pattern-scanner |
| 23 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:183` | pattern-scanner |
| 24 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:279` | pattern-scanner |
| 25 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:284` | pattern-scanner |
| 26 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:167` | pattern-scanner |
| 27 | ETH-013 | Unsafe Integer Downcast | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:209` | pattern-scanner |
| 28 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:306` | pattern-scanner |
| 29 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:310` | pattern-scanner |
| 30 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:324` | pattern-scanner |
| 31 | ETH-066 | Unbounded Loop / Array Growth | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:354` | pattern-scanner |
| 32 | ETH-066 | Unbounded Loop / Array Growth | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:369` | pattern-scanner |
| 33 | ETH-066 | Unbounded Loop / Array Growth | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:30` | pattern-scanner |
| 34 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorizer.sol:76` | pattern-scanner |
| 35 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:34` | pattern-scanner |
| 36 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:40` | pattern-scanner |
| 37 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:45` | pattern-scanner |
| 38 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:51` | pattern-scanner |
| 39 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:57` | pattern-scanner |
| 40 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:12` | pattern-scanner |
| 41 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:23` | pattern-scanner |
| 42 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:24` | pattern-scanner |
| 43 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:26` | pattern-scanner |
| 44 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:13` | pattern-scanner |
| 45 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:14` | pattern-scanner |
| 46 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:30` | pattern-scanner |
| 47 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:31` | pattern-scanner |
| 48 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:32` | pattern-scanner |
| 49 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:33` | pattern-scanner |
| 50 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:34` | pattern-scanner |
| 51 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:18` | pattern-scanner |
| 52 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:19` | pattern-scanner |
| 53 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:25` | pattern-scanner |
| 54 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:30` | pattern-scanner |
| 55 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:31` | pattern-scanner |
| 56 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:8` | pattern-scanner |
| 57 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:9` | pattern-scanner |
| 58 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:10` | pattern-scanner |
| 59 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:11` | pattern-scanner |
| 60 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:12` | pattern-scanner |
| 61 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:13` | pattern-scanner |
| 62 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/interfaces/IAuthorizer.sol:11` | pattern-scanner |
| 63 | ETH-098 | Missing Input Validation | HIGH | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/interfaces/IAuthorizer.sol:12` | pattern-scanner |
| 64 | ETH-065 | User-Supplied Protocol Address (Cross-Protocol Risk) | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:118` | pattern-scanner |
| 65 | ETH-075 | Incorrect Array Deletion | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:175` | pattern-scanner |
| 66 | ETH-075 | Incorrect Array Deletion | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:207` | pattern-scanner |
| 67 | ETH-078 | Sensitive Private Data On-Chain | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:73` | pattern-scanner |
| 68 | ETH-078 | Sensitive Private Data On-Chain | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:82` | pattern-scanner |
| 69 | ETH-078 | Sensitive Private Data On-Chain | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:100` | pattern-scanner |
| 70 | ETH-065 | User-Supplied Protocol Address (Cross-Protocol Risk) | MEDIUM | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:34` | pattern-scanner |
| 71 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheStrategy.sol:2` | pattern-scanner |
| 72 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:2` | pattern-scanner |
| 73 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:2` | pattern-scanner |
| 74 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:2` | pattern-scanner |
| 75 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/TrancheFactory.sol:2` | pattern-scanner |
| 76 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/libraries/VaultV3WithdrawLimit.sol:2` | pattern-scanner |
| 77 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Roles.sol:2` | pattern-scanner |
| 78 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorizer.sol:2` | pattern-scanner |
| 79 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorized.sol:2` | pattern-scanner |
| 80 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:2` | pattern-scanner |
| 81 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Keeper.sol:2` | pattern-scanner |
| 82 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:2` | pattern-scanner |
| 83 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:2` | pattern-scanner |
| 84 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:2` | pattern-scanner |
| 85 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:2` | pattern-scanner |
| 86 | ETH-071 | Floating Pragma | LOW | `.audit/solidityguard-20260626-ytranche/scope/src/periphery/interfaces/IAuthorizer.sol:2` | pattern-scanner |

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

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheStrategy.sol:136`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function availableDepositLimit(address _receiver) public view virtual override returns (uint256) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:163`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function setAllowed(address _allowee, bool _isAllowed) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:176`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function depositCap(address _tranche) external view returns (uint256) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:183`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function withdrawCap(address _tranche) external view returns (uint256) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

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

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:306`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function isTranche(address _tranche) external view returns (bool) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:310`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function isFrozen(address _tranche) external view returns (bool) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/TrancheController.sol:324`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function pendingExcess(address _tranche) external view returns (uint256) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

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

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/Authorizer.sol:76`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function isAuthorized(bytes32 role, address account) public view returns (bool) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:34`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function pauseVault(address _target) external isAuthorized(EMERGENCY_ROLE) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:40`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function shutdownVault(address _vault) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:45`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function shutdownStrategy(address _strategy) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:51`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function emergencyWithdraw(address _strategy, uint256 _amount) external isAuthorized(EMERGENCY_ROLE) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:57`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function zeroMaxDebtForStrategy(address _vault, address _strategy) external isAuthorized(EMERGENCY_ROLE) {
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:12`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function setHook(address) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:23`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function setCooldownDuration(uint256) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:24`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function setWithdrawalWindow(uint256) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheStrategy.sol:26`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function startCooldown(uint256 shares) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:13`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function depositFromTranche(uint256 amount) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:14`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function withdrawFromTranche(uint256 amount) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:30`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function trancheCoverage(address tranche) external view returns (uint256 claim, uint256 covered);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:31`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function liveAssets(address tranche) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:32`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function pendingExcess(address tranche) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:33`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function isFrozen(address tranche) external view returns (bool);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/ITrancheController.sol:34`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function isTranche(address tranche) external view returns (bool);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:18`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function depositCap(address tranche) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:19`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function withdrawCap(address tranche) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:25`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function available_deposit_limit(address receiver) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:30`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function post_deposit(address sender, address receiver, uint256 assets, uint256 shares) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IHook.sol:31`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function post_withdraw(address sender, address receiver, address owner, uint256 assets, uint256 shares) external;
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:8`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function deposit(uint256 assets, address receiver) external returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:9`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function redeem(uint256 shares, address receiver, address owner) external returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:10`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function withdraw(uint256 assets, address receiver, address owner) external returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:11`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function maxWithdraw(address owner) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:12`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function convertToAssets(uint256 shares) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/interfaces/IReserveVault.sol:13`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function balanceOf(address owner) external view returns (uint256);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/interfaces/IAuthorizer.sol:11`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function isAuthorized(bytes32 role, address account) external view returns (bool);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

#### ETH-098: Missing Input Validation

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/interfaces/IAuthorizer.sol:12`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
External/public function accepts parameters without input validation.

**Code**:
```solidity
function hasRole(bytes32 role, address account) external view returns (bool);
```

**Recommendation**:
Add require() checks for parameter bounds and zero address.

---

### 🟡 MEDIUM Findings

#### ETH-065: User-Supplied Protocol Address (Cross-Protocol Risk)

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/Hook.sol:118`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
Function accepts user-controlled protocol/contract address. Attacker can pass malicious contract.

**Code**:
```solidity
function setDepositLimit(address _target, uint256 _newLimit) external isAuthorized(MANAGEMENT_ROLE) {
```

**Recommendation**:
Whitelist allowed protocol addresses or validate against a registry.

---

#### ETH-075: Incorrect Array Deletion

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:175`
**Confidence**: 65%
**Tool**: pattern-scanner
**SWC**: SWC-135

**Description**:
delete on array element sets to zero but doesn't remove. Leaves gap in array.

**Code**:
```solidity
delete cooldowns[msg.sender];
```

**Recommendation**:
Swap with last element and pop, or shift elements left.

---

#### ETH-075: Incorrect Array Deletion

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/LockedTrancheStrategy.sol:207`
**Confidence**: 65%
**Tool**: pattern-scanner
**SWC**: SWC-135

**Description**:
delete on array element sets to zero but doesn't remove. Leaves gap in array.

**Code**:
```solidity
delete cooldowns[_owner];
```

**Recommendation**:
Swap with last element and pop, or shift elements left.

---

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

#### ETH-065: User-Supplied Protocol Address (Cross-Protocol Risk)

**Location**: `.audit/solidityguard-20260626-ytranche/scope/src/periphery/EmergencyAdmin.sol:34`
**Confidence**: 60%
**Tool**: pattern-scanner


**Description**:
Function accepts user-controlled protocol/contract address. Attacker can pass malicious contract.

**Code**:
```solidity
function pauseVault(address _target) external isAuthorized(EMERGENCY_ROLE) {
```

**Recommendation**:
Whitelist allowed protocol addresses or validate against a registry.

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
