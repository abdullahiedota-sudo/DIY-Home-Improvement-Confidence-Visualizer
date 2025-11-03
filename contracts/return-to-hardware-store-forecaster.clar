;; title: return-to-hardware-store-forecaster
;; version: 1.0.0
;; summary: Projects the inevitable 4th trip for screws
;; description: Tracks hardware store visits, purchase patterns, and predicts
;;              future trips based on DIY project complexity and past behavior.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-AMOUNT (err u201))
(define-constant ERR-PROJECT-NOT-FOUND (err u202))
(define-constant ERR-TRIP-NOT-FOUND (err u203))
(define-constant ERR-ALREADY-COMPLETED (err u204))
(define-constant ERR-INVALID-INPUT (err u205))
(define-constant MAX-ITEMS-PER-TRIP u50)
(define-constant PREDICTION-THRESHOLD u75)
(define-constant MAX-PROJECT-NAME-LENGTH u100)

;; Data Variables
(define-data-var total-shopping-projects uint u0)
(define-data-var total-store-trips uint u0)
(define-data-var global-average-trips uint u3)
(define-data-var total-items-purchased uint u0)

;; Data Maps

;; Map to store shopping project information
(define-map shopping-projects
    { project-id: uint }
    {
        owner: principal,
        project-name: (string-ascii 100),
        project-complexity: uint,
        total-trips: uint,
        items-needed: uint,
        items-acquired: uint,
        project-complete: bool,
        started-at: uint,
        completed-at: (optional uint)
    }
)

;; Map to store individual store trip details
(define-map store-trips
    { project-id: uint, trip-number: uint }
    {
        items-purchased: uint,
        items-returned: uint,
        forgot-something: bool,
        wrong-items: bool,
        trip-reason: (string-ascii 200),
        total-spent: uint,
        timestamp: uint
    }
)

;; Map to track user's shopping projects
(define-map user-shopping-projects
    { user: principal }
    { project-ids: (list 100 uint) }
)

;; Map to store prediction metrics
(define-map project-predictions
    { project-id: uint }
    {
        predicted-total-trips: uint,
        predicted-forgotten-items: uint,
        prediction-accuracy: uint,
        frustration-index: uint
    }
)

;; Map to track item categories purchased
(define-map trip-items
    { project-id: uint, trip-number: uint, item-index: uint }
    {
        item-name: (string-ascii 50),
        quantity: uint,
        was-planned: bool,
        is-return: bool
    }
)

;; Public Functions

;; Start a new hardware store shopping project
(define-public (start-shopping-project 
    (project-name (string-ascii 100)) 
    (project-complexity uint) 
    (items-needed uint)
)
    (let
        (
            (project-id (+ (var-get total-shopping-projects) u1))
            (user tx-sender)
            (predicted-trips (calculate-predicted-trips project-complexity items-needed))
        )
        (asserts! (and (> project-complexity u0) (<= project-complexity u100)) ERR-INVALID-INPUT)
        (asserts! (> items-needed u0) ERR-INVALID-INPUT)
        
        ;; Create shopping project
        (map-set shopping-projects
            { project-id: project-id }
            {
                owner: user,
                project-name: project-name,
                project-complexity: project-complexity,
                total-trips: u0,
                items-needed: items-needed,
                items-acquired: u0,
                project-complete: false,
                started-at: stacks-block-height,
                completed-at: none
            }
        )
        
        ;; Initialize predictions
        (map-set project-predictions
            { project-id: project-id }
            {
                predicted-total-trips: predicted-trips,
                predicted-forgotten-items: (/ items-needed u3),
                prediction-accuracy: u50,
                frustration-index: u0
            }
        )
        
        ;; Update user's project list
        (match (map-get? user-shopping-projects { user: user })
            existing-data
                (map-set user-shopping-projects
                    { user: user }
                    { project-ids: (unwrap-panic (as-max-len? (append (get project-ids existing-data) project-id) u100)) }
                )
            (map-set user-shopping-projects
                { user: user }
                { project-ids: (list project-id) }
            )
        )
        
        ;; Increment total projects
        (var-set total-shopping-projects project-id)
        (ok project-id)
    )
)

