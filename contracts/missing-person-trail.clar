;; Digital Missing Person Trail Recorder
;; A blockchain-based system for recording and verifying witness sightings of missing persons

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-verification (err u105))
(define-constant err-case-closed (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-input (err u108))
(define-constant err-not-authorized-investigator (err u109))

;; Case status constants
(define-constant status-active u1)
(define-constant status-resolved u2)
(define-constant status-closed u3)

;; Verification level constants
(define-constant verification-unverified u0)
(define-constant verification-preliminary u1)
(define-constant verification-confirmed u2)
(define-constant verification-law-enforcement u3)

;; Data Variables
(define-data-var case-counter uint u0)
(define-data-var sighting-counter uint u0)
(define-data-var reward-pool uint u0)

;; Data Maps

;; Missing person cases
(define-map missing-persons
  { case-id: uint }
  {
    name: (string-ascii 100),
    age: uint,
    height-cm: uint,
    weight-kg: uint,
    hair-color: (string-ascii 20),
    eye-color: (string-ascii 20),
    last-seen-location: (string-ascii 200),
    last-seen-block: uint,
    description: (string-ascii 500),
    reporter: principal,
    status: uint,
    priority-level: uint,
    total-sightings: uint,
    verified-sightings: uint,
    created-at: uint
  }
)

;; Authorized investigators per case
(define-map case-investigators
  { case-id: uint, investigator: principal }
  { authorized: bool, added-at: uint }
)

;; Witness sightings
(define-map sightings
  { sighting-id: uint }
  {
    case-id: uint,
    witness: principal,
    location: (string-ascii 200),
    location-lat: int,
    location-lon: int,
    sighting-block: uint,
    description: (string-ascii 500),
    physical-match-score: uint,
    verification-level: uint,
    verified-by: (optional principal),
    verified-at: (optional uint),
    reward-paid: uint,
    submitted-at: uint
  }
)

;; Witness profiles
(define-map witnesses
  { witness: principal }
  {
    total-submissions: uint,
    verified-submissions: uint,
    credibility-score: uint,
    total-rewards-earned: uint,
    first-submission: uint,
    last-submission: uint
  }
)

;; Case updates and notes
(define-map case-updates
  { case-id: uint, update-id: uint }
  {
    investigator: principal,
    update-type: (string-ascii 50),
    notes: (string-ascii 500),
    updated-at: uint
  }
)

;; Update counter per case
(define-map case-update-counter
  { case-id: uint }
  { count: uint }
)

;; Sighting verification history
(define-map verification-history
  { sighting-id: uint, verifier: principal }
  {
    previous-level: uint,
    new-level: uint,
    notes: (string-ascii 200),
    verified-at: uint
  }
)

;; Private Functions

(define-private (is-case-investigator (case-id uint) (investigator principal))
  (default-to false
    (get authorized (map-get? case-investigators { case-id: case-id, investigator: investigator }))
  )
)

(define-private (calculate-credibility-score (verified uint) (total uint))
  (if (is-eq total u0)
    u50
    (/ (* verified u100) total)
  )
)

(define-private (update-witness-stats (witness principal) (verified bool) (current-height uint))
  (let
    (
      (existing-witness (map-get? witnesses { witness: witness }))
      (current-stats (default-to
        { 
          total-submissions: u0,
          verified-submissions: u0,
          credibility-score: u50,
          total-rewards-earned: u0,
          first-submission: u0,
          last-submission: u0
        }
        existing-witness
      ))
      (new-total (+ (get total-submissions current-stats) u1))
      (new-verified (if verified
        (+ (get verified-submissions current-stats) u1)
        (get verified-submissions current-stats)
      ))
      (first-sub (if (is-none existing-witness)
        current-height
        (get first-submission current-stats)
      ))
    )
    (map-set witnesses
      { witness: witness }
      {
        total-submissions: new-total,
        verified-submissions: new-verified,
        credibility-score: (calculate-credibility-score new-verified new-total),
        total-rewards-earned: (get total-rewards-earned current-stats),
        first-submission: first-sub,
        last-submission: current-height
      }
    )
  )
)

;; Public Functions

;; Register a new missing person case
(define-public (register-missing-person
  (name (string-ascii 100))
  (age uint)
  (height-cm uint)
  (weight-kg uint)
  (hair-color (string-ascii 20))
  (eye-color (string-ascii 20))
  (last-seen-location (string-ascii 200))
  (description (string-ascii 500))
  (priority-level uint)
)
  (let
    (
      (new-case-id (+ (var-get case-counter) u1))
    )
    (asserts! (> age u0) err-invalid-input)
    (asserts! (> height-cm u0) err-invalid-input)
    (asserts! (> weight-kg u0) err-invalid-input)
    (asserts! (<= priority-level u5) err-invalid-input)
    
    (map-set missing-persons
      { case-id: new-case-id }
      {
        name: name,
        age: age,
        height-cm: height-cm,
        weight-kg: weight-kg,
        hair-color: hair-color,
        eye-color: eye-color,
        last-seen-location: last-seen-location,
        last-seen-block: stacks-block-height,
        description: description,
        reporter: tx-sender,
        status: status-active,
        priority-level: priority-level,
        total-sightings: u0,
        verified-sightings: u0,
        created-at: stacks-block-height
      }
    )
    
    ;; Auto-authorize reporter as investigator
    (map-set case-investigators
      { case-id: new-case-id, investigator: tx-sender }
      { authorized: true, added-at: stacks-block-height }
    )
    
    (var-set case-counter new-case-id)
    (ok new-case-id)
  )
)

;; Submit a witness sighting
(define-public (submit-sighting
  (case-id uint)
  (location (string-ascii 200))
  (location-lat int)
  (location-lon int)
  (description (string-ascii 500))
  (physical-match-score uint)
)
  (let
    (
      (case-data (unwrap! (map-get? missing-persons { case-id: case-id }) err-not-found))
      (new-sighting-id (+ (var-get sighting-counter) u1))
    )
    (asserts! (is-eq (get status case-data) status-active) err-case-closed)
    (asserts! (<= physical-match-score u100) err-invalid-input)
    
    (map-set sightings
      { sighting-id: new-sighting-id }
      {
        case-id: case-id,
        witness: tx-sender,
        location: location,
        location-lat: location-lat,
        location-lon: location-lon,
        sighting-block: stacks-block-height,
        description: description,
        physical-match-score: physical-match-score,
        verification-level: verification-unverified,
        verified-by: none,
        verified-at: none,
        reward-paid: u0,
        submitted-at: stacks-block-height
      }
    )
    
    ;; Update case statistics
    (map-set missing-persons
      { case-id: case-id }
      (merge case-data { total-sightings: (+ (get total-sightings case-data) u1) })
    )
    
    ;; Update witness stats
    (update-witness-stats tx-sender false stacks-block-height)
    
    (var-set sighting-counter new-sighting-id)
    (ok new-sighting-id)
  )
)

;; Verify a sighting
(define-public (verify-sighting
  (sighting-id uint)
  (verification-level uint)
  (notes (string-ascii 200))
)
  (let
    (
      (sighting-data (unwrap! (map-get? sightings { sighting-id: sighting-id }) err-not-found))
      (case-data (unwrap! (map-get? missing-persons { case-id: (get case-id sighting-data) }) err-not-found))
      (previous-level (get verification-level sighting-data))
    )
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-case-investigator (get case-id sighting-data) tx-sender)
    ) err-unauthorized)
    (asserts! (<= verification-level verification-law-enforcement) err-invalid-verification)
    
    ;; Update sighting verification
    (map-set sightings
      { sighting-id: sighting-id }
      (merge sighting-data {
        verification-level: verification-level,
        verified-by: (some tx-sender),
        verified-at: (some stacks-block-height)
      })
    )
    
    ;; Record verification history
    (map-set verification-history
      { sighting-id: sighting-id, verifier: tx-sender }
      {
        previous-level: previous-level,
        new-level: verification-level,
        notes: notes,
        verified-at: stacks-block-height
      }
    )
    
    ;; Update witness credibility if newly verified
    (if (and
      (is-eq previous-level verification-unverified)
      (>= verification-level verification-preliminary)
    )
      (begin
        (update-witness-stats (get witness sighting-data) true stacks-block-height)
        (map-set missing-persons
          { case-id: (get case-id sighting-data) }
          (merge case-data { verified-sightings: (+ (get verified-sightings case-data) u1) })
        )
      )
      true
    )
    
    (ok true)
  )
)

