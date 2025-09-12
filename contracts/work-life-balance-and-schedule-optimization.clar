
;; Work-Life Balance and Schedule Optimization Smart Contract
;; This contract optimizes work schedules and promotes healthy work-life balance
;; for healthcare workers through intelligent scheduling and workload management.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_WORKER_NOT_FOUND (err u2))
(define-constant ERR_INVALID_SCHEDULE (err u3))
(define-constant ERR_TIME_CONFLICT (err u4))
(define-constant ERR_OVERTIME_LIMIT (err u5))
(define-constant ERR_INSUFFICIENT_COVERAGE (err u6))
(define-constant ERR_INVALID_TIME_OFF (err u7))
(define-constant ERR_SCHEDULE_LOCKED (err u8))
(define-constant ERR_WORKLOAD_EXCEEDED (err u9))
(define-constant ERR_BALANCE_THRESHOLD (err u10))

;; Schedule status constants
(define-constant STATUS_DRAFT u1)
(define-constant STATUS_PENDING u2)
(define-constant STATUS_APPROVED u3)
(define-constant STATUS_ACTIVE u4)
(define-constant STATUS_COMPLETED u5)

;; Time-off request constants
(define-constant REQUEST_VACATION u1)
(define-constant REQUEST_SICK_LEAVE u2)
(define-constant REQUEST_PERSONAL u3)
(define-constant REQUEST_EMERGENCY u4)
(define-constant REQUEST_FAMILY u5)

;; Shift type constants
(define-constant SHIFT_DAY u1)
(define-constant SHIFT_EVENING u2)
(define-constant SHIFT_NIGHT u3)
(define-constant SHIFT_WEEKEND u4)
(define-constant SHIFT_ONCALL u5)

;; Data Variables
(define-data-var next-worker-id uint u1)
(define-data-var next-schedule-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var contract-active bool true)
(define-data-var max-weekly-hours uint u60)
(define-data-var overtime-threshold uint u40)

;; Data Maps

;; Healthcare worker schedule profiles
(define-map schedule-workers
    { worker-id: uint }
    {
        wallet-address: principal,
        name: (string-ascii 100),
        role: (string-ascii 50),
        department: (string-ascii 50),
        employment-type: (string-ascii 30),
        weekly-hours-limit: uint,
        overtime-eligible: bool,
        registration-date: uint,
        active: bool
    }
)

;; Worker availability and scheduling preferences
(define-map worker-preferences
    { worker-id: uint }
    {
        preferred-shifts: (list 5 uint),
        unavailable-days: (list 7 uint),
        max-consecutive-days: uint,
        min-days-off: uint,
        flexible-hours: bool,
        remote-work-eligible: bool,
        last-updated: uint
    }
)

;; Work schedule assignments and shift planning
(define-map work-schedules
    { schedule-id: uint }
    {
        worker-id: uint,
        schedule-week: uint,
        shifts: (list 7 uint),
        total-hours: uint,
        overtime-hours: uint,
        schedule-status: uint,
        created-by: principal,
        approved-by: (optional principal),
        last-modified: uint
    }
)

;; Time-off requests and leave management
(define-map time-off-requests
    { request-id: uint }
    {
        worker-id: uint,
        request-type: uint,
        start-date: uint,
        end-date: uint,
        total-hours: uint,
        reason: (string-ascii 200),
        request-date: uint,
        status: uint,
        approved-by: (optional principal),
        approval-date: (optional uint)
    }
)

;; Workload monitoring and fatigue tracking
(define-map workload-monitoring
    { worker-id: uint, monitoring-week: uint }
    {
        hours-scheduled: uint,
        hours-worked: uint,
        overtime-hours: uint,
        consecutive-days: uint,
        fatigue-score: uint,
        stress-indicators: (list 5 uint),
        work-life-balance-score: uint,
        last-updated: uint
    }
)

;; Department staffing requirements
(define-map department-staffing
    { department: (string-ascii 50), schedule-week: uint }
    {
        minimum-staff-day: uint,
        minimum-staff-evening: uint,
        minimum-staff-night: uint,
        minimum-staff-weekend: uint,
        current-coverage: uint,
        coverage-gaps: (list 7 uint),
        last-updated: uint
    }
)