;; Record a store trip
(define-public (record-store-trip
    (project-id uint)
    (items-purchased uint)
    (items-returned uint)
    (forgot-something bool)
    (wrong-items bool)
    (trip-reason (string-ascii 200))
    (total-spent uint)
)
    (let
        (
            (project (unwrap! (map-get? shopping-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
            (trip-number (+ (get total-trips project) u1))
            (new-items-acquired (+ (get items-acquired project) items-purchased))
            (global-trips (+ (var-get total-store-trips) u1))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner project) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get project-complete project)) ERR-ALREADY-COMPLETED)
        
        ;; Validate inputs
        (asserts! (<= items-purchased MAX-ITEMS-PER-TRIP) ERR-INVALID-INPUT)
        (asserts! (<= items-returned items-purchased) ERR-INVALID-INPUT)
        
        ;; Record the trip
        (map-set store-trips
            { project-id: project-id, trip-number: trip-number }
            {
                items-purchased: items-purchased,
                items-returned: items-returned,
                forgot-something: forgot-something,
                wrong-items: wrong-items,
                trip-reason: trip-reason,
                total-spent: total-spent,
                timestamp: stacks-block-height
            }
        )
        
        ;; Update project
        (map-set shopping-projects
            { project-id: project-id }
            (merge project {
                total-trips: trip-number,
                items-acquired: new-items-acquired
            })
        )
        
        ;; Update predictions and frustration
        (update-project-predictions project-id trip-number forgot-something wrong-items)
        
        ;; Update global counters
        (var-set total-store-trips global-trips)
        (var-set total-items-purchased (+ (var-get total-items-purchased) items-purchased))
        
        (ok trip-number)
    )
)

;; Add item details to a trip
(define-public (add-trip-item
    (project-id uint)
    (trip-number uint)
    (item-index uint)
    (item-name (string-ascii 50))
    (quantity uint)
    (was-planned bool)
    (is-return bool)
)
    (let
        (
            (project (unwrap! (map-get? shopping-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
            (trip (unwrap! (map-get? store-trips { project-id: project-id, trip-number: trip-number }) ERR-TRIP-NOT-FOUND))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner project) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> quantity u0) ERR-INVALID-AMOUNT)
        
        ;; Add item
        (map-set trip-items
            { project-id: project-id, trip-number: trip-number, item-index: item-index }
            {
                item-name: item-name,
                quantity: quantity,
                was-planned: was-planned,
                is-return: is-return
            }
        )
        (ok true)
    )
)

;; Mark project as completed
(define-public (complete-shopping-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? shopping-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
        )
        (asserts! (is-eq (get owner project) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get project-complete project)) ERR-ALREADY-COMPLETED)
        
        ;; Calculate final prediction accuracy
        (finalize-predictions project-id)
        
        (map-set shopping-projects
            { project-id: project-id }
            (merge project { 
                project-complete: true,
                completed-at: (some stacks-block-height)
            })
        )
        (ok true)
    )
)

;; Read-Only Functions

;; Get shopping project details
(define-read-only (get-shopping-project (project-id uint))
    (map-get? shopping-projects { project-id: project-id })
)

;; Get store trip details
(define-read-only (get-store-trip (project-id uint) (trip-number uint))
    (map-get? store-trips { project-id: project-id, trip-number: trip-number })
)

;; Get trip item details
(define-read-only (get-trip-item (project-id uint) (trip-number uint) (item-index uint))
    (map-get? trip-items { project-id: project-id, trip-number: trip-number, item-index: item-index })
)

;; Get user's shopping projects
(define-read-only (get-user-shopping-projects (user principal))
    (map-get? user-shopping-projects { user: user })
)

;; Get project predictions
(define-read-only (get-project-predictions (project-id uint))
    (map-get? project-predictions { project-id: project-id })
)

;; Get total shopping projects
(define-read-only (get-total-shopping-projects)
    (ok (var-get total-shopping-projects))
)

;; Get total store trips
(define-read-only (get-total-store-trips)
    (ok (var-get total-store-trips))
)

;; Get global average trips per project
(define-read-only (get-global-average-trips)
    (ok (var-get global-average-trips))
)

