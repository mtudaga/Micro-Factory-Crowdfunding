;; title: Micro-Factory-Crowdfunding

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-funding-complete (err u104))
(define-constant err-funding-incomplete (err u105))
(define-constant err-no-investment (err u106))
(define-constant err-already-withdrawn (err u107))
(define-constant err-cannot-withdraw (err u108))
(define-constant err-no-profits (err u109))
(define-constant err-invalid-params (err u110))
(define-constant err-milestone-not-found (err u111))
(define-constant err-already-voted (err u112))
(define-constant err-milestone-not-active (err u113))
(define-constant err-insufficient-votes (err u114))
(define-constant err-already-claimed (err u115))
(define-constant err-invalid-milestone (err u116))

(define-data-var factory-nonce uint u0)

(define-map factories
  { factory-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    funding-goal: uint,
    total-funded: uint,
    profit-share-percentage: uint,
    total-profits: uint,
    distributed-profits: uint,
    is-active: bool,
    funding-deadline: uint,
    factory-funded: bool
  }
)

(define-map investments
  { factory-id: uint, investor: principal }
  {
    amount: uint,
    withdrawn: bool,
    claimed-profits: uint
  }
)

(define-map factory-investors
  { factory-id: uint }
  { investor-count: uint }
)

(define-map milestones
  { factory-id: uint, milestone-id: uint }
  {
    description: (string-ascii 100),
    funding-percentage: uint,
    yes-votes: uint,
    no-votes: uint,
    is-active: bool,
    is-approved: bool,
    funds-claimed: bool
  }
)

(define-map milestone-votes
  { factory-id: uint, milestone-id: uint, voter: principal }
  { voted: bool, vote-yes: bool }
)

(define-map factory-milestones
  { factory-id: uint }
  { milestone-count: uint, total-percentage: uint }
)

(define-read-only (get-factory (factory-id uint))
  (map-get? factories { factory-id: factory-id })
)

(define-read-only (get-investment (factory-id uint) (investor principal))
  (map-get? investments { factory-id: factory-id, investor: investor })
)

(define-read-only (get-investor-count (factory-id uint))
  (default-to { investor-count: u0 }
    (map-get? factory-investors { factory-id: factory-id }))
)

(define-read-only (get-milestone (factory-id uint) (milestone-id uint))
  (map-get? milestones { factory-id: factory-id, milestone-id: milestone-id })
)

(define-read-only (get-factory-milestones (factory-id uint))
  (default-to { milestone-count: u0, total-percentage: u0 }
    (map-get? factory-milestones { factory-id: factory-id }))
)

(define-read-only (has-voted (factory-id uint) (milestone-id uint) (voter principal))
  (default-to { voted: false, vote-yes: false }
    (map-get? milestone-votes { factory-id: factory-id, milestone-id: milestone-id, voter: voter }))
)

(define-read-only (calculate-investor-share (factory-id uint) (investor principal))
  (let
    (
      (factory (unwrap! (get-factory factory-id) (err err-not-found)))
      (investment (unwrap! (get-investment factory-id investor) (err err-no-investment)))
      (total-funded (get total-funded factory))
      (investment-amount (get amount investment))
    )
    (if (is-eq total-funded u0)
      (ok u0)
      (ok (/ (* investment-amount u10000) total-funded))
    )
  )
)

(define-read-only (calculate-claimable-profits (factory-id uint) (investor principal))
  (let
    (
      (factory (unwrap! (get-factory factory-id) (err err-not-found)))
      (investment (unwrap! (get-investment factory-id investor) (err err-no-investment)))
      (share-ratio (unwrap! (calculate-investor-share factory-id investor) (err err-no-investment)))
      (total-profits (get total-profits factory))
      (already-claimed (get claimed-profits investment))
      (total-claimable (/ (* total-profits share-ratio) u10000))
    )
    (ok (if (> total-claimable already-claimed)
      (- total-claimable already-claimed)
      u0))
  )
)

