;; Decentralized Exchange Protocol

;; Exchange Administration
(define-constant exchange-operator tx-sender)
(define-constant exc-err-unauthorized (err u400))
(define-constant exc-err-insufficient-funds (err u401))
(define-constant exc-err-invalid-amount (err u402))
(define-constant exc-err-slippage-limit (err u403))
(define-constant exc-err-wrong-token (err u404))
(define-constant exc-err-transaction-failed (err u405))
(define-constant exc-err-pair-exists (err u406))
(define-constant exc-err-pair-not-found (err u407))

;; Trading Pair Balances
(define-data-var primary-currency-balance uint u0)
(define-data-var secondary-currency-balance uint u0)
(define-data-var exchange-tokens-circulating uint u0)
(define-data-var trading-pair-active bool false)

;; Secondary Currency Contract
(define-data-var secondary-currency-contract principal .token)

;; Exchange Participant Balances
(define-map exchange-balances principal uint)

;; Trading Session Records
(define-map trading-sessions 
  { session-id: uint }
  { 
    trader: principal,
    primary-deposited: uint,
    secondary-withdrawn: uint,
    primary-withdrawn: uint,
    secondary-deposited: uint,
    session-block: uint
  }
)

(define-data-var session-counter uint u0)

;; Token Standard Interface
(define-trait exchange-token
  (
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    (get-name () (response (string-ascii 32) uint))
    (get-symbol () (response (string-ascii 32) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

;; Calculation Utilities

;; Choose minimum value
(define-private (choose-min (val1 uint) (val2 uint))
  (if (< val1 val2) val1 val2))

;; Exchange Information Queries

(define-read-only (get-pair-balances)
  {
    primary-balance: (var-get primary-currency-balance),
    secondary-balance: (var-get secondary-currency-balance)
  }
)

(define-read-only (get-trader-balance (trader principal))
  (default-to u0 (map-get? exchange-balances trader))
)

(define-read-only (get-circulating-tokens)
  (var-get exchange-tokens-circulating)
)

(define-read-only (is-pair-active)
  (var-get trading-pair-active)
)

(define-read-only (get-secondary-token-contract)
  (var-get secondary-currency-contract)
)

;; Exchange Rate Calculations (0.3% fee model)
(define-read-only (calculate-exchange-rate (input-qty uint) (input-balance uint) (output-balance uint))
  (if (or (is-eq input-qty u0) (is-eq input-balance u0) (is-eq output-balance u0))
    u0
    (let (
      (adjusted-input (* input-qty u997))
      (rate-numerator (* adjusted-input output-balance))
      (rate-denominator (+ (* input-balance u1000) adjusted-input))
    )
    (/ rate-numerator rate-denominator)))
)

(define-read-only (calculate-required-input (output-qty uint) (input-balance uint) (output-balance uint))
  (if (or (is-eq output-qty u0) (is-eq input-balance u0) (is-eq output-balance u0))
    u0
    (let (
      (rate-numerator (* (* input-balance output-qty) u1000))
      (rate-denominator (* (- output-balance output-qty) u997))
    )
    (+ (/ rate-numerator rate-denominator) u1)))
)

(define-read-only (calculate-proportion (amount uint) (balance uint) (paired-balance uint))
  (if (is-eq balance u0)
    u0
    (/ (* amount paired-balance) balance))
)

;; Exchange Operations

(define-public (launch-trading-pair (token-contract <exchange-token>) (primary-deposit uint) (secondary-deposit uint))
  (let (
    (initial-tokens (choose-min primary-deposit secondary-deposit))
  )
    (asserts! (not (var-get trading-pair-active)) exc-err-pair-exists)
    (asserts! (> primary-deposit u0) exc-err-invalid-amount)
    (asserts! (> secondary-deposit u0) exc-err-invalid-amount)
    (asserts! (> initial-tokens u0) exc-err-insufficient-funds)
    
    (var-set secondary-currency-contract (contract-of token-contract))
    
    (try! (contract-call? token-contract transfer secondary-deposit tx-sender (as-contract tx-sender) none))
    
    (var-set primary-currency-balance primary-deposit)
    (var-set secondary-currency-balance secondary-deposit)
    (var-set exchange-tokens-circulating initial-tokens)
    (var-set trading-pair-active true)
    
    (map-set exchange-balances tx-sender initial-tokens)
    
    (ok initial-tokens)
  )
)

(define-public (deposit-liquidity (token-contract <exchange-token>) (primary-amount uint) (secondary-amount uint) (min-tokens uint))
  (let (
    (current-primary-balance (var-get primary-currency-balance))
    (current-secondary-balance (var-get secondary-currency-balance))
    (current-token-supply (var-get exchange-tokens-circulating))
    (tokens-issued (choose-min 
                    (/ (* primary-amount current-token-supply) current-primary-balance)
                    (/ (* secondary-amount current-token-supply) current-secondary-balance)))
    (current-trader-balance (get-trader-balance tx-sender))
  )
    (asserts! (var-get trading-pair-active) exc-err-pair-not-found)
    (asserts! (is-eq (contract-of token-contract) (var-get secondary-currency-contract)) exc-err-wrong-token)
    (asserts! (> primary-amount u0) exc-err-invalid-amount)
    (asserts! (> secondary-amount u0) exc-err-invalid-amount)
    (asserts! (>= tokens-issued min-tokens) exc-err-slippage-limit)
    
    (try! (contract-call? token-contract transfer secondary-amount tx-sender (as-contract tx-sender) none))
    
    (var-set primary-currency-balance (+ current-primary-balance primary-amount))
    (var-set secondary-currency-balance (+ current-secondary-balance secondary-amount))
    (var-set exchange-tokens-circulating (+ current-token-supply tokens-issued))
    
    (map-set exchange-balances tx-sender (+ current-trader-balance tokens-issued))
    
    (ok tokens-issued)
  )
)

(define-public (withdraw-liquidity (token-contract <exchange-token>) (token-amount uint) (min-primary uint) (min-secondary uint))
  (let (
    (current-primary-balance (var-get primary-currency-balance))
    (current-secondary-balance (var-get secondary-currency-balance))
    (current-token-supply (var-get exchange-tokens-circulating))
    (current-trader-balance (get-trader-balance tx-sender))
    (primary-withdrawal (/ (* token-amount current-primary-balance) current-token-supply))
    (secondary-withdrawal (/ (* token-amount current-secondary-balance) current-token-supply))
  )
    (asserts! (var-get trading-pair-active) exc-err-pair-not-found)
    (asserts! (is-eq (contract-of token-contract) (var-get secondary-currency-contract)) exc-err-wrong-token)
    (asserts! (> token-amount u0) exc-err-invalid-amount)
    (asserts! (>= current-trader-balance token-amount) exc-err-insufficient-funds)
    (asserts! (>= primary-withdrawal min-primary) exc-err-slippage-limit)
    (asserts! (>= secondary-withdrawal min-secondary) exc-err-slippage-limit)
    
    (var-set primary-currency-balance (- current-primary-balance primary-withdrawal))
    (var-set secondary-currency-balance (- current-secondary-balance secondary-withdrawal))
    (var-set exchange-tokens-circulating (- current-token-supply token-amount))
    
    (map-set exchange-balances tx-sender (- current-trader-balance token-amount))
    
    (try! (as-contract (stx-transfer? primary-withdrawal tx-sender tx-sender)))
    (try! (as-contract (contract-call? token-contract transfer secondary-withdrawal tx-sender tx-sender none)))
    
    (ok { primary: primary-withdrawal, secondary: secondary-withdrawal })
  )
)

(define-public (trade-primary-for-secondary (token-contract <exchange-token>) (primary-input uint) (min-secondary uint))
  (let (
    (current-primary-balance (var-get primary-currency-balance))
    (current-secondary-balance (var-get secondary-currency-balance))
    (secondary-output (calculate-exchange-rate primary-input current-primary-balance current-secondary-balance))
    (session-id (var-get session-counter))
  )
    (asserts! (var-get trading-pair-active) exc-err-pair-not-found)
    (asserts! (is-eq (contract-of token-contract) (var-get secondary-currency-contract)) exc-err-wrong-token)
    (asserts! (> primary-input u0) exc-err-invalid-amount)
    (asserts! (>= secondary-output min-secondary) exc-err-slippage-limit)
    (asserts! (< secondary-output current-secondary-balance) exc-err-insufficient-funds)
    
    (var-set primary-currency-balance (+ current-primary-balance primary-input))
    (var-set secondary-currency-balance (- current-secondary-balance secondary-output))
    
    (try! (as-contract (contract-call? token-contract transfer secondary-output tx-sender tx-sender none)))
    
    (map-set trading-sessions 
      { session-id: session-id }
      { 
        trader: tx-sender,
        primary-deposited: primary-input,
        secondary-withdrawn: secondary-output,
        primary-withdrawn: u0,
        secondary-deposited: u0,
        session-block: block-height
      }
    )
    (var-set session-counter (+ session-id u1))
    
    (ok secondary-output)
  )
)

(define-public (trade-secondary-for-primary (token-contract <exchange-token>) (secondary-input uint) (min-primary uint))
  (let (
    (current-primary-balance (var-get primary-currency-balance))
    (current-secondary-balance (var-get secondary-currency-balance))
    (primary-output (calculate-exchange-rate secondary-input current-secondary-balance current-primary-balance))
    (session-id (var-get session-counter))
  )
    (asserts! (var-get trading-pair-active) exc-err-pair-not-found)
    (asserts! (is-eq (contract-of token-contract) (var-get secondary-currency-contract)) exc-err-wrong-token)
    (asserts! (> secondary-input u0) exc-err-invalid-amount)
    (asserts! (>= primary-output min-primary) exc-err-slippage-limit)
    (asserts! (< primary-output current-primary-balance) exc-err-insufficient-funds)
    
    (try! (contract-call? token-contract transfer secondary-input tx-sender (as-contract tx-sender) none))
    
    (var-set primary-currency-balance (- current-primary-balance primary-output))
    (var-set secondary-currency-balance (+ current-secondary-balance secondary-input))
    
    (try! (as-contract (stx-transfer? primary-output tx-sender tx-sender)))
    
    (map-set trading-sessions 
      { session-id: session-id }
      { 
        trader: tx-sender,
        primary-deposited: u0,
        secondary-withdrawn: u0,
        primary-withdrawn: primary-output,
        secondary-deposited: secondary-input,
        session-block: block-height
      }
    )
    (var-set session-counter (+ session-id u1))
    
    (ok primary-output)
  )
)