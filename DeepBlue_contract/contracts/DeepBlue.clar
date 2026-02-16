;; title: DeepBlue
;; version: 1.0.0
;; summary: Deep ocean exploration and marine technology sector derivatives platform
;; description: A decentralized platform for trading derivatives based on deep-sea exploration
;; missions and marine technology performance metrics

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-mission-closed (err u105))
(define-constant err-mission-active (err u106))
(define-constant err-invalid-depth (err u107))
(define-constant err-derivative-expired (err u108))
(define-constant err-already-settled (err u109))

;; Minimum depth in meters (1000m = 1km)
(define-constant min-depth u1000)
;; Maximum recordable depth (11000m = Mariana Trench depth)
(define-constant max-depth u11000)

;; data vars
(define-data-var mission-nonce uint u0)
(define-data-var derivative-nonce uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee

;; data maps

;; Exploration missions
(define-map missions
    uint
    {
        operator: principal,
        name: (string-ascii 64),
        target-depth: uint,
        actual-depth: uint,
        discoveries: uint,
        status: (string-ascii 20), ;; "active", "completed", "failed"
        funding-goal: uint,
        funding-raised: uint,
        start-block: uint,
        end-block: uint
    }
)

;; Mission funders
(define-map mission-funders
    { mission-id: uint, funder: principal }
    { amount: uint }
)

;; Derivatives - predict mission outcomes
(define-map derivatives
    uint
    {
        mission-id: uint,
        creator: principal,
        derivative-type: (string-ascii 20), ;; "depth", "discovery", "success"
        predicted-value: uint,
        strike-price: uint,
        expiry-block: uint,
        pool-amount: uint,
        is-settled: bool,
        settlement-value: uint
    }
)

;; Derivative positions
(define-map derivative-positions
    { derivative-id: uint, holder: principal }
    { shares: uint, entry-price: uint }
)

;; Technology advancement scores
(define-map tech-scores
    principal
    {
        total-missions: uint,
        successful-missions: uint,
        total-depth-reached: uint,
        total-discoveries: uint,
        reputation-score: uint
    }
)

;; public functions

;; Create a new exploration mission
(define-public (create-mission
    (name (string-ascii 64))
    (target-depth uint)
    (funding-goal uint)
    (duration uint))
    (let
        (
            (mission-id (var-get mission-nonce))
        )
        (asserts! (and (>= target-depth min-depth) (<= target-depth max-depth)) err-invalid-depth)
        (asserts! (> funding-goal u0) err-invalid-amount)
        (asserts! (> duration u0) err-invalid-amount)

        (map-set missions mission-id
            {
                operator: tx-sender,
                name: name,
                target-depth: target-depth,
                actual-depth: u0,
                discoveries: u0,
                status: "active",
                funding-goal: funding-goal,
                funding-raised: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height duration)
            }
        )

        ;; Initialize tech score if first mission
        (if (is-none (map-get? tech-scores tx-sender))
            (map-set tech-scores tx-sender
                {
                    total-missions: u1,
                    successful-missions: u0,
                    total-depth-reached: u0,
                    total-discoveries: u0,
                    reputation-score: u100
                }
            )
            (let
                (
                    (current-score (unwrap-panic (map-get? tech-scores tx-sender)))
                )
                (map-set tech-scores tx-sender
                    (merge current-score { total-missions: (+ (get total-missions current-score) u1) })
                )
            )
        )

        (var-set mission-nonce (+ mission-id u1))
        (ok mission-id)
    )
)

;; Fund a mission
(define-public (fund-mission (mission-id uint) (amount uint))
    (let
        (
            (mission (unwrap! (map-get? missions mission-id) err-not-found))
            (current-funding (default-to { amount: u0 }
                (map-get? mission-funders { mission-id: mission-id, funder: tx-sender })))
        )
        (asserts! (is-eq (get status mission) "active") err-mission-closed)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= stacks-block-height (get end-block mission)) err-mission-closed)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update mission funding
        (map-set missions mission-id
            (merge mission {
                funding-raised: (+ (get funding-raised mission) amount)
            })
        )

        ;; Update funder record
        (map-set mission-funders
            { mission-id: mission-id, funder: tx-sender }
            { amount: (+ (get amount current-funding) amount) }
        )

        (ok true)
    )
)

