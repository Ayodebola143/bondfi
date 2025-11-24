Collecting workspace information# BondFi - Stacked Infrastructure Bonds (SIB)

A Clarity smart contract for issuing and managing tokenized DeFi bonds on the Stacks blockchain.

## Overview

BondFi enables the creation and management of infrastructure bonds that allow investors to fund real-world projects while earning interest. The contract handles bond issuance, investor participation, yield distribution, and redemption after maturity.

## Features

- **Bond Issuance**: Create new bonds with configurable maturity dates and interest rates
- **Investor Participation**: Allow investors to purchase bonds and lock STX
- **Yield Distribution**: Deposit yield for distribution to bond holders
- **Bond Redemption**: Redeem bonds after maturity with principal + interest
- **Administrative Controls**: Manage bond lifecycle and system administration

## Contract Functions

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `get-bond` | `bond-id: uint` | Bond metadata | Retrieve bond details |
| `get-holder` | `bond-id: uint`, `holder: principal` | Holder record | Get investor's bond holdings |
| `is-admin` | `who: principal` | `bool` | Check if address is admin |
| `bond-active?` | `bond-id: uint` | `bool` | Check if bond is actively accepting purchases |

### Public Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|
| `issue-bond` | `project-id: uint`, `maturity: uint`, `interest-rate: uint`, `total-supply: uint` | `ok: bond-id` | Create a new bond series |
| `buy-bond` | `bond-id: uint`, `amount: uint` | `ok: amount` | Purchase bond tokens with STX |
| `distribute-yield` | `bond-id: uint`, `yield-amount: uint` | `ok: string` | Deposit yield for bond holders |
| `redeem-bond` | `bond-id: uint` | `ok: payout` | Redeem bond after maturity |
| `close-bond` | `bond-id: uint` | `ok: bool` | Close bond for new purchases |
| `set-admin` | `new-admin: principal` | `ok: principal` | Update admin address (admin-only) |

## Data Structures

### Bonds Map
```clarity
{
  bond-id: uint,
  project-id: uint,
  issuer: principal,
  maturity: uint,
  interest-rate: uint,      ;; as percentage (0-100)
  total-supply: uint,       ;; in microSTX
  raised: uint,             ;; total STX raised
  active: bool              ;; accepting purchases
}
```

### Bond Holders Map
```clarity
{
  bond-id: uint,
  holder: principal,
  amount: uint,             ;; STX invested
  redeemed: bool,           ;; redemption status
  interest: uint            ;; accrued interest
}
```

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Invalid total supply (must be > 0) |
| u101 | Invalid maturity (must be in future) |
| u200 | Bond not found |
| u202 | Bond not active |
| u203 | Invalid purchase amount |
| u204 | Exceeds total supply |
| u300-u303 | Yield distribution errors |
| u400-u405 | Redemption errors |
| u500-u502 | Administrative errors |
| u600 | Unauthorized admin action |

## Network Support

- Stacks Mainnet
- Stacks Testnet

## Testing

Run tests with:

```bash
npm run test
```

For coverage and cost reports:

```bash
npm run test:report
```

Watch mode for development:

```bash
npm run test:watch
```

See bondfi.test.ts for test examples.

## Development

This project uses:
- **Clarity 3** - Smart contract language
- **Vitest** - Testing framework
- **Clarinet SDK** - Stacks development environment

### Project Structure

```
contracts/          # Clarity smart contracts
tests/              # TypeScript test files
settings/           # Network configuration
```

