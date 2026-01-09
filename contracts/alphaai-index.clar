;; AlphaAI Market Index - Predictive DeFi Trading Insights
;; A decentralized AI-powered market index system for DeFi trading predictions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-prediction-closed (err u104))
(define-constant err-prediction-not-settled (err u105))
(define-constant err-already-settled (err u106))
(define-constant err-invalid-confidence (err u107))
(define-constant err-invalid-time-window (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-market-not-active (err u110))
(define-constant err-prediction-active (err u111))
(define-constant err-no-stakes (err u112))
(define-constant err-invalid-prediction-type (err u113))

;; Minimum stake amount (10 STX)
(define-constant min-stake-amount u10000000)

;; Maximum prediction window (168 hours = 1 week)
(define-constant max-prediction-hours u168)

;; Fee percentage (2% = 200 basis points)
(define-constant fee-percentage u200)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var next-market-id uint u1)
(define-data-var next-prediction-id uint u1)
(define-data-var total-fees-collected uint u0)
(define-data-var admin principal contract-owner)

;; Data Maps

;; Market Index Structure
(define-map market-indices uint {
    creator: principal,
    asset-pair: (string-ascii 20),
    current-price: uint,
    created-at: uint,
    updated-at: uint,
    total-volume: uint,
    is-active: bool,
    prediction-count: uint,
    performance-score: uint
})

;; Prediction Structure
(define-map predictions uint {
    market-id: uint,
    predictor: principal,
    predicted-price: uint,
    confidence-score: uint,
    prediction-type: (string-ascii 10),
    created-at: uint,
    end-time: uint,
    is-settled: bool,
    is-correct: bool,
    total-staked: uint,
    collateral-amount: uint,
    reward-pool: uint
})

;; Stake Structure
(define-map stakes { prediction-id: uint, staker: principal } {
    amount: uint,
    timestamp: uint,
    claimed: bool
})

;; User Balances
(define-map user-balances principal uint)

;; Market Performance Tracking
(define-map market-performance uint {
    total-predictions: uint,
    correct-predictions: uint,
    total-volume: uint,
    average-accuracy: uint,
    last-updated: uint
})

;; Prediction History
(define-map prediction-history { market-id: uint, block-height: uint } {
    price: uint,
    volume: uint,
    timestamp: uint
})

;; Helper Functions

(define-private (is-contract-owner)
    (is-eq tx-sender (var-get admin))
)

(define-private (is-contract-active)
    (not (var-get contract-paused))
)

(define-private (calculate-fee (amount uint))
    (/ (* amount fee-percentage) u10000)
)

(define-private (calculate-reward-share (stake-amount uint) (total-staked uint) (reward-pool uint))
    (if (> total-staked u0)
        (/ (* stake-amount reward-pool) total-staked)
        u0
    )
)

(define-private (is-valid-prediction-type (pred-type (string-ascii 10)))
    (or 
        (is-eq pred-type "bullish")
        (or 
            (is-eq pred-type "bearish")
            (is-eq pred-type "neutral")
        )
    )
)

;; Public Functions

;; Create Market Index
(define-public (create-market-index (asset-pair (string-ascii 20)) (initial-price uint))
    (let (
        (market-id (var-get next-market-id))
        (current-height stacks-block-height)
    )
        (asserts! (is-contract-active) err-contract-paused)
        (asserts! (> initial-price u0) err-invalid-amount)
        (asserts! (> (len asset-pair) u0) err-invalid-amount)
        
        ;; Create market index
        (map-set market-indices market-id {
            creator: tx-sender,
            asset-pair: asset-pair,
            current-price: initial-price,
            created-at: current-height,
            updated-at: current-height,
            total-volume: u0,
            is-active: true,
            prediction-count: u0,
            performance-score: u0
        })
        
        ;; Initialize performance tracking
        (map-set market-performance market-id {
            total-predictions: u0,
            correct-predictions: u0,
            total-volume: u0,
            average-accuracy: u0,
            last-updated: current-height
        })
        
        ;; Store initial price history
        (map-set prediction-history { market-id: market-id, block-height: current-height } {
            price: initial-price,
            volume: u0,
            timestamp: current-height
        })
        
        ;; Increment market counter
        (var-set next-market-id (+ market-id u1))
        
        (ok market-id)
    )
)

