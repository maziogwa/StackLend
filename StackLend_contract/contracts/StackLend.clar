;; title: StackLend
;; version: 1.0.0
;; summary: A peer-to-peer lending platform for STX with collateralized borrowing
;; description: StackLend allows users to lend STX and earn interest, while borrowers can deposit collateral to borrow STX

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-loan-not-found (err u102))
(define-constant err-loan-already-exists (err u103))
(define-constant err-insufficient-collateral (err u104))
(define-constant err-loan-not-active (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-insufficient-liquidity (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-collateral-ratio-too-low (err u109))

;; Minimum collateral ratio: 150% (represented as 150)
(define-constant min-collateral-ratio u150)

;; Interest rate: 10% APR (represented as 1000 basis points)
(define-constant interest-rate-bps u1000)

;; data vars
(define-data-var total-liquidity uint u0)
(define-data-var total-borrowed uint u0)
(define-data-var loan-nonce uint u0)

;; data maps

;; Lender deposits: tracks how much STX each lender has deposited
(define-map lender-deposits principal uint)

;; Lender interest earned: tracks accrued interest for lenders
(define-map lender-interest principal uint)

;; Loan details
(define-map loans
    uint
    {
        borrower: principal,
        lender: (optional principal),
        principal-amount: uint,
        collateral-amount: uint,
        interest-amount: uint,
        start-block: uint,
        duration-blocks: uint,
        is-active: bool,
        is-repaid: bool
    }
)

;; Borrower active loans: maps borrower to their loan IDs
(define-map borrower-loans principal (list 10 uint))

;; Collateral balances for each borrower
(define-map collateral-balances principal uint)

;; public functions

;; Lender deposits STX into the lending pool
(define-public (deposit-liquidity (amount uint))
    (let
        (
            (current-deposit (default-to u0 (map-get? lender-deposits tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set lender-deposits tx-sender (+ current-deposit amount))
        (var-set total-liquidity (+ (var-get total-liquidity) amount))
        (ok amount)
    )
)

;; Lender withdraws STX from the lending pool
(define-public (withdraw-liquidity (amount uint))
    (let
        (
            (current-deposit (default-to u0 (map-get? lender-deposits tx-sender)))
            (available-liquidity (- (var-get total-liquidity) (var-get total-borrowed)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-deposit amount) err-insufficient-balance)
        (asserts! (>= available-liquidity amount) err-insufficient-liquidity)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set lender-deposits tx-sender (- current-deposit amount))
        (var-set total-liquidity (- (var-get total-liquidity) amount))
        (ok amount)
    )
)

;; Borrower deposits collateral (simulated with STX for this version)
(define-public (deposit-collateral (amount uint))
    (let
        (
            (current-collateral (default-to u0 (map-get? collateral-balances tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set collateral-balances tx-sender (+ current-collateral amount))
        (ok amount)
    )
)

;; Borrower withdraws excess collateral (only if not being used for loans)
(define-public (withdraw-collateral (amount uint))
    (let
        (
            (current-collateral (default-to u0 (map-get? collateral-balances tx-sender)))
            (active-loans (default-to (list) (map-get? borrower-loans tx-sender)))
            (total-collateral-required (calculate-total-collateral-required active-loans))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-collateral amount) err-insufficient-balance)
        (asserts! (>= (- current-collateral amount) total-collateral-required) err-collateral-ratio-too-low)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set collateral-balances tx-sender (- current-collateral amount))
        (ok amount)
    )
)

;; Create a loan request
(define-public (create-loan (principal-amount uint) (duration-blocks uint))
    (let
        (
            (loan-id (+ (var-get loan-nonce) u1))
            (collateral-balance (default-to u0 (map-get? collateral-balances tx-sender)))
            (required-collateral (/ (* principal-amount min-collateral-ratio) u100))
            (interest-amount (calculate-interest principal-amount duration-blocks))
            (available-liquidity (- (var-get total-liquidity) (var-get total-borrowed)))
        )
        (asserts! (> principal-amount u0) err-invalid-amount)
        (asserts! (> duration-blocks u0) err-invalid-amount)
        (asserts! (>= collateral-balance required-collateral) err-insufficient-collateral)
        (asserts! (>= available-liquidity principal-amount) err-insufficient-liquidity)

        ;; Create loan record
        (map-set loans loan-id {
            borrower: tx-sender,
            lender: none,
            principal-amount: principal-amount,
            collateral-amount: required-collateral,
            interest-amount: interest-amount,
            start-block: stacks-block-height,
            duration-blocks: duration-blocks,
            is-active: true,
            is-repaid: false
        })

        ;; Update borrower's active loans
        (let
            (
                (current-loans (default-to (list) (map-get? borrower-loans tx-sender)))
            )
            (map-set borrower-loans tx-sender (unwrap-panic (as-max-len? (append current-loans loan-id) u10)))
        )

        ;; Transfer borrowed amount to borrower
        (try! (as-contract (stx-transfer? principal-amount tx-sender tx-sender)))

        ;; Update total borrowed
        (var-set total-borrowed (+ (var-get total-borrowed) principal-amount))
        (var-set loan-nonce loan-id)

        (ok loan-id)
    )
)

;; Repay a loan
(define-public (repay-loan (loan-id uint))
    (let
        (
            (loan (unwrap! (map-get? loans loan-id) err-loan-not-found))
            (repayment-amount (+ (get principal-amount loan) (get interest-amount loan)))
        )
        (asserts! (is-eq (get borrower loan) tx-sender) err-unauthorized)
        (asserts! (get is-active loan) err-loan-not-active)
        (asserts! (not (get is-repaid loan)) err-loan-not-active)

        ;; Transfer repayment to contract
        (try! (stx-transfer? repayment-amount tx-sender (as-contract tx-sender)))

        ;; Release collateral back to borrower's available balance
        (let
            (
                (current-collateral (default-to u0 (map-get? collateral-balances tx-sender)))
            )
            (map-set collateral-balances tx-sender (+ current-collateral (get collateral-amount loan)))
        )

        ;; Update loan status
        (map-set loans loan-id (merge loan {
            is-active: false,
            is-repaid: true
        }))

        ;; Update total borrowed
        (var-set total-borrowed (- (var-get total-borrowed) (get principal-amount loan)))

        ;; Distribute interest to lenders (simplified: proportional to their deposits)
        ;; In production, this would be more sophisticated

        (ok repayment-amount)
    )
)

;; Liquidate a loan if collateral ratio falls below minimum or loan is overdue
(define-public (liquidate-loan (loan-id uint))
    (let
        (
            (loan (unwrap! (map-get? loans loan-id) err-loan-not-found))
            (is-overdue (> stacks-block-height (+ (get start-block loan) (get duration-blocks loan))))
        )
        (asserts! (get is-active loan) err-loan-not-active)
        (asserts! is-overdue err-unauthorized)

        ;; Seize collateral and use it to cover the loan
        ;; In production, collateral would be sold to cover the debt
        (map-set loans loan-id (merge loan {
            is-active: false,
            is-repaid: false
        }))

        ;; Update total borrowed
        (var-set total-borrowed (- (var-get total-borrowed) (get principal-amount loan)))

        (ok loan-id)
    )
)

;; Claim accrued interest (simplified version)
(define-public (claim-interest)
    (let
        (
            (interest (default-to u0 (map-get? lender-interest tx-sender)))
        )
        (asserts! (> interest u0) err-insufficient-balance)
        (try! (as-contract (stx-transfer? interest tx-sender tx-sender)))
        (map-set lender-interest tx-sender u0)
        (ok interest)
    )
)

;; read only functions

;; Get lender deposit balance
(define-read-only (get-lender-deposit (lender principal))
    (ok (default-to u0 (map-get? lender-deposits lender)))
)

;; Get lender interest balance
(define-read-only (get-lender-interest (lender principal))
    (ok (default-to u0 (map-get? lender-interest lender)))
)

;; Get collateral balance
(define-read-only (get-collateral-balance (borrower principal))
    (ok (default-to u0 (map-get? collateral-balances borrower)))
)

;; Get loan details
(define-read-only (get-loan (loan-id uint))
    (ok (map-get? loans loan-id))
)

;; Get borrower's active loans
(define-read-only (get-borrower-loans (borrower principal))
    (ok (default-to (list) (map-get? borrower-loans borrower)))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    (ok {
        total-liquidity: (var-get total-liquidity),
        total-borrowed: (var-get total-borrowed),
        available-liquidity: (- (var-get total-liquidity) (var-get total-borrowed)),
        total-loans: (var-get loan-nonce)
    })
)

;; Calculate interest based on principal and duration
(define-read-only (calculate-interest (principal-amount uint) (duration-blocks uint))
    ;; Simple interest calculation: (principal * rate * time) / (10000 * blocks-per-year)
    ;; Assuming ~52,560 blocks per year (10 min per block)
    (/ (* (* principal-amount interest-rate-bps) duration-blocks) (* u10000 u52560))
)

;; Calculate required collateral for a loan amount
(define-read-only (get-required-collateral (principal-amount uint))
    (ok (/ (* principal-amount min-collateral-ratio) u100))
)

;; private functions

;; Calculate total collateral required for all active loans
(define-private (calculate-total-collateral-required (loan-ids (list 10 uint)))
    (fold calculate-loan-collateral loan-ids u0)
)

;; Helper function to sum up collateral requirements
(define-private (calculate-loan-collateral (loan-id uint) (total uint))
    (match (map-get? loans loan-id)
        loan (if (get is-active loan)
                (+ total (get collateral-amount loan))
                total)
        total
    )
)
