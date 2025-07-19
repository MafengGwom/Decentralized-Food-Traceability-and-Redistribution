(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-status (err u102))
(define-constant err-expired (err u103))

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