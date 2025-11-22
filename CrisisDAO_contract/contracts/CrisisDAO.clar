;; title: CrisisDAO
;; version: 1.0.0
;; summary: Emergency response governance contract for rapid crisis decision-making
;; description: Enables time-weighted voting and expedited execution for disaster coordination

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-expired (err u103))
(define-constant err-not-passed (err u104))
(define-constant err-already-executed (err u105))
(define-constant err-not-member (err u106))
(define-constant err-invalid-params (err u107))
(define-constant err-not-expired (err u108))

;; Crisis severity levels
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

;; Voting duration based on severity (in blocks)
(define-constant duration-low u1440)      ;; ~10 days
(define-constant duration-medium u720)    ;; ~5 days
(define-constant duration-high u144)      ;; ~1 day
(define-constant duration-critical u24)   ;; ~4 hours

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var min-quorum-percentage uint u30) ;; 30% minimum quorum
(define-data-var expedited-threshold uint u75)    ;; 75% for expedited passage

;; data maps
;; Member management
(define-map members
  principal
  {
    weight: uint,
    joined-at: uint,
    active: bool
  }
)

;; Proposal tracking
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    severity: uint,
    created-at: uint,
    expires-at: uint,
    executed: bool,
    votes-for: uint,
    votes-against: uint,
    total-weight: uint
  }
)

;; Vote tracking
(define-map votes
  {proposal-id: uint, voter: principal}
  {
    support: bool,
    weight: uint,
    voted-at: uint
  }
)

;; private functions

;; Calculate time-weighted vote power
;; Members who joined earlier have higher weight multiplier
(define-private (calculate-vote-weight (member-weight uint) (joined-at uint) (current-height uint))
  (let
    (
      (blocks-since-join (- current-height joined-at))
      (time-multiplier (if (>= blocks-since-join u10000)
                          u150  ;; 1.5x for long-term members (>69 days)
                          (if (>= blocks-since-join u1440)
                            u125  ;; 1.25x for medium-term (>10 days)
                            u100))) ;; 1.0x for new members
    )
    (/ (* member-weight time-multiplier) u100)
  )
)

;; Get voting duration based on severity
(define-private (get-duration-by-severity (severity uint))
  (if (is-eq severity severity-critical)
    duration-critical
    (if (is-eq severity severity-high)
      duration-high
      (if (is-eq severity severity-medium)
        duration-medium
        duration-low)))
)

;; Check if proposal has reached quorum
(define-private (check-quorum (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) false))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (min-votes (/ (* (get total-weight proposal) (var-get min-quorum-percentage)) u100))
    )
    (>= total-votes min-votes)
  )
)

;; Check if proposal has passed
(define-private (check-passed (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) false))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
    )
    (and
      (check-quorum proposal-id)
      (> (get votes-for proposal) (get votes-against proposal)))
  )
)

;; Check if proposal qualifies for expedited execution
(define-private (check-expedited (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) false))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (expedited-votes (/ (* (get total-weight proposal) (var-get expedited-threshold)) u100))
    )
    (>= (get votes-for proposal) expedited-votes)
  )
)

;; public functions

;; Add a new member to the DAO
(define-public (add-member (member principal) (weight uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> weight u0) err-invalid-params)
    (ok (map-set members member {
      weight: weight,
      joined-at: stacks-block-height,
      active: true
    }))
  )
)

;; Remove a member from the DAO
(define-public (remove-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set members member {
      weight: u0,
      joined-at: u0,
      active: false
    }))
  )
)

;; Update member weight
(define-public (update-member-weight (member principal) (new-weight uint))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active member-data) err-not-member)
    (ok (map-set members member
      (merge member-data {weight: new-weight})
    ))
  )
)

;; Create a new crisis proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-utf8 500))
  (severity uint))
  (let
    (
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (proposal-id (var-get proposal-nonce))
      (duration (get-duration-by-severity severity))
      (total-weight (fold + (map get-member-weight (get-all-active-members)) u0))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (and (>= severity severity-low) (<= severity severity-critical)) err-invalid-params)

    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      severity: severity,
      created-at: stacks-block-height,
      expires-at: (+ stacks-block-height duration),
      executed: false,
      votes-for: u0,
      votes-against: u0,
      total-weight: total-weight
    })

    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (vote-weight (calculate-vote-weight (get weight member-data) (get joined-at member-data) stacks-block-height))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (< stacks-block-height (get expires-at proposal)) err-expired)
    (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

    ;; Record the vote
    (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
      support: support,
      weight: vote-weight,
      voted-at: stacks-block-height
    })

    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal {
        votes-for: (if support
                     (+ (get votes-for proposal) vote-weight)
                     (get votes-for proposal)),
        votes-against: (if support
                         (get votes-against proposal)
                         (+ (get votes-against proposal) vote-weight))
      })
    )

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (not (get executed proposal)) err-already-executed)

    ;; Check if can execute: either expedited OR voting period ended and passed
    (asserts! (or
      (check-expedited proposal-id)
      (and
        (>= stacks-block-height (get expires-at proposal))
        (check-passed proposal-id)))
      err-not-passed)

    ;; Mark as executed
    (map-set proposals proposal-id
      (merge proposal {executed: true})
    )

    (ok true)
  )
)

;; Update governance parameters
(define-public (update-quorum (new-quorum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-quorum u10) (<= new-quorum u100)) err-invalid-params)
    (ok (var-set min-quorum-percentage new-quorum))
  )
)

(define-public (update-expedited-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-threshold u50) (<= new-threshold u100)) err-invalid-params)
    (ok (var-set expedited-threshold new-threshold))
  )
)

;; read only functions

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
      (< stacks-block-height (get expires-at proposal))
      (not (get executed proposal)))
    false
  )
)

;; Check if proposal can be executed
(define-read-only (can-execute (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
      (not (get executed proposal))
      (or
        (check-expedited proposal-id)
        (and
          (>= stacks-block-height (get expires-at proposal))
          (check-passed proposal-id))))
    false
  )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      active: (< stacks-block-height (get expires-at proposal)),
      executed: (get executed proposal),
      passed: (check-passed proposal-id),
      quorum-reached: (check-quorum proposal-id),
      expedited: (check-expedited proposal-id)
    })
    err-not-found
  )
)

;; Get current governance parameters
(define-read-only (get-governance-params)
  (ok {
    min-quorum: (var-get min-quorum-percentage),
    expedited-threshold: (var-get expedited-threshold),
    total-proposals: (var-get proposal-nonce)
  })
)

;; Helper function to get member weight (for folding)
(define-private (get-member-weight (member principal))
  (match (map-get? members member)
    member-data (if (get active member-data) (get weight member-data) u0)
    u0
  )
)

;; Placeholder for getting all active members (in production, maintain a list)
(define-private (get-all-active-members)
  (list contract-owner)
)
