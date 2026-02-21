# MIPS Token

A Solidity project built with [Foundry](https://book.getfoundry.sh/) featuring an ERC-20 token with a burn tax and a minimal AMM (Automated Market Maker).

---

## Contracts

### `MipsToken` (`src/MipsToken.sol`)

ERC-20 token with a **2% burn tax** applied on every transfer.

| Property | Value |
|---|---|
| Name | MipsToken |
| Symbol | MIPS |
| Initial Supply | 1,000,000 MIPS |
| Burn Tax | 2% per transfer |

- The burn tax is applied on the sender side: 2% of the transferred amount is burned, and the remaining 98% reaches the recipient.
- Specific addresses (e.g. AMM contracts) can be excluded from the tax by the owner via `setExcludedFromTax(address, bool)`.
- Mints and burns are not taxed.

### `SimpleAMM` (`src/SimpleAMM.sol`)

A constant-product AMM (`x * y = k`) for ETH ↔ MIPS swaps.

- **0.3% swap fee** on all trades.
- Slippage protection via `minTokensOut` / `minEthOut` parameters.
- LP shares are issued proportionally to liquidity provided.
- Direct ETH transfers are rejected — use `addLiquidity` instead.

**Key functions:**

| Function | Description |
|---|---|
| `addLiquidity(tokenAmount)` | Deposit ETH + tokens, receive LP shares |
| `removeLiquidity(shares)` | Burn LP shares, receive ETH + tokens |
| `swapEthForTokens(minTokensOut)` | Swap ETH for MIPS with slippage protection |
| `swapTokensForEth(tokenAmount, minEthOut)` | Swap MIPS for ETH with slippage protection |
| `getAmountOut(amountIn, reserveIn, reserveOut)` | Preview swap output off-chain |
| `getReserves()` | Returns current ETH and token reserves |

---

## Getting Started

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)

### Install dependencies

```shell
make install
```

### Build

```shell
make build
```

### Test

```shell
make test
```

Run a specific test with verbose output:

```shell
make test-match TEST=test_HighSlippage
```

### Gas report

```shell
make gas
```

### Format

```shell
make fmt
```

---

## Deployment

### Local (Anvil)

Start a local node in one terminal:

```shell
make anvil
```

Deploy contracts only (no initial liquidity):

```shell
make deploy-local
```

Deploy with initial liquidity (10 ETH + 500,000 MIPS):

```shell
make deploy-amm
```

Both `deploy-local` and `deploy-amm` use the default Anvil account `0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266` (10,000 ETH).

### External network

Set your private key and run the script directly:

```shell
PRIVATE_KEY=<your_private_key> forge script script/Deploy.s.sol \
  --rpc-url <rpc_url> --broadcast
```

---

## Test Coverage

19 tests across two categories:

**MipsToken**
- Burn tax applied correctly on transfers
- Total supply decreases after burn
- Zero transfers do not trigger tax
- AMM excluded from tax receives full amount
- Non-owner cannot call `setExcludedFromTax`

**SimpleAMM**
- Add / remove liquidity
- ETH → token swap with slippage protection
- Token → ETH swap with slippage protection
- Slippage exceeded reverts
- Constant product invariant (`k` never decreases)
- LP shares proportional between providers
- `getAmountOut` matches actual swap output
- Reverts on zero ETH swap, excess share removal, direct ETH transfer

---

## Project Structure

```
src/
  MipsToken.sol       # ERC-20 with burn tax
  SimpleAMM.sol       # Constant-product AMM
script/
  Deploy.s.sol        # Deploy token + AMM
  DeploySimpleAMM.sol # Deploy with initial liquidity
test/
  Integration.t.sol   # Full integration test suite
Makefile              # Common dev commands
foundry.toml          # Foundry config
```

---

## License

MIT