;; Complete a mission and record results
(define-public (complete-mission
    (mission-id uint)
    (actual-depth uint)
    (discoveries uint))
    (let
        (
            (mission (unwrap! (map-get? missions mission-id) err-not-found))
            (operator-score (unwrap! (map-get? tech-scores tx-sender) err-not-found))
        )
        (asserts! (is-eq (get operator mission) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status mission) "active") err-mission-closed)
        (asserts! (and (>= actual-depth min-depth) (<= actual-depth max-depth)) err-invalid-depth)

        ;; Determine if mission was successful (reached at least 90% of target)
        (let
            (
                (success-threshold (/ (* (get target-depth mission) u90) u100))
                (is-successful (>= actual-depth success-threshold))
                (new-status (if is-successful "completed" "failed"))
            )

            ;; Update mission
            (map-set missions mission-id
                (merge mission {
                    actual-depth: actual-depth,
                    discoveries: discoveries,
                    status: new-status
                })
            )

            ;; Update operator tech score
            (map-set tech-scores tx-sender
                {
                    total-missions: (get total-missions operator-score),
                    successful-missions: (+ (get successful-missions operator-score)
                        (if is-successful u1 u0)),
                    total-depth-reached: (+ (get total-depth-reached operator-score) actual-depth),
                    total-discoveries: (+ (get total-discoveries operator-score) discoveries),
                    reputation-score: (+ (get reputation-score operator-score)
                        (if is-successful u50 u0))
                }
            )

            ;; Release funds to operator if successful
            (if (and is-successful (>= (get funding-raised mission) (get funding-goal mission)))
                (let
                    (
                        (fee-amount (/ (* (get funding-raised mission) (var-get platform-fee-percentage)) u100))
                        (payout (- (get funding-raised mission) fee-amount))
                    )
                    (try! (as-contract (stx-transfer? payout tx-sender (get operator mission))))
                    (ok true)
                )
                (ok true)
            )
        )
    )
)

;; Create a derivative contract
(define-public (create-derivative
    (mission-id uint)
    (derivative-type (string-ascii 20))
    (predicted-value uint)
    (strike-price uint)
    (expiry-blocks uint))
    (let
        (
            (mission (unwrap! (map-get? missions mission-id) err-not-found))
            (derivative-id (var-get derivative-nonce))
            (expiry-block (+ stacks-block-height expiry-blocks))
        )
        (asserts! (is-eq (get status mission) "active") err-mission-closed)
        (asserts! (> strike-price u0) err-invalid-amount)
        (asserts! (<= expiry-block (get end-block mission)) err-invalid-amount)

        (map-set derivatives derivative-id
            {
                mission-id: mission-id,
                creator: tx-sender,
                derivative-type: derivative-type,
                predicted-value: predicted-value,
                strike-price: strike-price,
                expiry-block: expiry-block,
                pool-amount: u0,
                is-settled: false,
                settlement-value: u0
            }
        )

        (var-set derivative-nonce (+ derivative-id u1))
        (ok derivative-id)
    )
)

;; Buy derivative shares
(define-public (buy-derivative (derivative-id uint) (shares uint))
    (let
        (
            (derivative (unwrap! (map-get? derivatives derivative-id) err-not-found))
            (mission (unwrap! (map-get? missions (get mission-id derivative)) err-not-found))
            (cost (* shares (get strike-price derivative)))
            (current-position (default-to { shares: u0, entry-price: u0 }
                (map-get? derivative-positions { derivative-id: derivative-id, holder: tx-sender })))
        )
        (asserts! (is-eq (get status mission) "active") err-mission-closed)
        (asserts! (not (get is-settled derivative)) err-already-settled)
        (asserts! (< stacks-block-height (get expiry-block derivative)) err-derivative-expired)
        (asserts! (> shares u0) err-invalid-amount)

        ;; Transfer payment
        (try! (stx-transfer? cost tx-sender (as-contract tx-sender)))

        ;; Update derivative pool
        (map-set derivatives derivative-id
            (merge derivative {
                pool-amount: (+ (get pool-amount derivative) cost)
            })
        )

        ;; Update position
        (map-set derivative-positions
            { derivative-id: derivative-id, holder: tx-sender }
            {
                shares: (+ (get shares current-position) shares),
                entry-price: (get strike-price derivative)
            }
        )

        (ok true)
    )
)

