;; title: grocery_delivery_route_management
;; version: 1.0.0
;; summary: Smart contract for Grocery Delivery Route Management

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-ROUTE u400)
(define-constant ERR-ROUTE-ACTIVE u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map routes
  {route-id: uint}
  {
    driver: principal,
    status: (string-ascii 20),
    created-at: uint,
    total-stops: uint,
    completed-stops: uint
  }
)

(define-map route-stops
  {route-id: uint, stop-number: uint}
  {
    customer-address: (string-ascii 100),
    delivery-status: (string-ascii 20),
    items-count: uint,
    completed-at: uint
  }
)

(define-map drivers
  {driver-principal: principal}
  {
    name: (string-ascii 50),
    active-route-id: (optional uint),
    total-deliveries: uint,
    rating: uint
  }
)

(define-data-var next-route-id uint u1)
(define-data-var total-routes uint u0)

(define-public (create-route (driver principal) (total-stops uint))
  (let
    ((route-id (var-get next-route-id)))
    (if (> total-stops u0)
      (begin
        (map-set routes
          {route-id: route-id}
          {
            driver: driver,
            status: "pending",
            created-at: burn-block-height,
            total-stops: total-stops,
            completed-stops: u0
          }
        )
        (var-set next-route-id (+ route-id u1))
        (var-set total-routes (+ (var-get total-routes) u1))
        (ok route-id)
      )
      (err ERR-INVALID-ROUTE)
    )
  )
)

(define-public (start-delivery (route-id uint))
  (let ((route (map-get? routes {route-id: route-id})))
    (if (is-some route)
      (let ((route-data (unwrap! route (err ERR-NOT-FOUND))))
        (if (is-eq (get status route-data) "pending")
          (begin
            (map-set routes
              {route-id: route-id}
              (merge route-data {status: "active"})
            )
            (ok true)
          )
          (err ERR-ROUTE-ACTIVE)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (complete-delivery-stop (route-id uint) (stop-number uint))
  (let ((stop (map-get? route-stops {route-id: route-id, stop-number: stop-number})))
    (if (is-some stop)
      (begin
        (map-set route-stops
          {route-id: route-id, stop-number: stop-number}
          (merge (unwrap! stop (err ERR-NOT-FOUND)) {delivery-status: "completed", completed-at: burn-block-height})
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (register-driver (driver principal) (name (string-ascii 50)))
  (begin
    (map-set drivers
      {driver-principal: driver}
      {
        name: name,
        active-route-id: none,
        total-deliveries: u0,
        rating: u5
      }
    )
    (ok true)
  )
)

(define-public (complete-route (route-id uint))
  (let ((route (map-get? routes {route-id: route-id})))
    (if (is-some route)
      (let ((route-data (unwrap! route (err ERR-NOT-FOUND))))
        (if (is-eq (get status route-data) "active")
          (begin
            (map-set routes
              {route-id: route-id}
              (merge route-data {status: "completed", completed-stops: (get total-stops route-data)})
            )
            (ok true)
          )
          (err ERR-INVALID-ROUTE)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-route-details (route-id uint))
  (map-get? routes {route-id: route-id})
)

(define-read-only (get-driver-info (driver principal))
  (map-get? drivers {driver-principal: driver})
)

(define-read-only (get-stop-details (route-id uint) (stop-number uint))
  (map-get? route-stops {route-id: route-id, stop-number: stop-number})
)