;; Authorize an investigator for a case
(define-public (authorize-investigator (case-id uint) (investigator principal))
  (let
    (
      (case-data (unwrap! (map-get? missing-persons { case-id: case-id }) err-not-found))
    )
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get reporter case-data))
      (is-case-investigator case-id tx-sender)
    ) err-unauthorized)
    
    (map-set case-investigators
      { case-id: case-id, investigator: investigator }
      { authorized: true, added-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Remove investigator authorization
(define-public (revoke-investigator (case-id uint) (investigator principal))
  (let
    (
      (case-data (unwrap! (map-get? missing-persons { case-id: case-id }) err-not-found))
    )
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get reporter case-data))
    ) err-unauthorized)
    
    (map-set case-investigators
      { case-id: case-id, investigator: investigator }
      { authorized: false, added-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Update case status
(define-public (update-case-status (case-id uint) (new-status uint))
  (let
    (
      (case-data (unwrap! (map-get? missing-persons { case-id: case-id }) err-not-found))
    )
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-eq tx-sender (get reporter case-data))
      (is-case-investigator case-id tx-sender)
    ) err-unauthorized)
    (asserts! (<= new-status status-closed) err-invalid-status)
    
    (map-set missing-persons
      { case-id: case-id }
      (merge case-data { status: new-status })
    )
    (ok true)
  )
)

