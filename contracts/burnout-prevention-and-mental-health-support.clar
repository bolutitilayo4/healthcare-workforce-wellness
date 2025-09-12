
;; Burnout Prevention and Mental Health Support Smart Contract
;; This contract manages mental health resources, burnout prevention programs,
;; and wellness support systems for healthcare workers.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_WORKER_NOT_FOUND (err u2))
(define-constant ERR_INVALID_ASSESSMENT (err u3))
(define-constant ERR_PROGRAM_NOT_FOUND (err u4))
(define-constant ERR_ALREADY_ENROLLED (err u5))
(define-constant ERR_INTERVENTION_FAILED (err u6))
(define-constant ERR_CRISIS_REPORT_FAILED (err u7))
(define-constant ERR_INVALID_STRESS_LEVEL (err u8))
(define-constant ERR_RESOURCE_UNAVAILABLE (err u9))
(define-constant ERR_ASSESSMENT_EXPIRED (err u10))

;; Risk level constants
(define-constant RISK_LOW u1)
(define-constant RISK_MODERATE u2)
(define-constant RISK_HIGH u3)
(define-constant RISK_CRITICAL u4)

;; Intervention type constants
(define-constant INTERVENTION_COUNSELING u1)
(define-constant INTERVENTION_WORKLOAD_ADJUSTMENT u2)
(define-constant INTERVENTION_TIME_OFF u3)
(define-constant INTERVENTION_CRISIS_SUPPORT u4)
(define-constant INTERVENTION_PEER_SUPPORT u5)

;; Worker role constants
(define-constant ROLE_PHYSICIAN u1)
(define-constant ROLE_NURSE u2)
(define-constant ROLE_TECHNICIAN u3)
(define-constant ROLE_SUPPORT_STAFF u4)
(define-constant ROLE_ADMINISTRATOR u5)

;; Data Variables
(define-data-var next-worker-id uint u1)
(define-data-var next-assessment-id uint u1)
(define-data-var next-program-id uint u1)
(define-data-var contract-active bool true)
(define-data-var crisis-hotline (string-ascii 50) "988-crisis-lifeline")

;; Data Maps

;; Healthcare worker profiles and mental health status
(define-map healthcare-workers
    { worker-id: uint }
    {
        wallet-address: principal,
        role: uint,
        department: (string-ascii 50),
        registration-date: uint,
        privacy-level: uint,
        last-assessment: uint,
        risk-level: uint,
        active-interventions: uint,
        wellness-score: uint
    }
)

;; Mental health assessments and wellness tracking
(define-map wellness-assessments
    { assessment-id: uint }
    {
        worker-id: uint,
        assessment-date: uint,
        stress-level: uint,
        burnout-indicators: (string-ascii 300),
        mental-health-score: uint,
        workload-rating: uint,
        support-needs: (string-ascii 200),
        anonymous: bool,
        assessment-type: (string-ascii 50)
    }
)

;; Wellness programs and resources
(define-map wellness-programs
    { program-id: uint }
    {
        program-name: (string-ascii 100),
        program-type: (string-ascii 50),
        description: (string-ascii 300),
        capacity: uint,
        enrolled-count: uint,
        start-date: uint,
        duration-weeks: uint,
        coordinator: principal,
        active: bool
    }
)

;; Worker enrollment in wellness programs
(define-map program-enrollments
    { worker-id: uint, program-id: uint }
    {
        enrollment-date: uint,
        completion-status: uint,
        progress-score: uint,
        feedback-rating: uint,
        completion-date: (optional uint)
    }
)

;; Intervention records and support actions
(define-map interventions
    { worker-id: uint, intervention-date: uint }
    {
        intervention-type: uint,
        urgency-level: uint,
        description: (string-ascii 300),
        assigned-counselor: (optional principal),
        status: uint,
        follow-up-date: (optional uint),
        outcome-notes: (optional (string-ascii 200))
    }
)

