;; title: stud-finder-failure-mapper
;; version: 1.0.0
;; summary: Heatmaps holes where a shelf almost lived
;; description: Tracks drill attempts, confidence levels, and creates failure heatmaps
;;              for DIY enthusiasts searching for studs in walls.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-COORDINATES (err u101))
(define-constant ERR-INVALID-CONFIDENCE (err u102))
(define-constant ERR-PROJECT-NOT-FOUND (err u103))
(define-constant ERR-ATTEMPT-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant MAX-CONFIDENCE u100)
(define-constant MIN-CONFIDENCE u0)
(define-constant MAX-COORDINATE u10000)

;; Data Variables
(define-data-var total-projects uint u0)
(define-data-var total-drill-attempts uint u0)
(define-data-var global-average-confidence uint u50)

;; Data Maps
;; Map to store project information
(define-map projects
    { project-id: uint }
    {
        owner: principal,
        project-name: (string-ascii 100),
        wall-width: uint,
        wall-height: uint,
        total-attempts: uint,
        stud-found: bool,
        created-at: uint,
        completed-at: (optional uint)
    }
)

;; Map to store individual drill attempts
(define-map drill-attempts
    { project-id: uint, attempt-id: uint }
    {
        x-coordinate: uint,
        y-coordinate: uint,
        confidence-before: uint,
        confidence-after: uint,
        hit-stud: bool,
        notes: (string-ascii 200),
        timestamp: uint
    }
)

;; Map to track user's project IDs
(define-map user-projects
    { user: principal }
    { project-ids: (list 100 uint) }
)

;; Map to store confidence statistics per project
(define-map project-statistics
    { project-id: uint }
    {
        average-confidence: uint,
        confidence-drop: uint,
        failure-rate: uint,
        desperation-level: uint
    }
)

;; Public Functions

;; Create a new DIY project
(define-public (create-project (project-name (string-ascii 100)) (wall-width uint) (wall-height uint))
    (let
        (
            (project-id (+ (var-get total-projects) u1))
            (user tx-sender)
        )
        (asserts! (and (> wall-width u0) (> wall-height u0)) ERR-INVALID-COORDINATES)
        (asserts! (and (<= wall-width MAX-COORDINATE) (<= wall-height MAX-COORDINATE)) ERR-INVALID-COORDINATES)
        
        ;; Create project
        (map-set projects
            { project-id: project-id }
            {
                owner: user,
                project-name: project-name,
                wall-width: wall-width,
                wall-height: wall-height,
                total-attempts: u0,
                stud-found: false,
                created-at: stacks-block-height,
                completed-at: none
            }
        )
        
        ;; Initialize project statistics
        (map-set project-statistics
            { project-id: project-id }
            {
                average-confidence: u50,
                confidence-drop: u0,
                failure-rate: u0,
                desperation-level: u0
            }
        )
        
        ;; Update user's project list
        (match (map-get? user-projects { user: user })
            existing-data
                (map-set user-projects
                    { user: user }
                    { project-ids: (unwrap-panic (as-max-len? (append (get project-ids existing-data) project-id) u100)) }
                )
            (map-set user-projects
                { user: user }
                { project-ids: (list project-id) }
            )
        )
        
        ;; Increment total projects
        (var-set total-projects project-id)
        (ok project-id)
    )
)

;; Record a drill attempt
(define-public (record-drill-attempt 
    (project-id uint) 
    (x-coord uint) 
    (y-coord uint) 
    (confidence-before uint) 
    (confidence-after uint)
    (hit-stud bool)
    (notes (string-ascii 200))
)
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
            (attempt-id (+ (get total-attempts project) u1))
            (total-attempts-global (+ (var-get total-drill-attempts) u1))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner project) tx-sender) ERR-NOT-AUTHORIZED)
        
        ;; Validate inputs
        (asserts! (<= x-coord (get wall-width project)) ERR-INVALID-COORDINATES)
        (asserts! (<= y-coord (get wall-height project)) ERR-INVALID-COORDINATES)
        (asserts! (and (<= confidence-before MAX-CONFIDENCE) (>= confidence-before MIN-CONFIDENCE)) ERR-INVALID-CONFIDENCE)
        (asserts! (and (<= confidence-after MAX-CONFIDENCE) (>= confidence-after MIN-CONFIDENCE)) ERR-INVALID-CONFIDENCE)
        
        ;; Record the attempt
        (map-set drill-attempts
            { project-id: project-id, attempt-id: attempt-id }
            {
                x-coordinate: x-coord,
                y-coordinate: y-coord,
                confidence-before: confidence-before,
                confidence-after: confidence-after,
                hit-stud: hit-stud,
                notes: notes,
                timestamp: stacks-block-height
            }
        )
        
        ;; Update project
        (map-set projects
            { project-id: project-id }
            (merge project {
                total-attempts: attempt-id,
                stud-found: (or (get stud-found project) hit-stud)
            })
        )
        
        ;; Update statistics
        (update-project-statistics project-id attempt-id confidence-before confidence-after hit-stud)
        
        ;; Update global counters
        (var-set total-drill-attempts total-attempts-global)
        
        (ok attempt-id)
    )
)

