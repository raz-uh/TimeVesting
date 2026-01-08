# Time Vesting Contract

A Solidity smart contract for time-based vesting of ERC20 tokens. The payer deposits tokens into the contract, and the beneficiary can withdraw vested portions linearly over a specified number of days.

## Features

- **Time-Based Vesting**: Tokens vest linearly over n days (approximately 1/n of total deposit per day).
- **ERC20 Compatible**: Works with any ERC20 token.
- **Multiple Deposits**: Supports additional deposits from the payer, adjusting the vesting schedule accordingly.
- **Access Controls**: Only the designated payer can deposit, and only the beneficiary can release tokens.
- **Safe Transfers**: Uses OpenZeppelin's SafeERC20 for secure token handling.

## Contract Overview

### Constructor Parameters
- `token`: Address of the ERC20 token to be vested.
- `beneficiary`: Address that can release vested tokens.
- `payer`: Address that can deposit tokens.
- `durationDays`: Number of days for the vesting period.

### Key Functions
- `deposit(uint256 amount)`: Allows the payer to deposit tokens into the contract.
- `release()`: Allows the beneficiary to withdraw currently vested tokens.
- `vestedAmount()`: Returns the total amount of tokens vested so far.
- `releaseableAmount()`: Returns the amount of tokens available for release.

## Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation.html)

## Installation

Clone the repository:

```bash
git clone https://github.com/raz-uh/TimeVesting
cd vesting-contract
```

Install dependencies:

```bash
forge install
```

## Usage

### Build

```shell
forge build
```

### Test

Run the test suite:

```shell
forge test
```

### Deploy

Set environment variables for deployment (optional - defaults will be used for testing if not set):

```bash
export TOKEN_ADDRESS=0x...
export BENEFICIARY=0x...
export PAYER=0x...
export DURATION_DAYS=30
export PRIVATE_KEY=0x...
```

Deploy to a network:

```shell
forge script script/Time_Vesting.s.sol:TimeVestingScript --tc TimeVestingScript --rpc-url <your_rpc_url> --broadcast
```

If environment variables are not set, the script will deploy with default values suitable for testing (including a mock ERC20 token).

### Format

```shell
forge fmt
```

### Gas Snapshots

```shell
forge snapshot
```

## Foundry Documentation

For more information on Foundry, see the [official documentation](https://book.getfoundry.sh/).