;; Crisis situation reports
(define-map crisis-reports
    { report-id: uint }
    {
        worker-id: (optional uint),
        report-date: uint,
        crisis-type: (string-ascii 100),
        severity-level: uint,
        description: (string-ascii 400),
        anonymous: bool,
        response-team: (optional principal),
        resolution-status: uint
    }
)

;; Mental health resources and support materials
(define-map wellness-resources
    { resource-id: uint }
    {
        resource-name: (string-ascii 100),
        resource-type: (string-ascii 50),
        description: (string-ascii 300),
        access-level: uint,
        usage-count: uint,
        effectiveness-rating: uint,
        last-updated: uint
    }
)

;; Authorized mental health professionals and counselors
(define-map authorized-counselors
    { counselor: principal }
    {
        name: (string-ascii 100),
        credentials: (string-ascii 100),
        specialization: (string-ascii 100),
        authorization-date: uint,
        active-cases: uint,
        max-capacity: uint,
        active: bool
    }
)

;; Private Functions

;; Calculate risk level based on assessment data
(define-private (calculate-risk-level (stress-level uint) (burnout-score uint) (workload-rating uint))
    (let (
        (combined-score (+ (+ stress-level burnout-score) workload-rating))
    )
        (if (<= combined-score u6)
            RISK_LOW
            (if (<= combined-score u12)
                RISK_MODERATE
                (if (<= combined-score u18)
                    RISK_HIGH
                    RISK_CRITICAL
                )
            )
        )
    )
)

;; Check if worker is authorized to access specific resources
(define-private (can-access-resource (worker-id uint) (resource-access-level uint))
    (match (map-get? healthcare-workers { worker-id: worker-id })
        some-worker (>= (get privacy-level some-worker) resource-access-level)
        false
    )
)

;; Generate next assessment ID
(define-private (get-next-assessment-id)
    (let ((current-id (var-get next-assessment-id)))
        (var-set next-assessment-id (+ current-id u1))
        current-id
    )
)

;; Generate next program ID
(define-private (get-next-program-id)
    (let ((current-id (var-get next-program-id)))
        (var-set next-program-id (+ current-id u1))
        current-id
    )
)

;; Find available counselor for intervention
(define-private (find-available-counselor)
    ;; Simplified counselor assignment - in production would use more sophisticated matching
    CONTRACT_OWNER
)

;; Public Functions

;; Register healthcare worker in wellness monitoring system
(define-public (register-healthcare-worker (role uint) (department (string-ascii 50)) (privacy-level uint))
    (let (
        (worker-id (var-get next-worker-id))
        (current-time burn-block-height)
    )
        (asserts! (var-get contract-active) ERR_UNAUTHORIZED)
        (asserts! (and (>= role u1) (<= role u5)) ERR_UNAUTHORIZED)
        (asserts! (and (>= privacy-level u1) (<= privacy-level u3)) ERR_UNAUTHORIZED)
        
        (map-set healthcare-workers
            { worker-id: worker-id }
            {
                wallet-address: tx-sender,
                role: role,
                department: department,
                registration-date: current-time,
                privacy-level: privacy-level,
                last-assessment: u0,
                risk-level: RISK_LOW,
                active-interventions: u0,
                wellness-score: u50
            }
        )
        
        (var-set next-worker-id (+ worker-id u1))
        (ok worker-id)
    )
)

