# StackLend

A peer-to-peer lending platform built on the Stacks blockchain that enables users to lend STX and earn interest, while borrowers can deposit collateral to access liquidity without selling their assets.

## Overview

StackLend is a decentralized lending protocol implemented in Clarity that facilitates collateralized borrowing and lending of STX tokens. The platform operates with a pooled liquidity model where lenders deposit STX into a shared pool, and borrowers can take loans against collateral deposits. The protocol enforces a minimum collateralization ratio of 150% to protect lenders from default risk.

## Features

- **Liquidity Pool Management**: Lenders can deposit and withdraw STX from a shared lending pool
- **Collateralized Borrowing**: Borrowers deposit collateral to secure loans with a 150% minimum collateralization ratio
- **Automatic Interest Calculation**: 10% APR interest rate calculated based on loan duration
- **Loan Lifecycle Management**: Complete loan creation, repayment, and liquidation functionality
- **Collateral Management**: Flexible collateral deposits and withdrawals for borrowers
- **Liquidation Mechanism**: Overdue loans can be liquidated to protect lender funds
- **Platform Statistics**: Real-time tracking of total liquidity, borrowed amounts, and loan counts
- **Multi-Loan Support**: Borrowers can manage up to 10 concurrent loans

## Technical Specifications

### Smart Contract Details

- **Language**: Clarity (Version 3)
- **Blockchain**: Stacks
- **Contract Name**: StackLend
- **Version**: 1.0.0

### Key Parameters

- **Minimum Collateral Ratio**: 150% (1.5x the loan amount)
- **Interest Rate**: 10% APR (1000 basis points)
- **Blocks Per Year**: 52,560 (approximately 10 minutes per block)
- **Maximum Concurrent Loans**: 10 per borrower

### Error Codes

- `u100` - Owner-only operation
- `u101` - Insufficient balance
- `u102` - Loan not found
- `u103` - Loan already exists
- `u104` - Insufficient collateral
- `u105` - Loan not active
- `u106` - Unauthorized operation
- `u107` - Insufficient liquidity in pool
- `u108` - Invalid amount (must be greater than zero)
- `u109` - Collateral ratio too low

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StackLend
```

2. Navigate to the contract directory:
```bash
cd StackLend_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Lenders

#### Deposit Liquidity

Lenders deposit STX into the lending pool to earn interest:

```clarity
(contract-call? .StackLend deposit-liquidity u1000000) ;; Deposit 1 STX (1,000,000 microSTX)
```

#### Check Deposit Balance

```clarity
(contract-call? .StackLend get-lender-deposit tx-sender)
```

#### Withdraw Liquidity

Withdraw available liquidity (not currently loaned out):

```clarity
(contract-call? .StackLend withdraw-liquidity u500000) ;; Withdraw 0.5 STX
```

#### Claim Interest

```clarity
(contract-call? .StackLend claim-interest)
```

### For Borrowers

#### Deposit Collateral

Borrowers must first deposit collateral before taking a loan:

```clarity
(contract-call? .StackLend deposit-collateral u1500000) ;; Deposit 1.5 STX as collateral
```

#### Create a Loan

Create a loan with specified amount and duration:

```clarity
;; Borrow 1 STX for 5,256 blocks (approximately 1 year / 10)
(contract-call? .StackLend create-loan u1000000 u5256)
```

#### Check Collateral Balance

```clarity
(contract-call? .StackLend get-collateral-balance tx-sender)
```

#### Repay a Loan

Repay the principal plus interest:

```clarity
(contract-call? .StackLend repay-loan u1) ;; Repay loan ID 1
```

#### Withdraw Excess Collateral

Withdraw collateral not locked in active loans:

```clarity
(contract-call? .StackLend withdraw-collateral u500000) ;; Withdraw 0.5 STX
```

### Platform Statistics

#### Get Platform Stats

```clarity
(contract-call? .StackLend get-platform-stats)
;; Returns: {total-liquidity, total-borrowed, available-liquidity, total-loans}
```

#### Get Loan Details

```clarity
(contract-call? .StackLend get-loan u1) ;; Get details for loan ID 1
```

#### Calculate Required Collateral

```clarity
(contract-call? .StackLend get-required-collateral u1000000)
;; Returns collateral needed for 1 STX loan
```

#### Get Borrower's Loans

```clarity
(contract-call? .StackLend get-borrower-loans 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns list of loan IDs for the borrower
```

## Contract Functions Documentation

### Public Functions

#### deposit-liquidity
```clarity
(deposit-liquidity (amount uint))
```
Allows lenders to deposit STX into the lending pool. The deposited amount is tracked and contributes to the total available liquidity.

**Parameters:**
- `amount`: Amount of STX to deposit (in microSTX)

**Returns:** `(ok uint)` - The deposited amount

#### withdraw-liquidity
```clarity
(withdraw-liquidity (amount uint))
```
Allows lenders to withdraw their deposited STX from the pool, subject to liquidity availability.

**Parameters:**
- `amount`: Amount of STX to withdraw (in microSTX)

**Returns:** `(ok uint)` - The withdrawn amount

#### deposit-collateral
```clarity
(deposit-collateral (amount uint))
```
Allows borrowers to deposit collateral that can be used to secure loans.

**Parameters:**
- `amount`: Amount of STX to deposit as collateral (in microSTX)