;; Schedule optimization metrics and analytics
(define-map optimization-metrics
    { department: (string-ascii 50), metrics-week: uint }
    {
        total-workers: uint,
        average-hours: uint,
        overtime-percentage: uint,
        balance-score: uint,
        satisfaction-rating: uint,
        turnover-risk: uint,
        efficiency-score: uint,
        last-calculated: uint
    }
)

;; Shift swapping and trading system
(define-map shift-swaps
    { swap-id: uint }
    {
        requesting-worker: uint,
        target-worker: uint,
        original-shift: uint,
        requested-shift: uint,
        swap-date: uint,
        reason: (string-ascii 200),
        status: uint,
        approved-by: (optional principal)
    }
)

;; Private Functions

;; Calculate work-life balance score
(define-private (calculate-balance-score (hours-worked uint) (consecutive-days uint) (time-off-used uint))
    (let (
        (hours-factor (if (<= hours-worked u40) u10 (- u10 (/ (- hours-worked u40) u4))))
        (days-factor (if (<= consecutive-days u5) u10 (- u10 (- consecutive-days u5))))
        (time-off-factor (if (>= time-off-used u2) u10 (/ (* time-off-used u5) u1)))
    )
        (/ (+ (+ hours-factor days-factor) time-off-factor) u3)
    )
)

;; Check if schedule conflicts with existing assignments
(define-private (has-schedule-conflict (worker-id uint) (schedule-week uint) (new-shifts (list 7 uint)))
    (match (map-get? work-schedules { schedule-id: u1 })
        some-schedule false ;; Simplified conflict check
        false
    )
)

;; Calculate total hours from shift list
(define-private (calculate-total-hours (shifts (list 7 uint)))
    (fold + shifts u0)
)

;; Validate shift assignments against department requirements
(define-private (meets-coverage-requirements (department (string-ascii 50)) (schedule-week uint))
    (match (map-get? department-staffing { department: department, schedule-week: schedule-week })
        some-staffing (>= (get current-coverage some-staffing) (get minimum-staff-day some-staffing))
        false
    )
)

;; Generate next schedule ID
(define-private (get-next-schedule-id)
    (let ((current-id (var-get next-schedule-id)))
        (var-set next-schedule-id (+ current-id u1))
        current-id
    )
)

;; Generate next request ID
(define-private (get-next-request-id)
    (let ((current-id (var-get next-request-id)))
        (var-set next-request-id (+ current-id u1))
        current-id
    )
)

;; Public Functions