;; Submit wellness assessment
(define-public (submit-wellness-assessment (worker-id uint) (stress-level uint) (burnout-indicators (string-ascii 300)) (mental-health-score uint) (workload-rating uint) (support-needs (string-ascii 200)) (anonymous bool) (assessment-type (string-ascii 50)))
    (let (
        (assessment-id (get-next-assessment-id))
        (current-time burn-block-height)
        (worker-data (unwrap! (map-get? healthcare-workers { worker-id: worker-id }) ERR_WORKER_NOT_FOUND))
        (calculated-risk (calculate-risk-level stress-level mental-health-score workload-rating))
    )
        (asserts! (or (is-eq tx-sender (get wallet-address worker-data))
                     anonymous) ERR_UNAUTHORIZED)
        (asserts! (and (>= stress-level u1) (<= stress-level u10)) ERR_INVALID_STRESS_LEVEL)
        (asserts! (and (>= mental-health-score u1) (<= mental-health-score u10)) ERR_INVALID_ASSESSMENT)
        (asserts! (and (>= workload-rating u1) (<= workload-rating u10)) ERR_INVALID_ASSESSMENT)
        
        ;; Store assessment
        (map-set wellness-assessments
            { assessment-id: assessment-id }
            {
                worker-id: worker-id,
                assessment-date: current-time,
                stress-level: stress-level,
                burnout-indicators: burnout-indicators,
                mental-health-score: mental-health-score,
                workload-rating: workload-rating,
                support-needs: support-needs,
                anonymous: anonymous,
                assessment-type: assessment-type
            }
        )
        
        ;; Update worker risk level and last assessment
        (map-set healthcare-workers
            { worker-id: worker-id }
            (merge worker-data {
                last-assessment: assessment-id,
                risk-level: calculated-risk
            })
        )
        
        ;; Auto-trigger intervention if high risk
        (if (>= calculated-risk RISK_HIGH)
            (begin
                (try! (trigger-intervention worker-id INTERVENTION_COUNSELING calculated-risk))
                (ok assessment-id)
            )
            (ok assessment-id)
        )
    )
)

;; Trigger intervention based on risk assessment
(define-public (trigger-intervention (worker-id uint) (intervention-type uint) (urgency-level uint))
    (let (
        (current-time burn-block-height)
        (worker-data (unwrap! (map-get? healthcare-workers { worker-id: worker-id }) ERR_WORKER_NOT_FOUND))
        (assigned-counselor (find-available-counselor))
    )
        (asserts! (and (>= intervention-type u1) (<= intervention-type u5)) ERR_INTERVENTION_FAILED)
        (asserts! (and (>= urgency-level u1) (<= urgency-level u4)) ERR_INTERVENTION_FAILED)
        
        ;; Create intervention record
        (map-set interventions
            { worker-id: worker-id, intervention-date: current-time }
            {
                intervention-type: intervention-type,
                urgency-level: urgency-level,
                description: "Automated intervention triggered by risk assessment",
                assigned-counselor: (some assigned-counselor),
                status: u1,
                follow-up-date: (some (+ current-time u7)),
                outcome-notes: none
            }
        )
        
        ;; Update worker's active interventions count
        (map-set healthcare-workers
            { worker-id: worker-id }
            (merge worker-data {
                active-interventions: (+ (get active-interventions worker-data) u1)
            })
        )
        
        (ok true)
    )
)

;; Enroll worker in wellness program
(define-public (enroll-wellness-program (worker-id uint) (program-id uint))
    (let (
        (current-time burn-block-height)
        (worker-data (unwrap! (map-get? healthcare-workers { worker-id: worker-id }) ERR_WORKER_NOT_FOUND))
        (program-data (unwrap! (map-get? wellness-programs { program-id: program-id }) ERR_PROGRAM_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get wallet-address worker-data)) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? program-enrollments { worker-id: worker-id, program-id: program-id })) ERR_ALREADY_ENROLLED)
        (asserts! (< (get enrolled-count program-data) (get capacity program-data)) ERR_PROGRAM_NOT_FOUND)
        (asserts! (get active program-data) ERR_PROGRAM_NOT_FOUND)
        
        ;; Create enrollment record
        (map-set program-enrollments
            { worker-id: worker-id, program-id: program-id }
            {
                enrollment-date: current-time,
                completion-status: u0,
                progress-score: u0,
                feedback-rating: u0,
                completion-date: none
            }
        )
        
        ;; Update program enrollment count
        (map-set wellness-programs
            { program-id: program-id }
            (merge program-data {
                enrolled-count: (+ (get enrolled-count program-data) u1)
            })
        )
        
        (ok true)
    )
)

