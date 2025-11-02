(define-fungible-token btc-stable)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-collateral (err u101))
(define-constant err-vault-not-found (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-undercollateralized (err u105))
(define-constant err-liquidation-not-allowed (err u106))
(define-constant err-oracle-not-set (err u107))
(define-constant err-invalid-price (err u108))
(define-constant err-vault-exists (err u109))

(define-constant collateral-ratio u150)
(define-constant liquidation-ratio u120)
(define-constant liquidation-penalty u10)
(define-constant stability-fee-rate u2)

(define-data-var btc-price uint u40000)
(define-data-var total-collateral uint u0)
(define-data-var total-debt uint u0)
(define-data-var oracle-address (optional principal) none)
(define-data-var vault-id-nonce uint u0)

(define-map vaults
  { vault-id: uint }
  {
    owner: principal,
    collateral: uint,
    debt: uint,
    last-update: uint,
    is-active: bool
  }
)

(define-map user-vaults
  { user: principal }
  { vault-id: uint }
)

(define-map liquidation-history
  { vault-id: uint, timestamp: uint }
  {
    liquidator: principal,
    collateral-seized: uint,
    debt-cleared: uint
  }
)

(define-private (calculate-collateral-value (collateral uint))
  (/ (* collateral (var-get btc-price)) u100000000)
)

(define-private (calculate-required-collateral (debt uint))
  (/ (* debt collateral-ratio) u100)
)

(define-private (calculate-stability-fee (debt uint) (blocks-elapsed uint))
  (/ (* (* debt stability-fee-rate) blocks-elapsed) u10000)
)

(define-private (is-vault-safe (collateral uint) (debt uint))
  (let
    (
      (collateral-value (calculate-collateral-value collateral))
      (required-collateral (calculate-required-collateral debt))
    )
    (>= collateral-value required-collateral)
  )
)

(define-private (is-vault-liquidatable (collateral uint) (debt uint))
  (let
    (
      (collateral-value (calculate-collateral-value collateral))
      (liquidation-threshold (/ (* debt liquidation-ratio) u100))
    )
    (< collateral-value liquidation-threshold)
  )
)

(define-public (set-oracle (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set oracle-address (some new-oracle))
    (ok true)
  )
)

(define-public (update-btc-price (new-price uint))
  (begin
    (asserts! (is-some (var-get oracle-address)) err-oracle-not-set)
    (asserts! (is-eq tx-sender (unwrap-panic (var-get oracle-address))) err-owner-only)
    (asserts! (> new-price u0) err-invalid-price)
    (var-set btc-price new-price)
    (ok true)
  )
)

(define-public (create-vault)
  (let
    (
      (new-vault-id (+ (var-get vault-id-nonce) u1))
      (existing-vault (map-get? user-vaults { user: tx-sender }))
    )
    (asserts! (is-none existing-vault) err-vault-exists)
    (map-set vaults
      { vault-id: new-vault-id }
      {
        owner: tx-sender,
        collateral: u0,
        debt: u0,
        last-update: stacks-block-height,
        is-active: true
      }
    )
    (map-set user-vaults
      { user: tx-sender }
      { vault-id: new-vault-id }
    )
    (var-set vault-id-nonce new-vault-id)
    (ok new-vault-id)
  )
)

(define-public (deposit-collateral (vault-id uint) (amount uint))
  (let
    (
      (vault (unwrap! (map-get? vaults { vault-id: vault-id }) err-vault-not-found))
    )
    (asserts! (is-eq (get owner vault) tx-sender) err-owner-only)
    (asserts! (get is-active vault) err-vault-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set vaults
      { vault-id: vault-id }
      (merge vault {
        collateral: (+ (get collateral vault) amount),
        last-update: stacks-block-height
      })
    )
    (var-set total-collateral (+ (var-get total-collateral) amount))
    (ok true)
  )
)

(define-public (withdraw-collateral (vault-id uint) (amount uint))
  (let
    (
      (vault (unwrap! (map-get? vaults { vault-id: vault-id }) err-vault-not-found))
      (new-collateral (- (get collateral vault) amount))
    )
    (asserts! (is-eq (get owner vault) tx-sender) err-owner-only)
    (asserts! (get is-active vault) err-vault-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get collateral vault) amount) err-insufficient-collateral)
    (asserts! (is-vault-safe new-collateral (get debt vault)) err-undercollateralized)
    (try! (as-contract (stx-transfer? amount tx-sender (get owner vault))))
    (map-set vaults
      { vault-id: vault-id }
      (merge vault {
        collateral: new-collateral,
        last-update: stacks-block-height
      })
    )
    (var-set total-collateral (- (var-get total-collateral) amount))
    (ok true)
  )
)