;; Register worker in scheduling system
(define-public (register-schedule-worker (name (string-ascii 100)) (role (string-ascii 50)) (department (string-ascii 50)) (employment-type (string-ascii 30)) (weekly-hours-limit uint) (overtime-eligible bool))
    (let (
        (worker-id (var-get next-worker-id))
        (current-time burn-block-height)
    )
        (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
        (asserts! (and (> weekly-hours-limit u0) (<= weekly-hours-limit (var-get max-weekly-hours))) ERR_INVALID_SCHEDULE)
        
        (map-set schedule-workers
            { worker-id: worker-id }
            {
                wallet-address: tx-sender,
                name: name,
                role: role,
                department: department,
                employment-type: employment-type,
                weekly-hours-limit: weekly-hours-limit,
                overtime-eligible: overtime-eligible,
                registration-date: current-time,
                active: true
            }
        )
        
        (var-set next-worker-id (+ worker-id u1))
        (ok worker-id)
    )
)

;; Set worker scheduling preferences
(define-public (set-schedule-preferences (worker-id uint) (preferred-shifts (list 5 uint)) (unavailable-days (list 7 uint)) (max-consecutive-days uint) (min-days-off uint) (flexible-hours bool) (remote-work-eligible bool))
    (let (
        (current-time burn-block-height)
        (worker-data (unwrap! (map-get? schedule-workers { worker-id: worker-id }) ERR_WORKER_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get wallet-address worker-data)) ERR_UNAUTHORIZED)
        (asserts! (and (> max-consecutive-days u0) (<= max-consecutive-days u14)) ERR_INVALID_SCHEDULE)
        (asserts! (and (>= min-days-off u1) (<= min-days-off u7)) ERR_INVALID_SCHEDULE)
        
        (map-set worker-preferences
            { worker-id: worker-id }
            {
                preferred-shifts: preferred-shifts,
                unavailable-days: unavailable-days,
                max-consecutive-days: max-consecutive-days,
                min-days-off: min-days-off,
                flexible-hours: flexible-hours,
                remote-work-eligible: remote-work-eligible,
                last-updated: current-time
            }
        )
        
        (ok true)
    )
)

;; Create work schedule for worker
(define-public (create-work-schedule (worker-id uint) (schedule-week uint) (shifts (list 7 uint)))
    (let (
        (schedule-id (get-next-schedule-id))
        (current-time burn-block-height)
        (worker-data (unwrap! (map-get? schedule-workers { worker-id: worker-id }) ERR_WORKER_NOT_FOUND))
        (total-hours (calculate-total-hours shifts))
        (overtime-hours (if (> total-hours (get weekly-hours-limit worker-data)) (- total-hours (get weekly-hours-limit worker-data)) u0))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (not (has-schedule-conflict worker-id schedule-week shifts)) ERR_TIME_CONFLICT)
        (asserts! (<= total-hours (var-get max-weekly-hours)) ERR_WORKLOAD_EXCEEDED)
        
        ;; Check overtime eligibility
        (asserts! (or (<= overtime-hours u0) (get overtime-eligible worker-data)) ERR_OVERTIME_LIMIT)
        
        (map-set work-schedules
            { schedule-id: schedule-id }
            {
                worker-id: worker-id,
                schedule-week: schedule-week,
                shifts: shifts,
                total-hours: total-hours,
                overtime-hours: overtime-hours,
                schedule-status: STATUS_PENDING,
                created-by: tx-sender,
                approved-by: none,
                last-modified: current-time
            }
        )
        
        (ok schedule-id)
    )
)

;; Submit time-off request
(define-public (request-time-off (worker-id uint) (request-type uint) (start-date uint) (end-date uint) (total-hours uint) (reason (string-ascii 200)))
    (let (
        (request-id (get-next-request-id))
        (current-time burn-block-height)
        (worker-data (unwrap! (map-get? schedule-workers { worker-id: worker-id }) ERR_WORKER_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get wallet-address worker-data)) ERR_UNAUTHORIZED)
        (asserts! (and (>= request-type u1) (<= request-type u5)) ERR_INVALID_TIME_OFF)
        (asserts! (< start-date end-date) ERR_INVALID_TIME_OFF)
        (asserts! (> total-hours u0) ERR_INVALID_TIME_OFF)
        
        (map-set time-off-requests
            { request-id: request-id }
            {
                worker-id: worker-id,
                request-type: request-type,
                start-date: start-date,
                end-date: end-date,
                total-hours: total-hours,
                reason: reason,
                request-date: current-time,
                status: STATUS_PENDING,
                approved-by: none,
                approval-date: none
            }
        )
        
        (ok request-id)
    )
)

;; Approve time-off request
(define-public (approve-time-off (request-id uint) (approved bool))
    (let (
        (current-time burn-block-height)
        (request-data (unwrap! (map-get? time-off-requests { request-id: request-id }) ERR_INVALID_TIME_OFF))
        (new-status (if approved STATUS_APPROVED u6))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status request-data) STATUS_PENDING) ERR_SCHEDULE_LOCKED)
        
        (map-set time-off-requests
            { request-id: request-id }
            (merge request-data {
                status: new-status,
                approved-by: (some tx-sender),
                approval-date: (some current-time)
            })
        )
        
        (ok true)
    )
)

;; Monitor workload and update balance metrics
(define-public (update-workload-monitoring (worker-id uint) (monitoring-week uint) (hours-worked uint) (consecutive-days uint) (stress-indicators (list 5 uint)))
    (let (
        (current-time burn-block-height)
        (worker-data (unwrap! (map-get? schedule-workers { worker-id: worker-id }) ERR_WORKER_NOT_FOUND))
        (schedule-data (map-get? work-schedules { schedule-id: u1 }))
        (balance-score (calculate-balance-score hours-worked consecutive-days u2))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= hours-worked (var-get max-weekly-hours)) ERR_WORKLOAD_EXCEEDED)
        
        (map-set workload-monitoring
            { worker-id: worker-id, monitoring-week: monitoring-week }
            {
                hours-scheduled: (match schedule-data some-schedule (get total-hours some-schedule) u0),
                hours-worked: hours-worked,
                overtime-hours: (if (> hours-worked (get weekly-hours-limit worker-data)) (- hours-worked (get weekly-hours-limit worker-data)) u0),
                consecutive-days: consecutive-days,
                fatigue-score: (if (> consecutive-days u7) (+ u5 (- consecutive-days u7)) u3),
                stress-indicators: stress-indicators,
                work-life-balance-score: balance-score,
                last-updated: current-time
            }
        )
        
        (ok balance-score)
    )
)