;; Settle derivative after mission completion
(define-public (settle-derivative (derivative-id uint))
    (let
        (
            (derivative (unwrap! (map-get? derivatives derivative-id) err-not-found))
            (mission (unwrap! (map-get? missions (get mission-id derivative)) err-not-found))
        )
        (asserts! (not (is-eq (get status mission) "active")) err-mission-active)
        (asserts! (not (get is-settled derivative)) err-already-settled)

        ;; Calculate settlement value based on derivative type
        (let
            (
                (settlement-val
                    (if (is-eq (get derivative-type derivative) "depth")
                        (get actual-depth mission)
                        (if (is-eq (get derivative-type derivative) "discovery")
                            (get discoveries mission)
                            (if (is-eq (get status mission) "completed") u1 u0)
                        )
                    )
                )
            )

            (map-set derivatives derivative-id
                (merge derivative {
                    is-settled: true,
                    settlement-value: settlement-val
                })
            )

            (ok settlement-val)
        )
    )
)

;; Claim derivative payout
(define-public (claim-derivative-payout (derivative-id uint))
    (let
        (
            (derivative (unwrap! (map-get? derivatives derivative-id) err-not-found))
            (position (unwrap! (map-get? derivative-positions
                { derivative-id: derivative-id, holder: tx-sender }) err-not-found))
        )
        (asserts! (get is-settled derivative) err-not-found)
        (asserts! (> (get shares position) u0) err-invalid-amount)

        ;; Calculate payout based on prediction accuracy
        (let
            (
                (prediction-diff (if (> (get settlement-value derivative) (get predicted-value derivative))
                    (- (get settlement-value derivative) (get predicted-value derivative))
                    (- (get predicted-value derivative) (get settlement-value derivative))))
                ;; Higher accuracy = higher payout
                (accuracy-percentage (if (> (get predicted-value derivative) u0)
                    (- u100 (/ (* prediction-diff u100) (get predicted-value derivative)))
                    u0))
                (base-payout (* (get shares position) (get entry-price position)))
                (bonus (/ (* base-payout accuracy-percentage) u100))
                (total-payout (+ base-payout bonus))
            )

            ;; Transfer payout
            (try! (as-contract (stx-transfer? total-payout tx-sender (unwrap-panic (some tx-sender)))))

            ;; Clear position
            (map-delete derivative-positions { derivative-id: derivative-id, holder: tx-sender })

            (ok total-payout)
        )
    )
)

;; read only functions

;; Get mission details
(define-read-only (get-mission (mission-id uint))
    (ok (map-get? missions mission-id))
)

;; Get mission funding by funder
(define-read-only (get-mission-funding (mission-id uint) (funder principal))
    (ok (map-get? mission-funders { mission-id: mission-id, funder: funder }))
)

;; Get derivative details
(define-read-only (get-derivative (derivative-id uint))
    (ok (map-get? derivatives derivative-id))
)

;; Get derivative position
(define-read-only (get-derivative-position (derivative-id uint) (holder principal))
    (ok (map-get? derivative-positions { derivative-id: derivative-id, holder: holder }))
)

;; Get technology score
(define-read-only (get-tech-score (operator principal))
    (ok (map-get? tech-scores operator))
)

;; Get current mission nonce
(define-read-only (get-mission-nonce)
    (ok (var-get mission-nonce))
)

;; Get current derivative nonce
(define-read-only (get-derivative-nonce)
    (ok (var-get derivative-nonce))
)

;; Calculate mission success rate for an operator
(define-read-only (get-success-rate (operator principal))
    (match (map-get? tech-scores operator)
        score (ok (if (> (get total-missions score) u0)
            (/ (* (get successful-missions score) u100) (get total-missions score))
            u0))
        (ok u0)
    )
)

;; private functions

;; Helper to check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)
