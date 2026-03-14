;; title: gravel_driveway_registry
;; version: 1.0.0
;; summary: Smart contract for Gravel Driveway Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-driveways uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map driveways
  { driveway-id: uint }
  {
    owner: principal,
    address: (string-ascii 100),
    area-sqft: uint,
    gravel-depth-inches: uint,
    last-maintenance: uint,
    created-at: uint
  }
)

(define-map owner-driveways
  { owner: principal, index: uint }
  { driveway-id: uint }
)

(define-map maintenance-records
  { driveway-id: uint, record-index: uint }
  {
    maintenance-date: uint,
    gravel-added-lbs: uint,
    service-provider: principal
  }
)

(define-private (is-driveway-owner (driveway-id uint) (caller principal))
  (match (map-get? driveways { driveway-id: driveway-id })
    driveway (is-eq (get owner driveway) caller)
    false
  )
)

(define-public (register-driveway (address (string-ascii 100)) (area-sqft uint) (depth-inches uint))
  (let ((new-id (+ (var-get total-driveways) u1)))
    (if (and (> area-sqft u0) (> depth-inches u0))
      (begin
        (map-set driveways
          { driveway-id: new-id }
          {
            owner: tx-sender,
            address: address,
            area-sqft: area-sqft,
            gravel-depth-inches: depth-inches,
            last-maintenance: burn-block-height,
            created-at: burn-block-height
          }
        )
        (var-set total-driveways new-id)
        (ok new-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (log-maintenance (driveway-id uint) (gravel-lbs uint) (service-provider principal))
  (if (is-driveway-owner driveway-id tx-sender)
    (match (map-get? driveways { driveway-id: driveway-id })
      driveway
      (begin
        (map-set driveways
          { driveway-id: driveway-id }
          (merge driveway { last-maintenance: burn-block-height })
        )
        (map-set maintenance-records
          { driveway-id: driveway-id, record-index: u0 }
          {
            maintenance-date: burn-block-height,
            gravel-added-lbs: gravel-lbs,
            service-provider: service-provider
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (update-gravel-depth (driveway-id uint) (new-depth uint))
  (if (is-driveway-owner driveway-id tx-sender)
    (match (map-get? driveways { driveway-id: driveway-id })
      driveway
      (begin
        (map-set driveways
          { driveway-id: driveway-id }
          (merge driveway { gravel-depth-inches: new-depth })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-read-only (get-driveway (driveway-id uint))
  (map-get? driveways { driveway-id: driveway-id })
)

(define-read-only (get-total-driveways)
  (ok (var-get total-driveways))
)

(define-read-only (get-maintenance-record (driveway-id uint) (record-index uint))
  (map-get? maintenance-records { driveway-id: driveway-id, record-index: record-index })
)