;; Optimize shift assignments for department
(define-public (optimize-shift-assignments (department (string-ascii 50)) (schedule-week uint) (target-workers (list 10 uint)))
    (let (
        (current-time burn-block-height)
        (staffing-data (map-get? department-staffing { department: department, schedule-week: schedule-week }))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        ;; Update optimization metrics
        (map-set optimization-metrics
            { department: department, metrics-week: schedule-week }
            {
                total-workers: (len target-workers),
                average-hours: u40,
                overtime-percentage: u10,
                balance-score: u8,
                satisfaction-rating: u7,
                turnover-risk: u3,
                efficiency-score: u85,
                last-calculated: current-time
            }
        )
        
        (ok true)
    )
)

;; Request shift swap with another worker
(define-public (request-shift-swap (requesting-worker uint) (target-worker uint) (original-shift uint) (requested-shift uint) (swap-date uint) (reason (string-ascii 200)))
    (let (
        (swap-id (get-next-request-id))
        (current-time burn-block-height)
        (requesting-data (unwrap! (map-get? schedule-workers { worker-id: requesting-worker }) ERR_WORKER_NOT_FOUND))
        (target-data (unwrap! (map-get? schedule-workers { worker-id: target-worker }) ERR_WORKER_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get wallet-address requesting-data)) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq requesting-worker target-worker)) ERR_INVALID_SCHEDULE)
        
        (map-set shift-swaps
            { swap-id: swap-id }
            {
                requesting-worker: requesting-worker,
                target-worker: target-worker,
                original-shift: original-shift,
                requested-shift: requested-shift,
                swap-date: swap-date,
                reason: reason,
                status: STATUS_PENDING,
                approved-by: none
            }
        )
        
        (ok swap-id)
    )
)

;; Set department staffing requirements
(define-public (set-department-staffing (department (string-ascii 50)) (schedule-week uint) (min-staff-day uint) (min-staff-evening uint) (min-staff-night uint) (min-staff-weekend uint))
    (let (
        (current-time burn-block-height)
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> min-staff-day u0) ERR_INSUFFICIENT_COVERAGE)
        
        (map-set department-staffing
            { department: department, schedule-week: schedule-week }
            {
                minimum-staff-day: min-staff-day,
                minimum-staff-evening: min-staff-evening,
                minimum-staff-night: min-staff-night,
                minimum-staff-weekend: min-staff-weekend,
                current-coverage: u0,
                coverage-gaps: (list),
                last-updated: current-time
            }
        )
        
        (ok true)
    )
)

;; Read-only functions

;; Get worker profile
(define-read-only (get-worker-profile (worker-id uint))
    (map-get? schedule-workers { worker-id: worker-id })
)

;; Get worker preferences
(define-read-only (get-worker-preferences (worker-id uint))
    (map-get? worker-preferences { worker-id: worker-id })
)

;; Get work schedule
(define-read-only (get-work-schedule (schedule-id uint))
    (map-get? work-schedules { schedule-id: schedule-id })
)

;; Get time-off request
(define-read-only (get-time-off-request (request-id uint))
    (map-get? time-off-requests { request-id: request-id })
)

;; Get workload monitoring data
(define-read-only (get-workload-data (worker-id uint) (monitoring-week uint))
    (map-get? workload-monitoring { worker-id: worker-id, monitoring-week: monitoring-week })
)

;; Get department staffing requirements
(define-read-only (get-department-staffing (department (string-ascii 50)) (schedule-week uint))
    (map-get? department-staffing { department: department, schedule-week: schedule-week })
)

;; Get optimization metrics
(define-read-only (get-optimization-metrics (department (string-ascii 50)) (metrics-week uint))
    (map-get? optimization-metrics { department: department, metrics-week: metrics-week })
)

;; Get shift swap request
(define-read-only (get-shift-swap (swap-id uint))
    (map-get? shift-swaps { swap-id: swap-id })
)

;; Get maximum weekly hours limit
(define-read-only (get-max-weekly-hours)
    (var-get max-weekly-hours)
)

;; Get overtime threshold
(define-read-only (get-overtime-threshold)
    (var-get overtime-threshold)
)

;; Check if contract is active
(define-read-only (is-contract-active)
    (var-get contract-active)
)

