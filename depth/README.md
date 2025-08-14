# Flow

**Flow** is a Clarity smart contract implementing a **decentralized exchange protocol** with traditional trading terminology.  
It enables creation of trading pairs, liquidity provisioning, automated pricing, and trade execution between a primary currency (STX) and a secondary SIP-010 token.

---

## Features

- **Trading Pair Creation**
  - Launch a new market between STX and any SIP-010 compliant token.
  - Set initial reserves and activate the pair for trading.

- **Liquidity Provision**
  - Deposit STX and tokens in proportion to current reserves.
  - Receive exchange tokens representing your liquidity share.

- **Liquidity Redemption**
  - Burn your exchange tokens to withdraw proportional STX and token reserves.
  - Enforces slippage limits to protect liquidity providers.

- **Trading**
  - Swap STX for tokens or tokens for STX.
  - 0.3% trading fee baked into price formula.
  - Slippage protection to ensure fair execution.

- **On-chain Transparency**
  - Full trade session logging with trader address, amounts, and block height.
  - Track participant balances and total circulating exchange tokens.

---

## Contract Structure

- **State Variables**
  - `primary-currency-balance` — STX reserve.
  - `secondary-currency-balance` — Token reserve.
  - `exchange-tokens-circulating` — Liquidity share tokens in circulation.
  - `trading-pair-active` — Boolean flag for active market.
  - `secondary-currency-contract` — SIP-010 token contract principal.

- **Maps**
  - `exchange-balances` — Tracks liquidity share ownership.
  - `trading-sessions` — Records all executed trades.

- **Interfaces**
  - `<exchange-token>` — Standard SIP-010 token interface for secondary asset.

---

## Price Model

Flow uses a **constant product AMM formula** with a 0.3% fee:

# Flow

**Flow** is a Clarity smart contract implementing a **decentralized exchange protocol** with traditional trading terminology.  
It enables creation of trading pairs, liquidity provisioning, automated pricing, and trade execution between a primary currency (STX) and a secondary SIP-010 token.

---

## Features

- **Trading Pair Creation**
  - Launch a new market between STX and any SIP-010 compliant token.
  - Set initial reserves and activate the pair for trading.

- **Liquidity Provision**
  - Deposit STX and tokens in proportion to current reserves.
  - Receive exchange tokens representing your liquidity share.

- **Liquidity Redemption**
  - Burn your exchange tokens to withdraw proportional STX and token reserves.
  - Enforces slippage limits to protect liquidity providers.

- **Trading**
  - Swap STX for tokens or tokens for STX.
  - 0.3% trading fee baked into price formula.
  - Slippage protection to ensure fair execution.

- **On-chain Transparency**
  - Full trade session logging with trader address, amounts, and block height.
  - Track participant balances and total circulating exchange tokens.

---

## Contract Structure

- **State Variables**
  - `primary-currency-balance` — STX reserve.
  - `secondary-currency-balance` — Token reserve.
  - `exchange-tokens-circulating` — Liquidity share tokens in circulation.
  - `trading-pair-active` — Boolean flag for active market.
  - `secondary-currency-contract` — SIP-010 token contract principal.

- **Maps**
  - `exchange-balances` — Tracks liquidity share ownership.
  - `trading-sessions` — Records all executed trades.

- **Interfaces**
  - `<exchange-token>` — Standard SIP-010 token interface for secondary asset.

---

## Price Model

Flow uses a **constant product AMM formula** with a 0.3% fee:

