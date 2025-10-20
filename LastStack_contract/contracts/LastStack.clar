;; title: LastStack
;; version: 1.0.0
;; summary: A last-man-standing gambling protocol
;; description: Players join pools with entry fees. The last player to join before the hidden deadline wins the entire pot.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-pool-not-found (err u101))
(define-constant err-pool-inactive (err u102))
(define-constant err-pool-ended (err u103))
(define-constant err-invalid-entry-fee (err u104))
(define-constant err-no-winner (err u105))
(define-constant err-already-claimed (err u106))
(define-constant err-not-winner (err u107))
(define-constant err-pool-already-exists (err u108))
(define-constant err-invalid-deadline (err u109))

;; data vars
(define-data-var pool-nonce uint u0)

;; data maps
(define-map pools
  { pool-id: uint }
  {
    tier: (string-ascii 20),
    entry-fee: uint,
    deadline: uint,
    total-pot: uint,
    last-entrant: (optional principal),
    active: bool,
    claimed: bool,
    created-at: uint
  }
)

(define-map pool-participants
  { pool-id: uint, participant: principal }
  {
    joined-at: uint,
    entry-count: uint
  }
)

(define-map participant-pools
  { participant: principal, pool-id: uint }
  { joined: bool }
)

;; read only functions

(define-read-only (get-pool (pool-id uint))
  (map-get? pools { pool-id: pool-id })
)

(define-read-only (get-participant-info (pool-id uint) (participant principal))
  (map-get? pool-participants { pool-id: pool-id, participant: participant })
)

(define-read-only (has-participant-joined (pool-id uint) (participant principal))
  (is-some (map-get? participant-pools { participant: participant, pool-id: pool-id }))
)

(define-read-only (get-pool-deadline (pool-id uint))
  (match (get-pool pool-id)
    pool-data (some (get deadline pool-data))
    none
  )
)

(define-read-only (get-last-entrant (pool-id uint))
  (match (get-pool pool-id)
    pool-data (get last-entrant pool-data)
    none
  )
)

(define-read-only (get-pool-count)
  (var-get pool-nonce)
)

;; public functions

(define-public (create-pool (tier (string-ascii 20)) (entry-fee uint) (deadline uint))
  (let
    (
      (new-pool-id (var-get pool-nonce))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> entry-fee u0) err-invalid-entry-fee)
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)

    (map-set pools
      { pool-id: new-pool-id }
      {
        tier: tier,
        entry-fee: entry-fee,
        deadline: deadline,
        total-pot: u0,
        last-entrant: none,
        active: true,
        claimed: false,
        created-at: stacks-block-height
      }
    )

    (var-set pool-nonce (+ new-pool-id u1))
    (ok new-pool-id)
  )
)

(define-public (join-pool (pool-id uint))
  (let
    (
      (pool-data (unwrap! (get-pool pool-id) err-pool-not-found))
      (entry-fee (get entry-fee pool-data))
      (current-pot (get total-pot pool-data))
    )
    ;; Verify pool is active
    (asserts! (get active pool-data) err-pool-inactive)

    ;; Verify pool hasn't ended
    (asserts! (< stacks-block-height (get deadline pool-data)) err-pool-ended)

    ;; Transfer entry fee from participant to contract
    (try! (stx-transfer? entry-fee tx-sender (as-contract tx-sender)))

    ;; Update pool data
    (map-set pools
      { pool-id: pool-id }
      (merge pool-data {
        total-pot: (+ current-pot entry-fee),
        last-entrant: (some tx-sender)
      })
    )

    ;; Update participant info
    (match (get-participant-info pool-id tx-sender)
      existing-info
        (map-set pool-participants
          { pool-id: pool-id, participant: tx-sender }
          {
            joined-at: stacks-block-height,
            entry-count: (+ (get entry-count existing-info) u1)
          }
        )
      (map-set pool-participants
        { pool-id: pool-id, participant: tx-sender }
        {
          joined-at: stacks-block-height,
          entry-count: u1
        }
      )
    )

    ;; Mark participant as joined
    (map-set participant-pools
      { participant: tx-sender, pool-id: pool-id }
      { joined: true }
    )

    (ok true)
  )
)

(define-public (claim-prize (pool-id uint))
  (let
    (
      (pool-data (unwrap! (get-pool pool-id) err-pool-not-found))
      (winner (unwrap! (get last-entrant pool-data) err-no-winner))
      (prize-amount (get total-pot pool-data))
    )
    ;; Verify pool has ended
    (asserts! (>= stacks-block-height (get deadline pool-data)) err-pool-inactive)

    ;; Verify prize hasn't been claimed
    (asserts! (not (get claimed pool-data)) err-already-claimed)

    ;; Verify caller is the winner
    (asserts! (is-eq tx-sender winner) err-not-winner)

    ;; Mark pool as claimed
    (map-set pools
      { pool-id: pool-id }
      (merge pool-data { claimed: true })
    )

    ;; Transfer prize to winner
    (as-contract (stx-transfer? prize-amount tx-sender winner))
  )
)

(define-public (deactivate-pool (pool-id uint))
  (let
    (
      (pool-data (unwrap! (get-pool pool-id) err-pool-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set pools
      { pool-id: pool-id }
      (merge pool-data { active: false })
    )

    (ok true)
  )
)

;; private functions

(define-private (transfer-prize (pool-id uint) (winner principal) (amount uint))
  (as-contract (stx-transfer? amount tx-sender winner))
)
