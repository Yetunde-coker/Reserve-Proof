;; ReserveProof - Central Bank and Sovereign Wealth Fund Bitcoin Reserves Attestation
;; Advanced system for proving Bitcoin reserves on Stacks blockchain with audit trails

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-entity-not-found (err u103))
(define-constant err-auditor-not-found (err u104))
(define-constant err-invalid-rating (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-cooldown-active (err u107))
(define-constant err-invalid-threshold (err u108))

;; Data Variables
(define-data-var attestation-counter uint u0)
(define-data-var auditor-counter uint u0)
(define-data-var min-attestation-interval uint u144) ;; ~24 hours in blocks
(define-data-var global-reserve-total uint u0)
(define-data-var alert-threshold-percentage uint u10) ;; 10% change alert

;; Data Maps
;; Store authorized entities (central banks, sovereign wealth funds)
(define-map authorized-entities 
  principal 
  {
    name: (string-ascii 100),
    entity-type: (string-ascii 50),
    country: (string-ascii 50),
    active: bool,
    verification-level: uint,
    joined-at: uint
  }
)

;; Store reserve attestations
(define-map reserve-attestations
  uint
  {
    entity: principal,
    btc-amount: uint,
    btc-address: (string-ascii 64),
    proof-hash: (buff 32),
    timestamp: uint,
    block-height: uint,
    verified: bool,
    auditor: (optional principal),
    notes: (string-ascii 256)
  }
)

;; Store current reserves by entity
(define-map current-reserves
  principal
  {
    total-btc: uint,
    last-updated: uint,
    attestation-count: uint,
    last-attestation-id: uint,
    verified-by-auditor: bool
  }
)

;; Auditor management
(define-map auditors
  principal
  {
    auditor-id: uint,
    name: (string-ascii 100),
    active: bool,
    audits-completed: uint,
    reputation-score: uint
  }
)

;; Audit history
(define-map audit-records
  uint
  {
    auditor: principal,
    entity: principal,
    attestation-id: uint,
    verified: bool,
    audit-report-hash: (buff 32),
    timestamp: uint
  }
)

;; Historical snapshots for tracking changes
(define-map reserve-snapshots
  { entity: principal, snapshot-id: uint }
  {
    btc-amount: uint,
    timestamp: uint,
    percentage-change: int
  }
)

;; Entity snapshot counter
(define-map entity-snapshot-count principal uint)

;; Alert system
(define-map reserve-alerts
  uint
  {
    entity: principal,
    alert-type: (string-ascii 50),
    old-amount: uint,
    new-amount: uint,
    timestamp: uint,
    acknowledged: bool
  }
)

(define-data-var alert-counter uint u0)

;; Delegation system - entities can delegate attestation authority
(define-map delegated-attestors
  { entity: principal, delegate: principal }
  {
    active: bool,
    granted-at: uint,
    permissions: uint ;; bitmap for permission levels
  }
)

;; Read-only functions

(define-read-only (get-entity-info (entity principal))
  (map-get? authorized-entities entity)
)

(define-read-only (get-attestation (attestation-id uint))
  (map-get? reserve-attestations attestation-id)
)

(define-read-only (get-current-reserves (entity principal))
  (map-get? current-reserves entity)
)

(define-read-only (get-attestation-count)
  (var-get attestation-counter)
)

(define-read-only (get-global-reserves)
  (var-get global-reserve-total)
)

(define-read-only (is-authorized (entity principal))
  (match (map-get? authorized-entities entity)
    entry (get active entry)
    false
  )
)

(define-read-only (get-auditor-info (auditor principal))
  (map-get? auditors auditor)
)

(define-read-only (get-audit-record (audit-id uint))
  (map-get? audit-records audit-id)
)

(define-read-only (get-entity-snapshot (entity principal) (snapshot-id uint))
  (map-get? reserve-snapshots { entity: entity, snapshot-id: snapshot-id })
)

(define-read-only (get-entity-snapshot-count (entity principal))
  (default-to u0 (map-get? entity-snapshot-count entity))
)

(define-read-only (get-alert (alert-id uint))
  (map-get? reserve-alerts alert-id)
)

(define-read-only (check-delegation (entity principal) (delegate principal))
  (map-get? delegated-attestors { entity: entity, delegate: delegate })
)

(define-read-only (calculate-percentage-change (old-amount uint) (new-amount uint))
  (if (is-eq old-amount u0)
    u0
    (/ (* (if (> new-amount old-amount)
            (- new-amount old-amount)
            (- old-amount new-amount))
          u100)
       old-amount)
  )
)

;; Public functions

;; Add authorized entity (only contract owner)
(define-public (add-authorized-entity 
    (entity principal) 
    (name (string-ascii 100))
    (entity-type (string-ascii 50))
    (country (string-ascii 50))
    (verification-level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-entities entity {
      name: name,
      entity-type: entity-type,
      country: country,
      active: true,
      verification-level: verification-level,
      joined-at: stacks-block-height
    }))
  )
)