;; Submit AI Prediction
(define-public (submit-prediction 
    (market-id uint) 
    (predicted-price uint) 
    (confidence-score uint) 
    (prediction-type (string-ascii 10))
    (hours-duration uint)
    (collateral-amount uint)
) 
    (let (
        (prediction-id (var-get next-prediction-id))
        (current-height stacks-block-height)
        (end-time (+ current-height (* hours-duration u144))) ;; ~10 minutes per block
        (market (unwrap! (map-get? market-indices market-id) err-not-found))
    )
        (asserts! (is-contract-active) err-contract-paused)
        (asserts! (get is-active market) err-market-not-active)
        (asserts! (> predicted-price u0) err-invalid-amount)
        (asserts! (and (>= confidence-score u1) (<= confidence-score u100)) err-invalid-confidence)
        (asserts! (and (> hours-duration u0) (<= hours-duration max-prediction-hours)) err-invalid-time-window)
        (asserts! (is-valid-prediction-type prediction-type) err-invalid-prediction-type)
        (asserts! (>= collateral-amount min-stake-amount) err-invalid-amount)
        
        ;; Transfer collateral from predictor
        (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))
        
        ;; Create prediction
        (map-set predictions prediction-id {
            market-id: market-id,
            predictor: tx-sender,
            predicted-price: predicted-price,
            confidence-score: confidence-score,
            prediction-type: prediction-type,
            created-at: current-height,
            end-time: end-time,
            is-settled: false,
            is-correct: false,
            total-staked: u0,
            collateral-amount: collateral-amount,
            reward-pool: u0
        })
        
        ;; Update market prediction count
        (map-set market-indices market-id (merge market {
            prediction-count: (+ (get prediction-count market) u1)
        }))
        
        ;; Increment prediction counter
        (var-set next-prediction-id (+ prediction-id u1))
        
        (ok prediction-id)
    )
)

