# CaregiverFunds

A multi-signature wallet smart contract for elderly care requiring family and caregiver approval on the Stacks blockchain.

## Overview

CaregiverFunds is a Clarity smart contract that implements a multi-signature wallet specifically designed for managing elderly care expenses. The contract ensures that funds can only be released when a configurable number of authorized signers (family members and caregivers) approve transactions, providing transparency and security for care-related payments.

## Features

- **Multi-Signature Authorization**: Requires multiple approvals before executing transactions
- **Flexible Approval Threshold**: Configurable minimum number of approvals needed
- **Signer Management**: Add or remove authorized family members and caregivers
- **Transaction Proposal System**: Any authorized signer can propose payments
- **Approval Tracking**: Complete audit trail of who approved each transaction
- **Revocable Approvals**: Signers can revoke their approval before execution
- **STX Deposits**: Accept deposits from any source to fund care expenses
- **Transaction Metadata**: Each transaction includes recipient, amount, and description
- **Balance Verification**: Prevents proposing transactions exceeding available funds
- **Ownership Controls**: Contract owner has administrative privileges

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2
- **Epoch**: 2.5
- **Token**: STX (native Stacks token)
- **Contract Version**: 1.0.0

### Key Parameters

- **Default Approval Threshold**: 2 signers
- **Initial Signer Count**: 1 (contract owner)
- **Maximum Description Length**: 256 ASCII characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CaregiverFunds
```

2. Navigate to the contract directory:
```bash
cd CaregiverFunds_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Deploy the Contract

```bash
clarinet deploy
```

The contract owner (deployer) is automatically added as the first authorized signer.

### 2. Add Family Members and Caregivers

```clarity
;; Only contract owner can add signers
(contract-call? .CaregiverFunds add-signer 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 3. Set Approval Threshold

```clarity
;; Require 3 approvals for transaction execution
(contract-call? .CaregiverFunds set-approval-threshold u3)
```

### 4. Deposit Funds

```clarity
;; Deposit 1000 microSTX into the wallet
(contract-call? .CaregiverFunds deposit u1000000)
```

### 5. Propose a Transaction

```clarity
;; Propose payment to caregiver
(contract-call? .CaregiverFunds propose-transaction
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u500000
    "Weekly caregiver service payment")