;; Add investigation update
(define-public (add-case-update
  (case-id uint)
  (update-type (string-ascii 50))
  (notes (string-ascii 500))
)
  (let
    (
      (case-data (unwrap! (map-get? missing-persons { case-id: case-id }) err-not-found))
      (current-count (default-to { count: u0 } (map-get? case-update-counter { case-id: case-id })))
      (new-update-id (+ (get count current-count) u1))
    )
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-case-investigator case-id tx-sender)
    ) err-not-authorized-investigator)
    
    (map-set case-updates
      { case-id: case-id, update-id: new-update-id }
      {
        investigator: tx-sender,
        update-type: update-type,
        notes: notes,
        updated-at: stacks-block-height
      }
    )
    
    (map-set case-update-counter
      { case-id: case-id }
      { count: new-update-id }
    )
    
    (ok new-update-id)
  )
)

;; Reward witness for verified sighting
(define-public (reward-witness (sighting-id uint) (amount uint))
  (let
    (
      (sighting-data (unwrap! (map-get? sightings { sighting-id: sighting-id }) err-not-found))
      (witness-data (default-to
        {
          total-submissions: u0,
          verified-submissions: u0,
          credibility-score: u50,
          total-rewards-earned: u0,
          first-submission: stacks-block-height,
          last-submission: stacks-block-height
        }
        (map-get? witnesses { witness: (get witness sighting-data) })
      ))
    )
    (asserts! (or
      (is-eq tx-sender contract-owner)
      (is-case-investigator (get case-id sighting-data) tx-sender)
    ) err-unauthorized)
    (asserts! (>= (get verification-level sighting-data) verification-confirmed) err-invalid-verification)
    (asserts! (>= (var-get reward-pool) amount) err-insufficient-funds)
    
    ;; Update sighting reward
    (map-set sightings
      { sighting-id: sighting-id }
      (merge sighting-data { reward-paid: (+ (get reward-paid sighting-data) amount) })
    )
    
    ;; Update witness rewards
    (map-set witnesses
      { witness: (get witness sighting-data) }
      (merge witness-data { total-rewards-earned: (+ (get total-rewards-earned witness-data) amount) })
    )
    
    (var-set reward-pool (- (var-get reward-pool) amount))
    (ok true)
  )
)

;; Add funds to reward pool
(define-public (fund-reward-pool (amount uint))
  (begin
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-case (case-id uint))
  (map-get? missing-persons { case-id: case-id })
)

(define-read-only (get-sighting (sighting-id uint))
  (map-get? sightings { sighting-id: sighting-id })
)

(define-read-only (get-witness-profile (witness principal))
  (map-get? witnesses { witness: witness })
)

(define-read-only (get-case-update (case-id uint) (update-id uint))
  (map-get? case-updates { case-id: case-id, update-id: update-id })
)

(define-read-only (get-case-update-count (case-id uint))
  (default-to { count: u0 } (map-get? case-update-counter { case-id: case-id }))
)

(define-read-only (is-authorized-investigator (case-id uint) (investigator principal))
  (is-case-investigator case-id investigator)
)

(define-read-only (get-total-cases)
  (var-get case-counter)
)

(define-read-only (get-total-sightings)
  (var-get sighting-counter)
)

(define-read-only (get-reward-pool)
  (var-get reward-pool)
)

(define-read-only (get-verification-history (sighting-id uint) (verifier principal))
  (map-get? verification-history { sighting-id: sighting-id, verifier: verifier })
)

;; title: missing-person-trail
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