;; Report crisis situation
(define-public (report-crisis-situation (worker-id (optional uint)) (crisis-type (string-ascii 100)) (severity-level uint) (description (string-ascii 400)) (anonymous bool))
    (let (
        (report-id (var-get next-assessment-id))
        (current-time burn-block-height)
    )
        (asserts! (and (>= severity-level u1) (<= severity-level u4)) ERR_CRISIS_REPORT_FAILED)
        
        ;; Create crisis report
        (map-set crisis-reports
            { report-id: report-id }
            {
                worker-id: worker-id,
                report-date: current-time,
                crisis-type: crisis-type,
                severity-level: severity-level,
                description: description,
                anonymous: anonymous,
                response-team: none,
                resolution-status: u1
            }
        )
        
        ;; Auto-assign crisis response team for high severity
        (if (>= severity-level u3)
            (begin
                (map-set crisis-reports
                    { report-id: report-id }
                    (merge (unwrap-panic (map-get? crisis-reports { report-id: report-id })) {
                        response-team: (some CONTRACT_OWNER)
                    })
                )
                (ok report-id)
            )
            (ok report-id)
        )
    )
)

;; Create wellness program
(define-public (create-wellness-program (program-name (string-ascii 100)) (program-type (string-ascii 50)) (description (string-ascii 300)) (capacity uint) (duration-weeks uint))
    (let (
        (program-id (get-next-program-id))
        (current-time burn-block-height)
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> capacity u0) ERR_PROGRAM_NOT_FOUND)
        (asserts! (> duration-weeks u0) ERR_PROGRAM_NOT_FOUND)
        
        (map-set wellness-programs
            { program-id: program-id }
            {
                program-name: program-name,
                program-type: program-type,
                description: description,
                capacity: capacity,
                enrolled-count: u0,
                start-date: current-time,
                duration-weeks: duration-weeks,
                coordinator: tx-sender,
                active: true
            }
        )
        
        (ok program-id)
    )
)

;; Update wellness resource
(define-public (update-wellness-resource (resource-id uint) (effectiveness-rating uint))
    (let (
        (resource-data (unwrap! (map-get? wellness-resources { resource-id: resource-id }) ERR_RESOURCE_UNAVAILABLE))
        (current-time burn-block-height)
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (and (>= effectiveness-rating u1) (<= effectiveness-rating u10)) ERR_INVALID_ASSESSMENT)
        
        (map-set wellness-resources
            { resource-id: resource-id }
            (merge resource-data {
                effectiveness-rating: effectiveness-rating,
                last-updated: current-time
            })
        )
        
        (ok true)
    )
)

;; Read-only functions

;; Get healthcare worker profile
(define-read-only (get-worker-profile (worker-id uint))
    (map-get? healthcare-workers { worker-id: worker-id })
)

;; Get wellness assessment
(define-read-only (get-assessment (assessment-id uint))
    (map-get? wellness-assessments { assessment-id: assessment-id })
)

;; Get wellness program details
(define-read-only (get-program-details (program-id uint))
    (map-get? wellness-programs { program-id: program-id })
)

;; Get worker enrollment status
(define-read-only (get-enrollment-status (worker-id uint) (program-id uint))
    (map-get? program-enrollments { worker-id: worker-id, program-id: program-id })
)

;; Get intervention record
(define-read-only (get-intervention (worker-id uint) (intervention-date uint))
    (map-get? interventions { worker-id: worker-id, intervention-date: intervention-date })
)

;; Get crisis report
(define-read-only (get-crisis-report (report-id uint))
    (map-get? crisis-reports { report-id: report-id })
)

;; Get wellness resource
(define-read-only (get-wellness-resource (resource-id uint))
    (map-get? wellness-resources { resource-id: resource-id })
)

;; Get counselor information
(define-read-only (get-counselor-info (counselor principal))
    (map-get? authorized-counselors { counselor: counselor })
)

;; Get crisis hotline
(define-read-only (get-crisis-hotline)
    (var-get crisis-hotline)
)

;; Check if contract is active
(define-read-only (is-contract-active)
    (var-get contract-active)
)