;; Returns transaction ID
```

### 6. Approve a Transaction

```clarity
;; Approve transaction with ID 0
(contract-call? .CaregiverFunds approve-transaction u0)
```

### 7. Execute a Transaction

```clarity
;; Execute transaction after sufficient approvals
(contract-call? .CaregiverFunds execute-transaction u0)
```

### 8. Revoke an Approval

```clarity
;; Revoke approval before execution
(contract-call? .CaregiverFunds revoke-approval u0)
```

### 9. Query Functions

```clarity
;; Check if address is authorized signer
(contract-call? .CaregiverFunds is-authorized-signer 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get transaction details
(contract-call? .CaregiverFunds get-transaction u0)

;; Check if signer approved transaction
(contract-call? .CaregiverFunds has-approved u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get current approval threshold
(contract-call? .CaregiverFunds get-approval-threshold)

;; Get contract balance
(contract-call? .CaregiverFunds get-balance)

;; Get total signer count
(contract-call? .CaregiverFunds get-signer-count)
```

## Contract Functions Documentation

### Administrative Functions (Owner Only)

#### `add-signer`
Adds a new authorized signer to the wallet.

**Parameters:**
- `new-signer` (principal): Address of the family member or caregiver to add

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-already-signer (u102)`: Address is already an authorized signer

#### `remove-signer`
Removes an authorized signer from the wallet.

**Parameters:**
- `signer` (principal): Address to remove

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-not-signer (u103)`: Address is not a signer
- `err-owner-only (u100)`: Cannot remove contract owner

#### `set-approval-threshold`
Updates the minimum number of approvals required for transaction execution.

**Parameters:**
- `new-threshold` (uint): New approval threshold

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-invalid-threshold (u104)`: Threshold is zero or exceeds signer count

### Signer Functions

#### `deposit`
Deposits STX into the wallet contract.

**Parameters:**
- `amount` (uint): Amount of microSTX to deposit

**Returns:** `(ok true)` on success

**Errors:**
- `err-invalid-amount (u110)`: Amount is zero or invalid

#### `propose-transaction`
Creates a new transaction proposal for payment.

**Parameters:**
- `recipient` (principal): Payment recipient address
- `amount` (uint): Payment amount in microSTX
- `description` (string-ascii 256): Transaction description

**Returns:** `(ok tx-id)` - Transaction ID on success

**Errors:**
- `err-not-authorized (u101)`: Caller is not an authorized signer
- `err-invalid-amount (u110)`: Amount is zero or invalid
- `err-insufficient-balance (u111)`: Contract balance is insufficient

#### `approve-transaction`
Approves a pending transaction.

**Parameters:**
- `tx-id` (uint): Transaction ID to approve

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-authorized (u101)`: Caller is not an authorized signer
- `err-transaction-not-found (u105)`: Transaction does not exist
- `err-already-executed (u108)`: Transaction already executed
- `err-already-approved (u106)`: Caller already approved this transaction

#### `execute-transaction`
Executes a transaction after sufficient approvals are received.

**Parameters:**
- `tx-id` (uint): Transaction ID to execute

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-authorized (u101)`: Caller is not an authorized signer
- `err-transaction-not-found (u105)`: Transaction does not exist
- `err-already-executed (u108)`: Transaction already executed
- `err-insufficient-approvals (u107)`: Not enough approvals
- `err-transaction-failed (u109)`: STX transfer failed

#### `revoke-approval`
Revokes a previously given approval before transaction execution.

**Parameters:**
- `tx-id` (uint): Transaction ID to revoke approval from

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-authorized (u101)`: Caller is not an authorized signer or hasn't approved
- `err-transaction-not-found (u105)`: Transaction does not exist
- `err-already-executed (u108)`: Transaction already executed

### Read-Only Functions

#### `is-authorized-signer`
Checks if an address is an authorized signer.

**Parameters:**
- `account` (principal): Address to check

**Returns:** `(ok bool)` - true if authorized

#### `get-transaction`
Retrieves transaction details.

**Parameters:**
- `tx-id` (uint): Transaction ID

**Returns:** `(ok (optional transaction))` - Transaction data or none

#### `has-approved`
Checks if a signer has approved a specific transaction.

**Parameters:**
- `tx-id` (uint): Transaction ID
- `signer` (principal): Signer address

**Returns:** `(ok bool)` - true if approved

#### `get-approval-threshold`
Returns the current approval threshold.

**Returns:** `(ok uint)` - Current threshold

#### `get-signer-count`
Returns the total number of authorized signers.

**Returns:** `(ok uint)` - Total signer count

#### `get-balance`
Returns the contract's STX balance.

**Returns:** `(ok uint)` - Balance in microSTX

#### `get-transaction-nonce`
Returns the next transaction ID.

**Returns:** `(ok uint)` - Next transaction nonce

#### `get-owner`
Returns the contract owner address.

**Returns:** `(ok principal)` - Owner address

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

**Warning**: Mainnet deployments are irreversible. Test thoroughly on testnet first.

## Security Notes

### Best Practices

1. **Threshold Configuration**: Set the approval threshold to require majority consensus among trusted parties
2. **Signer Verification**: Only add trusted family members and caregivers as signers
3. **Regular Audits**: Periodically review active signers and remove inactive ones
4. **Transaction Descriptions**: Always provide clear descriptions for transparency
5. **Balance Monitoring**: Regularly check contract balance to ensure adequate funds

### Security Considerations

- **Owner Privileges**: The contract owner has exclusive rights to add/remove signers and modify thresholds. Ensure the owner address is securely managed.
- **Immutable Transactions**: Once executed, transactions cannot be reversed. Double-check recipient addresses and amounts.
- **Approval Revocation**: Signers can revoke approvals before execution, which may delay urgent payments.
- **Balance Checks**: The contract verifies sufficient balance when proposing transactions but not during execution. Ensure balance remains adequate.
- **No Time Locks**: Transactions have no expiration mechanism. Consider implementing external monitoring for stale proposals.

### Known Limitations

- No built-in time limits for transaction proposals
- Cannot modify transaction details after creation
- Removing a signer does not invalidate their existing approvals
- No emergency withdrawal mechanism

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Caller is not an authorized signer |
| u102 | err-already-signer | Address is already an authorized signer |
| u103 | err-not-signer | Address is not a signer |
| u104 | err-invalid-threshold | Invalid approval threshold |
| u105 | err-transaction-not-found | Transaction does not exist |
| u106 | err-already-approved | Signer already approved transaction |
| u107 | err-insufficient-approvals | Not enough approvals to execute |
| u108 | err-already-executed | Transaction already executed |
| u109 | err-transaction-failed | Transaction execution failed |
| u110 | err-invalid-amount | Invalid amount specified |
| u111 | err-insufficient-balance | Insufficient contract balance |

## Use Cases

### Family Care Coordination
Multiple family members can coordinate payments for elderly parent's care, ensuring no single person has unilateral control over funds while maintaining flexibility for necessary expenses.

### Professional Caregiver Payments
Healthcare providers and family members jointly approve regular payments to professional caregivers, providing accountability and preventing unauthorized withdrawals.

### Medical Expense Management
Approve and track payments for medical services, medications, and healthcare equipment with full transparency among all stakeholders.

### Trust Fund Administration
Implement a trust-like structure where designated trustees must agree on disbursements for elderly care expenses.

## Contributing

Contributions are welcome. Please ensure all changes:
- Pass Clarity syntax checks
- Include appropriate test coverage
- Maintain backward compatibility
- Follow existing code style

## License

Specify your license here (e.g., MIT, Apache 2.0, etc.)

## Support

For questions or issues:
- Review the contract code in `CaregiverFunds_contract/contracts/CaregiverFunds.clar`
- Check Stacks documentation: https://docs.stacks.co
- Clarity language reference: https://docs.stacks.co/clarity

## Version History

### v1.0.0
- Initial release
- Multi-signature wallet functionality
- Signer management
- Transaction proposal and approval system
- STX deposit and withdrawal capabilities