(define-public (create-factory (name (string-ascii 50)) (funding-goal uint) (profit-share-percentage uint) (funding-duration uint))
  (let
    (
      (factory-id (var-get factory-nonce))
      (deadline (+ stacks-block-height funding-duration))
    )
    (asserts! (> funding-goal u0) err-invalid-params)
    (asserts! (<= profit-share-percentage u100) err-invalid-params)
    (asserts! (> funding-duration u0) err-invalid-params)
    
    (map-set factories
      { factory-id: factory-id }
      {
        owner: tx-sender,
        name: name,
        funding-goal: funding-goal,
        total-funded: u0,
        profit-share-percentage: profit-share-percentage,
        total-profits: u0,
        distributed-profits: u0,
        is-active: true,
        funding-deadline: deadline,
        factory-funded: false
      }
    )
    
    (map-set factory-investors
      { factory-id: factory-id }
      { investor-count: u0 }
    )
    
    (var-set factory-nonce (+ factory-id u1))
    (ok factory-id)
  )
)

(define-public (invest (factory-id uint) (amount uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (existing-investment (get-investment factory-id tx-sender))
      (current-amount (default-to u0 (match existing-investment inv (some (get amount inv)) none)))
      (is-new-investor (is-none existing-investment))
      (investor-data (get-investor-count factory-id))
    )
    (asserts! (get is-active factory) err-not-found)
    (asserts! (not (get factory-funded factory)) err-funding-complete)
    (asserts! (<= stacks-block-height (get funding-deadline factory)) err-funding-complete)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set investments
      { factory-id: factory-id, investor: tx-sender }
      {
        amount: (+ current-amount amount),
        withdrawn: false,
        claimed-profits: u0
      }
    )
    
    (if is-new-investor
      (map-set factory-investors
        { factory-id: factory-id }
        { investor-count: (+ (get investor-count investor-data) u1) }
      )
      true
    )
    
    (let
      ((new-total (+ (get total-funded factory) amount)))
      (map-set factories
        { factory-id: factory-id }
        (merge factory {
          total-funded: new-total,
          factory-funded: (>= new-total (get funding-goal factory))
        })
      )
    )
    
    (ok true)
  )
)

(define-public (withdraw-investment (factory-id uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (investment (unwrap! (get-investment factory-id tx-sender) err-no-investment))
      (amount (get amount investment))
    )
    (asserts! (not (get withdrawn investment)) err-already-withdrawn)
    (asserts! (not (get factory-funded factory)) err-cannot-withdraw)
    (asserts! (> stacks-block-height (get funding-deadline factory)) err-cannot-withdraw)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set investments
      { factory-id: factory-id, investor: tx-sender }
      (merge investment { withdrawn: true })
    )
    
    (as-contract (stx-transfer? amount tx-sender (unwrap-panic (some tx-sender))))
  )
)

(define-public (deposit-profits (factory-id uint) (amount uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)
    (asserts! (get factory-funded factory) err-funding-incomplete)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set factories
      { factory-id: factory-id }
      (merge factory {
        total-profits: (+ (get total-profits factory) amount)
      })
    )
    
    (ok true)
  )
)

(define-public (claim-profits (factory-id uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (investment (unwrap! (get-investment factory-id tx-sender) err-no-investment))
      (claimable (unwrap! (calculate-claimable-profits factory-id tx-sender) err-no-investment))
    )
    (asserts! (get factory-funded factory) err-funding-incomplete)
    (asserts! (> claimable u0) err-no-profits)
    
    (map-set investments
      { factory-id: factory-id, investor: tx-sender }
      (merge investment {
        claimed-profits: (+ (get claimed-profits investment) claimable)
      })
    )
    
    (map-set factories
      { factory-id: factory-id }
      (merge factory {
        distributed-profits: (+ (get distributed-profits factory) claimable)
      })
    )
    
    (as-contract (stx-transfer? claimable tx-sender (unwrap-panic (some tx-sender))))
  )
)