;; Update entity verification level
(define-public (update-verification-level (entity principal) (new-level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? authorized-entities entity)
      entry (ok (map-set authorized-entities entity 
        (merge entry { verification-level: new-level })))
      err-entity-not-found
    )
  )
)

;; Deactivate entity (only contract owner)
(define-public (deactivate-entity (entity principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? authorized-entities entity)
      entry (ok (map-set authorized-entities entity 
        (merge entry { active: false })))
      err-entity-not-found
    )
  )
)

;; Add auditor
(define-public (add-auditor (auditor principal) (name (string-ascii 100)))
  (let
    (
      (auditor-id (+ (var-get auditor-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set auditors auditor {
      auditor-id: auditor-id,
      name: name,
      active: true,
      audits-completed: u0,
      reputation-score: u100
    })
    (var-set auditor-counter auditor-id)
    (ok auditor-id)
  )
)

;; Update auditor reputation
(define-public (update-auditor-reputation (auditor principal) (new-score uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-rating)
    (match (map-get? auditors auditor)
      entry (ok (map-set auditors auditor 
        (merge entry { reputation-score: new-score })))
      err-auditor-not-found
    )
  )
)

;; Delegate attestation authority
(define-public (delegate-attestor (delegate principal) (permissions uint))
  (begin
    (asserts! (is-authorized tx-sender) err-not-authorized)
    (ok (map-set delegated-attestors 
      { entity: tx-sender, delegate: delegate }
      {
        active: true,
        granted-at: stacks-block-height,
        permissions: permissions
      }))
  )
)

;; Revoke delegation
(define-public (revoke-delegation (delegate principal))
  (begin
    (asserts! (is-authorized tx-sender) err-not-authorized)
    (match (map-get? delegated-attestors { entity: tx-sender, delegate: delegate })
      entry (ok (map-set delegated-attestors 
        { entity: tx-sender, delegate: delegate }
        (merge entry { active: false })))
      err-entity-not-found
    )
  )
)

;; Submit reserve attestation (only authorized entities or delegates)
(define-public (attest-reserves 
    (btc-amount uint)
    (btc-address (string-ascii 64))
    (proof-hash (buff 32))
    (notes (string-ascii 256)))
  (let
    (
      (attestation-id (+ (var-get attestation-counter) u1))
      (current-block stacks-block-height)
      (attesting-entity (if (is-authorized tx-sender)
                          tx-sender
                          (get-delegated-entity tx-sender)))
      (old-reserves (get-current-reserves attesting-entity))
    )
    ;; Check authorization (direct or delegated)
    (asserts! (or (is-authorized tx-sender) 
                  (is-valid-delegate attesting-entity tx-sender)) 
              err-not-authorized)
    (asserts! (> btc-amount u0) err-invalid-amount)
    
    ;; Check cooldown period
    (match old-reserves
      reserves (asserts! 
        (>= (- stacks-block-height (get last-updated reserves)) 
            (var-get min-attestation-interval))
        err-cooldown-active)
      true
    )
    
    ;; Store attestation
    (map-set reserve-attestations attestation-id {
      entity: attesting-entity,
      btc-amount: btc-amount,
      btc-address: btc-address,
      proof-hash: proof-hash,
      timestamp: stacks-block-height,
      block-height: current-block,
      verified: false,
      auditor: none,
      notes: notes
    })
    
    ;; Create snapshot and check for alerts
    (match old-reserves
      reserves (begin
        (create-snapshot attesting-entity btc-amount (get total-btc reserves))
        (check-and-create-alert attesting-entity (get total-btc reserves) btc-amount)
        (var-set global-reserve-total 
          (- (+ (var-get global-reserve-total) btc-amount) (get total-btc reserves)))
      )
      (var-set global-reserve-total (+ (var-get global-reserve-total) btc-amount))
    )
    
    ;; Update current reserves
    (match old-reserves
      existing-reserves
        (map-set current-reserves attesting-entity {
          total-btc: btc-amount,
          last-updated: stacks-block-height,
          attestation-count: (+ (get attestation-count existing-reserves) u1),
          last-attestation-id: attestation-id,
          verified-by-auditor: false
        })
      (map-set current-reserves attesting-entity {
        total-btc: btc-amount,
        last-updated: stacks-block-height,
        attestation-count: u1,
        last-attestation-id: attestation-id,
        verified-by-auditor: false
      })
    )
    
    ;; Increment counter
    (var-set attestation-counter attestation-id)
    (ok attestation-id)
  )
)

;; Auditor verifies attestation
(define-public (verify-attestation 
    (attestation-id uint)
    (verified bool)
    (audit-report-hash (buff 32)))
  (let
    (
      (audit-id (+ (var-get auditor-counter) u1))
    )
    (match (map-get? auditors tx-sender)
      auditor-info 
        (begin
          (asserts! (get active auditor-info) err-not-authorized)
          (match (map-get? reserve-attestations attestation-id)
            attestation
              (begin
                ;; Update attestation
                (map-set reserve-attestations attestation-id
                  (merge attestation {
                    verified: verified,
                    auditor: (some tx-sender)
                  }))
                
                ;; Record audit
                (map-set audit-records audit-id {
                  auditor: tx-sender,
                  entity: (get entity attestation),
                  attestation-id: attestation-id,
                  verified: verified,
                  audit-report-hash: audit-report-hash,
                  timestamp: stacks-block-height
                })
                
                ;; Update auditor stats
                (map-set auditors tx-sender
                  (merge auditor-info {
                    audits-completed: (+ (get audits-completed auditor-info) u1)
                  }))
                
                ;; Update entity verification status
                (match (map-get? current-reserves (get entity attestation))
                  reserves (map-set current-reserves (get entity attestation)
                    (merge reserves { verified-by-auditor: verified }))
                  false
                )
                
                (ok audit-id)
              )
            err-entity-not-found
          )
        )
      err-auditor-not-found
    )
  )
)

;; Acknowledge alert
(define-public (acknowledge-alert (alert-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? reserve-alerts alert-id)
      alert (ok (map-set reserve-alerts alert-id
        (merge alert { acknowledged: true })))
      err-entity-not-found
    )
  )
)

;; Update minimum attestation interval
(define-public (set-attestation-interval (new-interval uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-attestation-interval new-interval)
    (ok true)
  )
)

;; Update alert threshold
(define-public (set-alert-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-threshold u100) err-invalid-threshold)
    (var-set alert-threshold-percentage new-threshold)
    (ok true)
  )
)