;; Stake on Prediction
(define-public (stake-on-prediction (prediction-id uint) (stake-amount uint))
    (let (
        (prediction (unwrap! (map-get? predictions prediction-id) err-not-found))
        (current-height stacks-block-height)
        (fee-amount (calculate-fee stake-amount))
        (net-stake (- stake-amount fee-amount))
        (stake-key { prediction-id: prediction-id, staker: tx-sender })
        (existing-stake (default-to { amount: u0, timestamp: u0, claimed: false } 
                                   (map-get? stakes stake-key)))
    )
        (asserts! (is-contract-active) err-contract-paused)
        (asserts! (>= stake-amount min-stake-amount) err-invalid-amount)
        (asserts! (< current-height (get end-time prediction)) err-prediction-closed)
        (asserts! (not (get is-settled prediction)) err-already-settled)
        
        ;; Transfer stake amount
        (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
        
        ;; Update fees collected
        (var-set total-fees-collected (+ (var-get total-fees-collected) fee-amount))
        
        ;; Update or create stake
        (map-set stakes stake-key {
            amount: (+ (get amount existing-stake) net-stake),
            timestamp: current-height,
            claimed: false
        })
        
        ;; Update prediction total staked
        (map-set predictions prediction-id (merge prediction {
            total-staked: (+ (get total-staked prediction) net-stake)
        }))
        
        (ok true)
    )
)

;; Update Market Data
(define-public (update-market-data (market-id uint) (new-price uint) (volume uint))
    (let (
        (market (unwrap! (map-get? market-indices market-id) err-not-found))
        (current-height stacks-block-height)
    )
        (asserts! (is-contract-active) err-contract-paused)
        (asserts! (or (is-eq tx-sender (get creator market)) (is-contract-owner)) err-owner-only)
        (asserts! (> new-price u0) err-invalid-amount)
        
        ;; Update market index
        (map-set market-indices market-id (merge market {
            current-price: new-price,
            updated-at: current-height,
            total-volume: (+ (get total-volume market) volume)
        }))
        
        ;; Store price history
        (map-set prediction-history { market-id: market-id, block-height: current-height } {
            price: new-price,
            volume: volume,
            timestamp: current-height
        })
        
        (ok true)
    )
)

;; Settle Prediction
(define-public (settle-prediction (prediction-id uint))
    (let (
        (prediction (unwrap! (map-get? predictions prediction-id) err-not-found))
        (market-id (get market-id prediction))
        (market (unwrap! (map-get? market-indices market-id) err-not-found))
        (current-height stacks-block-height)
        (current-price (get current-price market))
        (predicted-price (get predicted-price prediction))
        (confidence-score (get confidence-score prediction))
        (prediction-type (get prediction-type prediction))
        (collateral (get collateral-amount prediction))
        (total-staked (get total-staked prediction))
        (price-diff (if (>= current-price predicted-price) 
                       (- current-price predicted-price)
                       (- predicted-price current-price)))
        (accuracy-threshold (/ predicted-price u20)) ;; 5% threshold
        (is-accurate (<=  price-diff accuracy-threshold))
        ;; Type-specific accuracy check
        (type-correct (if (is-eq prediction-type "bullish")
                         (> current-price predicted-price)
                         (if (is-eq prediction-type "bearish")
                             (< current-price predicted-price)
                             is-accurate))) ;; neutral requires price accuracy
        (final-correct (and is-accurate type-correct))
        (reward-multiplier (if final-correct 
                             (/ (+ confidence-score u50) u100) ;; 0.5x to 1.5x based on confidence
                             u0))
        (reward-pool (if final-correct 
                        (+ collateral (/ (* total-staked reward-multiplier) u100))
                        u0))
        (performance (unwrap! (map-get? market-performance market-id) err-not-found))
    )
        (asserts! (is-contract-active) err-contract-paused)
        (asserts! (>= current-height (get end-time prediction)) err-prediction-active)
        (asserts! (not (get is-settled prediction)) err-already-settled)
        
        ;; Update prediction settlement
        (map-set predictions prediction-id (merge prediction {
            is-settled: true,
            is-correct: final-correct,
            reward-pool: reward-pool
        }))
        
        ;; Update market performance
        (map-set market-performance market-id {
            total-predictions: (+ (get total-predictions performance) u1),
            correct-predictions: (+ (get correct-predictions performance) (if final-correct u1 u0)),
            total-volume: (+ (get total-volume performance) total-staked),
            average-accuracy: (let ((total-preds (+ (get total-predictions performance) u1))
                                   (correct-preds (+ (get correct-predictions performance) (if final-correct u1 u0))))
                                (/ (* correct-preds u100) total-preds)),
            last-updated: current-height
        })
        
        ;; Return collateral to predictor if correct
        (if final-correct
            (begin
                (try! (as-contract (stx-transfer? collateral tx-sender (get predictor prediction))))
                (ok true)
            )
            (ok true)
        )
    )
)

;; Claim Rewards
(define-public (claim-rewards (prediction-id uint))
    (let (
        (prediction (unwrap! (map-get? predictions prediction-id) err-not-found))
        (stake-key { prediction-id: prediction-id, staker: tx-sender })
        (stake-info (unwrap! (map-get? stakes stake-key) err-not-found))
        (stake-amount (get amount stake-info))
        (total-staked (get total-staked prediction))
        (reward-pool (get reward-pool prediction))
        (user-reward (calculate-reward-share stake-amount total-staked reward-pool))
        (current-balance (default-to u0 (map-get? user-balances tx-sender)))
    )
        (asserts! (is-contract-active) err-contract-paused)
        (asserts! (get is-settled prediction) err-prediction-not-settled)
        (asserts! (get is-correct prediction) err-not-found)
        (asserts! (not (get claimed stake-info)) err-already-settled)
        (asserts! (> user-reward u0) err-invalid-amount)
        
        ;; Mark stake as claimed
        (map-set stakes stake-key (merge stake-info { claimed: true }))
        
        ;; Update user balance
        (map-set user-balances tx-sender (+ current-balance user-reward))
        
        ;; Transfer reward
        (try! (as-contract (stx-transfer? user-reward tx-sender tx-sender)))
        
        (ok user-reward)
    )
)

;; Withdraw User Balance
(define-public (withdraw-balance (amount uint))
    (let (
        (current-balance (default-to u0 (map-get? user-balances tx-sender)))
    )
        (asserts! (is-contract-active) err-contract-paused)
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        
        ;; Update user balance
        (map-set user-balances tx-sender (- current-balance amount))
        
        ;; Transfer amount
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        
        (ok true)
    )
)

;; Admin Functions

;; Toggle Contract Pause
(define-public (toggle-contract-pause)
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)

;; Update Admin
(define-public (update-admin (new-admin principal))
    (begin
        (asserts! (is-contract-owner) err-owner-only)
        (var-set admin new-admin)
        (ok true)
    )
)

;; Withdraw Fees (Admin Only)
(define-public (withdraw-fees (amount uint))
    (let (
        (total-fees (var-get total-fees-collected))
    )
        (asserts! (is-contract-owner) err-owner-only)
        (asserts! (>= total-fees amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        
        ;; Update fees collected
        (var-set total-fees-collected (- total-fees amount))
        
        ;; Transfer fees
        (try! (as-contract (stx-transfer? amount tx-sender (var-get admin))))
        
        (ok true)
    )
)

;; Read-Only Functions

;; Get Market Index
(define-read-only (get-market-index (market-id uint))
    (map-get? market-indices market-id)
)

;; Get Prediction
(define-read-only (get-prediction (prediction-id uint))
    (map-get? predictions prediction-id)
)

;; Get Stake Info
(define-read-only (get-stake-info (prediction-id uint) (staker principal))
    (map-get? stakes { prediction-id: prediction-id, staker: staker })
)

;; Get User Balance
(define-read-only (get-user-balance (user principal))
    (default-to u0 (map-get? user-balances user))
)

;; Get Market Performance
(define-read-only (get-market-performance (market-id uint))
    (map-get? market-performance market-id)
)

;; Get Contract Stats
(define-read-only (get-contract-stats)
    {
        total-markets: (- (var-get next-market-id) u1),
        total-predictions: (- (var-get next-prediction-id) u1),
        total-fees: (var-get total-fees-collected),
        is-paused: (var-get contract-paused),
        admin: (var-get admin)
    }
)

;; Get Price History
(define-read-only (get-price-history (market-id uint) (target-block-height uint))
    (map-get? prediction-history { market-id: market-id, block-height: target-block-height })
)

;; title: alphaai-index
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

