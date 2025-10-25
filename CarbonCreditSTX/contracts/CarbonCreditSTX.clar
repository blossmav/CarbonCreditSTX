;; CarbonCredit STX - Environmental Impact Tracking System
;; Track carbon offsets and environmental initiatives across organizations

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INITIATIVE-NOT-FOUND (err u401))
(define-constant ERR-INVALID-CREDITS (err u402))
(define-constant ERR-NOT-STAKEHOLDER (err u403))

;; Data variables
(define-data-var initiative-counter uint u0)

;; Data maps
(define-map initiatives
  { initiative-id: uint }
  {
    description: (string-ascii 50),
    coordinator: principal,
    active: bool
  }
)

(define-map stakeholders
  { initiative-id: uint, entity: principal }
  { participating: bool }
)

(define-map carbon-accounts
  { initiative-id: uint, entity: principal }
  { credit-balance: int }
)

;; Launch environmental initiative
(define-public (launch-initiative (description (string-ascii 50)))
  (let
    (
      (initiative-id (+ (var-get initiative-counter) u1))
    )
    (map-set initiatives
      { initiative-id: initiative-id }
      {
        description: description,
        coordinator: tx-sender,
        active: true
      }
    )
    (map-set stakeholders
      { initiative-id: initiative-id, entity: tx-sender }
      { participating: true }
    )
    (map-set carbon-accounts
      { initiative-id: initiative-id, entity: tx-sender }
      { credit-balance: 0 }
    )
    (var-set initiative-counter initiative-id)
    (ok initiative-id)
  )
)

;; Register stakeholder organization
(define-public (register-stakeholder (initiative-id uint) (organization principal))
  (let
    (
      (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) ERR-INITIATIVE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get coordinator initiative)) ERR-NOT-AUTHORIZED)
    
    (map-set stakeholders
      { initiative-id: initiative-id, entity: organization }
      { participating: true }
    )
    (map-set carbon-accounts
      { initiative-id: initiative-id, entity: organization }
      { credit-balance: 0 }
    )
    (ok true)
  )
)

;; Allocate carbon credits between entities
(define-public (allocate-credits (initiative-id uint) (credit-amount uint) (recipient-entity principal))
  (let
    (
      (allocator tx-sender)
      (portion (/ credit-amount u2))
      (initiative (unwrap! (map-get? initiatives { initiative-id: initiative-id }) ERR-INITIATIVE-NOT-FOUND))
      (allocator-credits (default-to 0 (get credit-balance (map-get? carbon-accounts { initiative-id: initiative-id, entity: allocator }))))
      (recipient-credits (default-to 0 (get credit-balance (map-get? carbon-accounts { initiative-id: initiative-id, entity: recipient-entity }))))
    )
    (asserts! (> credit-amount u0) ERR-INVALID-CREDITS)
    (asserts! (is-some (map-get? stakeholders { initiative-id: initiative-id, entity: allocator })) ERR-NOT-STAKEHOLDER)
    (asserts! (is-some (map-get? stakeholders { initiative-id: initiative-id, entity: recipient-entity })) ERR-NOT-STAKEHOLDER)
    
    (map-set carbon-accounts
      { initiative-id: initiative-id, entity: allocator }
      { credit-balance: (+ allocator-credits (- (to-int credit-amount) (to-int portion))) }
    )
    (map-set carbon-accounts
      { initiative-id: initiative-id, entity: recipient-entity }
      { credit-balance: (- recipient-credits (to-int portion)) }
    )
    
    (ok true)
  )
)

;; Read-only functions
(define-read-only (query-initiative (initiative-id uint))
  (map-get? initiatives { initiative-id: initiative-id })
)

(define-read-only (query-credits (initiative-id uint) (entity principal))
  (default-to 0 
    (get credit-balance (map-get? carbon-accounts { initiative-id: initiative-id, entity: entity }))
  )
)

(define-read-only (query-initiative-counter)
  (var-get initiative-counter)
)