;; Private helper functions

(define-private (get-delegated-entity (delegate principal))
  contract-owner ;; Placeholder - would need to iterate to find entity
)

(define-private (is-valid-delegate (entity principal) (delegate principal))
  (match (map-get? delegated-attestors { entity: entity, delegate: delegate })
    delegation (get active delegation)
    false
  )
)

(define-private (create-snapshot (entity principal) (new-amount uint) (old-amount uint))
  (let
    (
      (snapshot-count (get-entity-snapshot-count entity))
      (new-snapshot-id (+ snapshot-count u1))
      (pct-change (calculate-percentage-change old-amount new-amount))
      (change-as-int (to-int pct-change))
    )
    (map-set reserve-snapshots 
      { entity: entity, snapshot-id: new-snapshot-id }
      {
        btc-amount: new-amount,
        timestamp: stacks-block-height,
        percentage-change: (if (> new-amount old-amount) 
                             change-as-int
                             (* -1 change-as-int))
      })
    (map-set entity-snapshot-count entity new-snapshot-id)
  )
)

(define-private (check-and-create-alert 
    (entity principal) 
    (old-amount uint) 
    (new-amount uint))
  (let
    (
      (pct-change (calculate-percentage-change old-amount new-amount))
      (threshold (var-get alert-threshold-percentage))
      (alert-id (+ (var-get alert-counter) u1))
    )
    (if (>= pct-change threshold)
      (begin
        (map-set reserve-alerts alert-id {
          entity: entity,
          alert-type: "LARGE_CHANGE",
          old-amount: old-amount,
          new-amount: new-amount,
          timestamp: stacks-block-height,
          acknowledged: false
        })
        (var-set alert-counter alert-id)
        true
      )
      false
    )
  )
)

;; Initialize contract
(begin
  (map-set authorized-entities contract-owner {
    name: "Contract Owner",
    entity-type: "Administrator",
    country: "N/A",
    active: true,
    verification-level: u5,
    joined-at: stacks-block-height
  })
)