;; Predict remaining trips needed
(define-read-only (predict-remaining-trips (project-id uint))
    (match (map-get? shopping-projects { project-id: project-id })
        project-data
            (let
                (
                    (items-remaining (- (get items-needed project-data) (get items-acquired project-data)))
                    (current-trips (get total-trips project-data))
                    (avg-items-per-trip (if (> current-trips u0) 
                        (/ (get items-acquired project-data) current-trips) 
                        u3))
                    (estimated-trips (if (> avg-items-per-trip u0)
                        (/ items-remaining avg-items-per-trip)
                        u1))
                )
                (ok (+ estimated-trips u1)) ;; Always add one more trip for forgotten items
            )
        ERR-PROJECT-NOT-FOUND
    )
)

;; Calculate probability of needing another trip
(define-read-only (calculate-another-trip-probability (project-id uint))
    (match (map-get? shopping-projects { project-id: project-id })
        project-data
            (let
                (
                    (completion-rate (if (> (get items-needed project-data) u0)
                        (/ (* (get items-acquired project-data) u100) (get items-needed project-data))
                        u0))
                    (trip-count (get total-trips project-data))
                    (base-probability (- u100 completion-rate))
                    ;; More trips = higher chance of forgetting something
                    (trip-factor (if (> trip-count u2) u20 u0))
                )
                (ok (if (> (+ base-probability trip-factor) u100) u100 (+ base-probability trip-factor)))
            )
        ERR-PROJECT-NOT-FOUND
    )
)

;; Check if project owner
(define-read-only (is-shopping-project-owner (project-id uint) (user principal))
    (match (map-get? shopping-projects { project-id: project-id })
        project-data
            (ok (is-eq (get owner project-data) user))
        ERR-PROJECT-NOT-FOUND
    )
)

;; Private Functions

;; Calculate predicted trips based on complexity and items
(define-private (calculate-predicted-trips (complexity uint) (items uint))
    (let
        (
            (base-trips (/ items u5))  ;; Assume 5 items per trip
            (complexity-factor (/ complexity u25))  ;; Add trips based on complexity
            (forgot-factor u1)  ;; Always forget something
            (total-predicted (+ base-trips (+ complexity-factor forgot-factor)))
        )
        (if (< total-predicted u2) u2 total-predicted)  ;; Minimum 2 trips
    )
)

;; Update project predictions after each trip
(define-private (update-project-predictions
    (project-id uint)
    (trip-count uint)
    (forgot-something bool)
    (wrong-items bool)
)
    (let
        (
            (current-predictions (unwrap-panic (map-get? project-predictions { project-id: project-id })))
            (forgot-increment (if forgot-something u1 u0))
            (new-forgotten (+ (get predicted-forgotten-items current-predictions) forgot-increment))
            (frustration-boost (calculate-frustration-boost trip-count forgot-something wrong-items))
            (new-frustration (+ (get frustration-index current-predictions) frustration-boost))
        )
        (map-set project-predictions
            { project-id: project-id }
            {
                predicted-total-trips: (get predicted-total-trips current-predictions),
                predicted-forgotten-items: new-forgotten,
                prediction-accuracy: (get prediction-accuracy current-predictions),
                frustration-index: (if (> new-frustration u100) u100 new-frustration)
            }
        )
    )
)

;; Calculate frustration boost based on trip problems
(define-private (calculate-frustration-boost (trip-count uint) (forgot bool) (wrong bool))
    (let
        (
            (base-frustration u5)
            (forgot-frustration (if forgot u15 u0))
            (wrong-frustration (if wrong u25 u0))
            (trip-multiplier (if (> trip-count u3) u10 u0))
        )
        (+ base-frustration (+ forgot-frustration (+ wrong-frustration trip-multiplier)))
    )
)

;; Finalize predictions and calculate accuracy
(define-private (finalize-predictions (project-id uint))
    (let
        (
            (project (unwrap-panic (map-get? shopping-projects { project-id: project-id })))
            (predictions (unwrap-panic (map-get? project-predictions { project-id: project-id })))
            (predicted-trips (get predicted-total-trips predictions))
            (actual-trips (get total-trips project))
            (trip-difference (if (>= actual-trips predicted-trips)
                (- actual-trips predicted-trips)
                (- predicted-trips actual-trips)))
            (accuracy (if (is-eq trip-difference u0)
                u100
                (- u100 (if (> (* trip-difference u10) u100) u100 (* trip-difference u10)))))
        )
        (map-set project-predictions
            { project-id: project-id }
            (merge predictions { prediction-accuracy: accuracy })
        )
    )
)