;; Mark project as completed
(define-public (complete-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
        )
        (asserts! (is-eq (get owner project) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (get completed-at project)) ERR-ALREADY-EXISTS)
        
        (map-set projects
            { project-id: project-id }
            (merge project { completed-at: (some stacks-block-height) })
        )
        (ok true)
    )
)

;; Read-Only Functions

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? projects { project-id: project-id })
)

;; Get drill attempt details
(define-read-only (get-drill-attempt (project-id uint) (attempt-id uint))
    (map-get? drill-attempts { project-id: project-id, attempt-id: attempt-id })
)

;; Get user's projects
(define-read-only (get-user-projects (user principal))
    (map-get? user-projects { user: user })
)

;; Get project statistics
(define-read-only (get-project-statistics (project-id uint))
    (map-get? project-statistics { project-id: project-id })
)

;; Get total projects created
(define-read-only (get-total-projects)
    (ok (var-get total-projects))
)

;; Get total drill attempts across all projects
(define-read-only (get-total-drill-attempts)
    (ok (var-get total-drill-attempts))
)

;; Get global average confidence
(define-read-only (get-global-average-confidence)
    (ok (var-get global-average-confidence))
)

;; Calculate confidence loss for specific attempt
(define-read-only (calculate-confidence-loss (project-id uint) (attempt-id uint))
    (match (map-get? drill-attempts { project-id: project-id, attempt-id: attempt-id })
        attempt-data
            (ok (if (>= (get confidence-before attempt-data) (get confidence-after attempt-data))
                    (- (get confidence-before attempt-data) (get confidence-after attempt-data))
                    u0
                )
            )
        ERR-ATTEMPT-NOT-FOUND
    )
)

;; Check if project owner
(define-read-only (is-project-owner (project-id uint) (user principal))
    (match (map-get? projects { project-id: project-id })
        project-data
            (ok (is-eq (get owner project-data) user))
        ERR-PROJECT-NOT-FOUND
    )
)

;; Private Functions

;; Update project statistics after each attempt
(define-private (update-project-statistics 
    (project-id uint) 
    (attempt-count uint) 
    (conf-before uint) 
    (conf-after uint) 
    (hit-stud bool)
)
    (let
        (
            (current-stats (unwrap-panic (map-get? project-statistics { project-id: project-id })))
            (confidence-drop (if (>= conf-before conf-after) (- conf-before conf-after) u0))
            (new-avg-confidence (/ (+ (* (get average-confidence current-stats) (- attempt-count u1)) conf-after) attempt-count))
            (failure-count (if hit-stud u0 u1))
            (new-failure-rate (/ (* (+ (* (get failure-rate current-stats) (- attempt-count u1)) failure-count) u100) attempt-count))
            (new-desperation (calculate-desperation-level attempt-count new-failure-rate new-avg-confidence))
        )
        (map-set project-statistics
            { project-id: project-id }
            {
                average-confidence: new-avg-confidence,
                confidence-drop: (+ (get confidence-drop current-stats) confidence-drop),
                failure-rate: new-failure-rate,
                desperation-level: new-desperation
            }
        )
    )
)

;; Calculate desperation level based on attempts and failures
(define-private (calculate-desperation-level (attempts uint) (failure-rate uint) (avg-confidence uint))
    (let
        (
            (attempt-factor (if (> attempts u10) u50 (* attempts u5)))
            (failure-factor (/ failure-rate u2))
            (confidence-factor (/ (- u100 avg-confidence) u2))
            (desperation (+ attempt-factor (+ failure-factor confidence-factor)))
        )
        (if (> desperation u100) u100 desperation)
    )
)