(define-public (close-factory (factory-id uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)
    (asserts! (get is-active factory) err-not-found)
    
    (map-set factories
      { factory-id: factory-id }
      (merge factory { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (create-milestone (factory-id uint) (description (string-ascii 100)) (funding-percentage uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (milestone-data (get-factory-milestones factory-id))
      (milestone-id (get milestone-count milestone-data))
      (current-total (get total-percentage milestone-data))
      (new-total (+ current-total funding-percentage))
    )
    (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)
    (asserts! (not (get factory-funded factory)) err-funding-complete)
    (asserts! (> funding-percentage u0) err-invalid-params)
    (asserts! (<= new-total u100) err-invalid-params)
    
    (map-set milestones
      { factory-id: factory-id, milestone-id: milestone-id }
      {
        description: description,
        funding-percentage: funding-percentage,
        yes-votes: u0,
        no-votes: u0,
        is-active: false,
        is-approved: false,
        funds-claimed: false
      }
    )
    
    (map-set factory-milestones
      { factory-id: factory-id }
      { milestone-count: (+ milestone-id u1), total-percentage: new-total }
    )
    
    (ok milestone-id)
  )
)

(define-public (activate-milestone (factory-id uint) (milestone-id uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (milestone (unwrap! (get-milestone factory-id milestone-id) err-milestone-not-found))
    )
    (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)
    (asserts! (get factory-funded factory) err-funding-incomplete)
    (asserts! (not (get is-active milestone)) err-milestone-not-active)
    (asserts! (not (get is-approved milestone)) err-already-claimed)
    
    (map-set milestones
      { factory-id: factory-id, milestone-id: milestone-id }
      (merge milestone { is-active: true })
    )
    
    (ok true)
  )
)

(define-public (vote-milestone (factory-id uint) (milestone-id uint) (vote-yes bool))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (milestone (unwrap! (get-milestone factory-id milestone-id) err-milestone-not-found))
      (investment (unwrap! (get-investment factory-id tx-sender) err-no-investment))
      (voter-status (has-voted factory-id milestone-id tx-sender))
    )
    (asserts! (get factory-funded factory) err-funding-incomplete)
    (asserts! (get is-active milestone) err-milestone-not-active)
    (asserts! (not (get voted voter-status)) err-already-voted)
    
    (map-set milestone-votes
      { factory-id: factory-id, milestone-id: milestone-id, voter: tx-sender }
      { voted: true, vote-yes: vote-yes }
    )
    
    (map-set milestones
      { factory-id: factory-id, milestone-id: milestone-id }
      (merge milestone {
        yes-votes: (if vote-yes (+ (get yes-votes milestone) u1) (get yes-votes milestone)),
        no-votes: (if vote-yes (get no-votes milestone) (+ (get no-votes milestone) u1))
      })
    )
    
    (ok true)
  )
)

(define-public (finalize-milestone (factory-id uint) (milestone-id uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (milestone (unwrap! (get-milestone factory-id milestone-id) err-milestone-not-found))
      (investor-count (get investor-count (get-investor-count factory-id)))
      (total-votes (+ (get yes-votes milestone) (get no-votes milestone)))
      (approval-threshold (/ (* investor-count u51) u100))
      (is-approved (>= (get yes-votes milestone) approval-threshold))
    )
    (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)
    (asserts! (get is-active milestone) err-milestone-not-active)
    (asserts! (>= total-votes approval-threshold) err-insufficient-votes)
    
    (map-set milestones
      { factory-id: factory-id, milestone-id: milestone-id }
      (merge milestone { is-active: false, is-approved: is-approved })
    )
    
    (ok is-approved)
  )
)

(define-public (claim-milestone-funds (factory-id uint) (milestone-id uint))
  (let
    (
      (factory (unwrap! (get-factory factory-id) err-not-found))
      (milestone (unwrap! (get-milestone factory-id milestone-id) err-milestone-not-found))
      (funding-amount (/ (* (get total-funded factory) (get funding-percentage milestone)) u100))
    )
    (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)
    (asserts! (get is-approved milestone) err-insufficient-votes)
    (asserts! (not (get funds-claimed milestone)) err-already-claimed)
    (asserts! (> funding-amount u0) err-invalid-amount)
    
    (map-set milestones
      { factory-id: factory-id, milestone-id: milestone-id }
      (merge milestone { funds-claimed: true })
    )
    
    (as-contract (stx-transfer? funding-amount tx-sender (unwrap-panic (some tx-sender))))
  )
)