**Returns:** `(ok uint)` - The deposited collateral amount

#### withdraw-collateral
```clarity
(withdraw-collateral (amount uint))
```
Allows borrowers to withdraw excess collateral that is not locked in active loans.

**Parameters:**
- `amount`: Amount of collateral to withdraw (in microSTX)

**Returns:** `(ok uint)` - The withdrawn collateral amount

#### create-loan
```clarity
(create-loan (principal-amount uint) (duration-blocks uint))
```
Creates a new loan by borrowing from the liquidity pool. Requires sufficient collateral (150% of loan amount).

**Parameters:**
- `principal-amount`: Amount of STX to borrow (in microSTX)
- `duration-blocks`: Loan duration in blocks

**Returns:** `(ok uint)` - The loan ID

#### repay-loan
```clarity
(repay-loan (loan-id uint))
```
Repays a loan with principal plus interest. Releases the locked collateral back to the borrower.

**Parameters:**
- `loan-id`: The ID of the loan to repay

**Returns:** `(ok uint)` - Total repayment amount (principal + interest)

#### liquidate-loan
```clarity
(liquidate-loan (loan-id uint))
```
Liquidates an overdue loan by seizing collateral. Can only be called if the loan has exceeded its duration.

**Parameters:**
- `loan-id`: The ID of the loan to liquidate

**Returns:** `(ok uint)` - The liquidated loan ID

#### claim-interest
```clarity
(claim-interest)
```
Allows lenders to claim their accrued interest earnings.

**Returns:** `(ok uint)` - The claimed interest amount

### Read-Only Functions

#### get-lender-deposit
```clarity
(get-lender-deposit (lender principal))
```
Returns the total STX deposited by a specific lender.

#### get-lender-interest
```clarity
(get-lender-interest (lender principal))
```
Returns the accrued interest for a specific lender.

#### get-collateral-balance
```clarity
(get-collateral-balance (borrower principal))
```
Returns the collateral balance for a specific borrower.

#### get-loan
```clarity
(get-loan (loan-id uint))
```
Returns detailed information about a specific loan.

#### get-borrower-loans
```clarity
(get-borrower-loans (borrower principal))
```
Returns a list of loan IDs for a specific borrower.

#### get-platform-stats
```clarity
(get-platform-stats)
```
Returns platform-wide statistics including total liquidity, total borrowed, available liquidity, and total number of loans.

#### calculate-interest
```clarity
(calculate-interest (principal-amount uint) (duration-blocks uint))
```
Calculates the interest amount for a given principal and duration.

#### get-required-collateral
```clarity
(get-required-collateral (principal-amount uint))
```
Calculates the required collateral amount for a specific loan principal.

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `StackLend_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `StackLend_contract/settings/Mainnet.toml`

2. Thoroughly test the contract on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Devnet (Local) Testing

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy and interact with the contract in your local environment

## Security Notes

### Important Considerations

1. **Collateral Risk**: This version uses STX as collateral. In a production environment, wrapped tokens or other assets should be used to avoid circular dependencies.

2. **Interest Distribution**: The current implementation has a simplified interest distribution mechanism. A production version should implement proportional interest distribution to lenders based on their pool share and time-weighted deposits.

3. **Oracle Integration**: The platform does not include price oracles. For real-world deployment with multiple asset types, integrate reliable price feeds to calculate collateralization ratios accurately.

4. **Liquidation Mechanism**: The liquidation function currently seizes collateral but doesn't implement a marketplace for selling it. Production systems should include an auction or swap mechanism.

5. **Access Control**: Certain functions should be restricted or require additional governance mechanisms in a production environment.

6. **Interest Accrual**: Interest calculation is simplified. Consider implementing continuous accrual mechanisms for more accurate interest tracking.

7. **Maximum Loans**: Borrowers are limited to 10 concurrent loans due to list size constraints. Consider using a different data structure for scaling.

8. **No Partial Repayments**: The current implementation only supports full loan repayment. Partial repayments could be added for more flexibility.

9. **Block Time Assumptions**: Interest calculations assume 10-minute block times. Actual block times may vary, affecting interest accuracy.

10. **Testing**: Thoroughly test all functions, especially edge cases around collateralization ratios, liquidations, and concurrent loan management before production use.

### Audit Recommendations

Before deploying to mainnet, consider:
- Professional smart contract audit by a reputable firm
- Comprehensive unit and integration testing
- Stress testing with various market conditions
- Bug bounty program for community security review
- Gradual rollout with transaction limits

## Project Structure

```
StackLend/
├── README.md
└── StackLend_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── contracts/
    │   └── StackLend.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── .vscode/
        ├── settings.json
        └── tasks.json
```

## Development Workflow

1. Make changes to `contracts/StackLend.clar`
2. Run syntax check: `clarinet check`
3. Test in console: `clarinet console`
4. Run automated tests: `clarinet test`
5. Deploy to devnet for integration testing
6. Deploy to testnet for public testing
7. Audit and deploy to mainnet

## Contributing

Contributions are welcome! Please ensure:
- All code follows Clarity best practices
- New features include comprehensive tests
- Documentation is updated accordingly
- Security implications are considered and documented

## License

Please specify your license here.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

## Disclaimer

This smart contract is provided as-is for educational and development purposes. Use at your own risk. Always conduct thorough testing and security audits before deploying to mainnet with real funds.
