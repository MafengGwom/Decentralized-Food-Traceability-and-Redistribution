(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-status (err u102))
(define-constant err-expired (err u103))
(define-constant urgent-expiry-threshold u10)
(define-constant warning-expiry-threshold u50)

(define-data-var next-food-id uint u1)
(define-data-var next-donation-id uint u1)

(define-map food-registry 
    { food-id: uint }
    {
        producer: principal,
        food-type: (string-ascii 64),
        quantity: uint,
        production-date: uint,
        expiry-date: uint,
        location: (string-ascii 64),
        status: (string-ascii 20)
    }
)

(define-map donations
    { donation-id: uint }
    {
        food-id: uint,
        donor: principal,
        recipient: principal,
        quantity: uint,
        status: (string-ascii 20)
    }
)

(define-map producer-ratings
    { producer: principal }
    { rating: uint }
)

(define-public (register-food (food-type (string-ascii 64)) (quantity uint) (expiry-date uint) (location (string-ascii 64)))
    (let ((food-id (var-get next-food-id)))
        (map-set food-registry
            { food-id: food-id }
            {
                producer: tx-sender,
                food-type: food-type,
                quantity: quantity,
                production-date: burn-block-height,
                expiry-date: expiry-date,
                location: location,
                status: "available"
            }
        )
        (var-set next-food-id (+ food-id u1))
        (ok food-id)
    )
)

(define-public (update-food-status (food-id uint) (new-status (string-ascii 20)))
    (let ((food (unwrap! (map-get? food-registry { food-id: food-id }) err-not-found)))
        (asserts! (is-eq (get producer food) tx-sender) err-owner-only)
        (ok (map-set food-registry
            { food-id: food-id }
            (merge food { status: new-status })))
    )
)

(define-public (create-donation (food-id uint) (quantity uint) (recipient principal))
    (let (
        (donation-id (var-get next-donation-id))
        (food (unwrap! (map-get? food-registry { food-id: food-id }) err-not-found))
    )
        (asserts! (is-eq (get producer food) tx-sender) err-owner-only)
        (asserts! (<= quantity (get quantity food)) err-invalid-status)
        (asserts! (> (get expiry-date food) burn-block-height) err-expired)
        
        (map-set donations
            { donation-id: donation-id }
            {
                food-id: food-id,
                donor: tx-sender,
                recipient: recipient,
                quantity: quantity,
                status: "pending"
            }
        )
        (var-set next-donation-id (+ donation-id u1))
        (ok donation-id)
    )
)

(define-public (accept-donation (donation-id uint))
    (let ((donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found)))
        (asserts! (is-eq (get recipient donation) tx-sender) err-owner-only)
        (ok (map-set donations
            { donation-id: donation-id }
            (merge donation { status: "accepted" })))
    )
)
(define-public (cancel-donation (donation-id uint))
    (let ((donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found)))
        (asserts! (is-eq (get donor donation) tx-sender) err-owner-only)
        (asserts! (is-eq (get status donation) "pending") err-invalid-status)
        (ok (map-set donations
            { donation-id: donation-id }
            (merge donation { status: "cancelled" })))
    )
)

(define-public (rate-producer (producer principal) (rating uint))
    (begin
        (asserts! (<= rating u5) (err u104))
        (ok (map-set producer-ratings
            { producer: producer }
            { rating: rating }))
    )
)

(define-read-only (get-food-info (food-id uint))
    (map-get? food-registry { food-id: food-id })
)

(define-read-only (get-donation-info (donation-id uint))
    (map-get? donations { donation-id: donation-id })
)

(define-read-only (get-producer-rating (producer principal))
    (default-to { rating: u0 }
        (map-get? producer-ratings { producer: producer }))
)

(define-read-only (get-expiry-status (food-id uint))
    (match (map-get? food-registry { food-id: food-id })
        food-data (let ((blocks-until-expiry (- (get expiry-date food-data) burn-block-height)))
            (if (<= blocks-until-expiry urgent-expiry-threshold)
                "urgent"
                (if (<= blocks-until-expiry warning-expiry-threshold)
                    "warning"
                    "safe")))
        "not-found"))

(define-read-only (check-food-expiry-status (food-id uint) (threshold uint))
    (match (map-get? food-registry { food-id: food-id })
        food-data (and 
            (is-eq (get status food-data) "available")
            (<= (- (get expiry-date food-data) burn-block-height) threshold))
        false))

(define-read-only (is-food-expiring-soon (food-id uint))
    (check-food-expiry-status food-id urgent-expiry-threshold))

(define-read-only (is-food-warning-expiry (food-id uint))
    (check-food-expiry-status food-id warning-expiry-threshold))

(define-public (transfer-food (food-id uint) (new-producer principal))
    (let ((food (unwrap! (map-get? food-registry { food-id: food-id }) err-not-found)))
        (asserts! (is-eq (get producer food) tx-sender) err-owner-only)
        (asserts! (is-eq (get status food) "available") err-invalid-status)
        (ok (map-set food-registry
            { food-id: food-id }
            (merge food { producer: new-producer })))
    )
)

(define-public (batch-register-food (food-list (list 10 { food-type: (string-ascii 64), quantity: uint, expiry-date: uint, location: (string-ascii 64) })))
    (ok (map batch-register-single food-list)))

(define-private (batch-register-single (food-data { food-type: (string-ascii 64), quantity: uint, expiry-date: uint, location: (string-ascii 64) }))
     (let ((food-id (var-get next-food-id)))
         (map-set food-registry
             { food-id: food-id }
             {
                 producer: tx-sender,
                 food-type: (get food-type food-data),
                 quantity: (get quantity food-data),
                 production-date: burn-block-height,
                 expiry-date: (get expiry-date food-data),
                 location: (get location food-data),
                 status: "available"
             }
         )
         (var-set next-food-id (+ food-id u1))
         food-id))

(define-public (split-food (food-id uint) (split-quantity uint))
     (let (
         (food (unwrap! (map-get? food-registry { food-id: food-id }) err-not-found))
         (new-food-id (var-get next-food-id))
     )
         (asserts! (is-eq (get producer food) tx-sender) err-owner-only)
         (asserts! (is-eq (get status food) "available") err-invalid-status)
         (asserts! (> split-quantity u0) err-invalid-status)
         (asserts! (<= split-quantity (get quantity food)) err-invalid-status)
         (map-set food-registry
             { food-id: food-id }
             (merge food { quantity: (- (get quantity food) split-quantity) })
         )
         (map-set food-registry
             { food-id: new-food-id }
             {
                 producer: tx-sender,
                 food-type: (get food-type food),
                 quantity: split-quantity,
                 production-date: (get production-date food),
                 expiry-date: (get expiry-date food),
                 location: (get location food),
                 status: "available"
             }
         )
         (var-set next-food-id (+ new-food-id u1))
         (ok new-food-id)
     )
)

(define-public (extend-expiry-date (food-id uint) (new-expiry-date uint))
    (let ((food (unwrap! (map-get? food-registry { food-id: food-id }) err-not-found)))
        (asserts! (is-eq (get producer food) tx-sender) err-owner-only)
        (asserts! (> new-expiry-date (get expiry-date food)) err-invalid-status)
        (ok (map-set food-registry
            { food-id: food-id }
            (merge food { expiry-date: new-expiry-date })))
    )
)