(define-public (mint-stablecoin (vault-id uint) (amount uint))
  (let
    (
      (vault (unwrap! (map-get? vaults { vault-id: vault-id }) err-vault-not-found))
      (blocks-elapsed (- stacks-block-height (get last-update vault)))
      (accrued-fee (calculate-stability-fee (get debt vault) blocks-elapsed))
      (new-debt (+ (+ (get debt vault) amount) accrued-fee))
    )
    (asserts! (is-eq (get owner vault) tx-sender) err-owner-only)
    (asserts! (get is-active vault) err-vault-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-vault-safe (get collateral vault) new-debt) err-insufficient-collateral)
    (try! (ft-mint? btc-stable amount tx-sender))
    (map-set vaults
      { vault-id: vault-id }
      (merge vault {
        debt: new-debt,
        last-update: stacks-block-height
      })
    )
    (var-set total-debt (+ (var-get total-debt) amount))
    (ok true)
  )
)

(define-public (burn-stablecoin (vault-id uint) (amount uint))
  (let
    (
      (vault (unwrap! (map-get? vaults { vault-id: vault-id }) err-vault-not-found))
      (blocks-elapsed (- stacks-block-height (get last-update vault)))
      (accrued-fee (calculate-stability-fee (get debt vault) blocks-elapsed))
      (total-debt-with-fee (+ (get debt vault) accrued-fee))
      (new-debt (- total-debt-with-fee amount))
    )
    (asserts! (is-eq (get owner vault) tx-sender) err-owner-only)
    (asserts! (get is-active vault) err-vault-not-found)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= total-debt-with-fee amount) err-insufficient-balance)
    (try! (ft-burn? btc-stable amount tx-sender))
    (map-set vaults
      { vault-id: vault-id }
      (merge vault {
        debt: new-debt,
        last-update: stacks-block-height
      })
    )
    (var-set total-debt (- (var-get total-debt) amount))
    (ok true)
  )
)

(define-public (liquidate-vault (vault-id uint))
  (let
    (
      (vault (unwrap! (map-get? vaults { vault-id: vault-id }) err-vault-not-found))
      (collateral (get collateral vault))
      (debt (get debt vault))
      (penalty-amount (/ (* collateral liquidation-penalty) u100))
      (liquidator-reward penalty-amount)
      (remaining-collateral (- collateral penalty-amount))
    )
    (asserts! (get is-active vault) err-vault-not-found)
    (asserts! (> debt u0) err-liquidation-not-allowed)
    (asserts! (is-vault-liquidatable collateral debt) err-liquidation-not-allowed)
    (try! (ft-burn? btc-stable debt tx-sender))
    (try! (as-contract (stx-transfer? liquidator-reward tx-sender tx-sender)))
    (try! (as-contract (stx-transfer? remaining-collateral tx-sender (get owner vault))))
    (map-set vaults
      { vault-id: vault-id }
      (merge vault {
        collateral: u0,
        debt: u0,
        is-active: false,
        last-update: stacks-block-height
      })
    )
    (map-set liquidation-history
      { vault-id: vault-id, timestamp: stacks-block-height }
      {
        liquidator: tx-sender,
        collateral-seized: penalty-amount,
        debt-cleared: debt
      }
    )
    (var-set total-collateral (- (var-get total-collateral) collateral))
    (var-set total-debt (- (var-get total-debt) debt))
    (ok true)
  )
)

(define-read-only (get-vault (vault-id uint))
  (map-get? vaults { vault-id: vault-id })
)

(define-read-only (get-user-vault (user principal))
  (map-get? user-vaults { user: user })
)

(define-read-only (get-btc-price)
  (ok (var-get btc-price))
)

(define-read-only (get-collateral-ratio)
  (ok collateral-ratio)
)

(define-read-only (get-total-collateral)
  (ok (var-get total-collateral))
)

(define-read-only (get-total-debt)
  (ok (var-get total-debt))
)

(define-read-only (get-vault-health (vault-id uint))
  (let
    (
      (vault (unwrap! (map-get? vaults { vault-id: vault-id }) err-vault-not-found))
      (collateral-value (calculate-collateral-value (get collateral vault)))
      (debt (get debt vault))
    )
    (if (is-eq debt u0)
      (ok u0)
      (ok (/ (* collateral-value u100) debt))
    )
  )
)

(define-read-only (get-liquidation-history (vault-id uint) (timestamp uint))
  (map-get? liquidation-history { vault-id: vault-id, timestamp: timestamp })
)

(define-read-only (get-balance (account principal))
  (ok (ft-get-balance btc-stable account))
)

