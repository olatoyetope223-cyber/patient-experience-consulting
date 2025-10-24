;; Patient Experience Satisfaction Platform
;; Survey design, data collection, analysis, and improvement tracking

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-submitted (err u103))

(define-map survey-templates
    { template-id: uint }
    {
        creator: principal,
        survey-name: (string-ascii 100),
        category: (string-ascii 50),
        created-at: uint,
        active: bool
    }
)

(define-map survey-responses
    { response-id: uint }
    {
        template-id: uint,
        respondent: principal,
        satisfaction-score: uint,
        submitted-at: uint,
        verified: bool
    }
)

(define-map analysis-results
    { template-id: uint, period: uint }
    {
        total-responses: uint,
        average-score: uint,
        analyzed-at: uint,
        analyst: principal
    }
)

(define-map improvement-strategies
    { strategy-id: uint }
    {
        template-id: uint,
        recommended-by: principal,
        description: (string-ascii 200),
        priority: (string-ascii 20),
        implemented: bool
    }
)

(define-map authorized-consultants
    { consultant: principal }
    { active: bool, role: (string-ascii 30) }
)

(define-data-var template-nonce uint u0)
(define-data-var response-nonce uint u0)
(define-data-var strategy-nonce uint u0)

(define-public (create-survey-template (survey-name (string-ascii 100)) (category (string-ascii 50)))
    (let
        (
            (template-id (+ (var-get template-nonce) u1))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set survey-templates
            { template-id: template-id }
            {
                creator: tx-sender,
                survey-name: survey-name,
                category: category,
                created-at: stacks-block-height,
                active: true
            }
        )
        (var-set template-nonce template-id)
        (ok template-id)
    )
)

(define-public (submit-response (template-id uint) (satisfaction-score uint))
    (let
        (
            (response-id (+ (var-get response-nonce) u1))
            (template (unwrap! (map-get? survey-templates { template-id: template-id }) err-not-found))
        )
        (asserts! (get active template) err-not-found)
        (asserts! (<= satisfaction-score u100) err-not-found)
        (map-set survey-responses
            { response-id: response-id }
            {
                template-id: template-id,
                respondent: tx-sender,
                satisfaction-score: satisfaction-score,
                submitted-at: stacks-block-height,
                verified: true
            }
        )
        (var-set response-nonce response-id)
        (ok response-id)
    )
)

(define-public (analyze-survey-data (template-id uint) (period uint) (total-responses uint) (average-score uint))
    (let
        (
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set analysis-results
            { template-id: template-id, period: period }
            {
                total-responses: total-responses,
                average-score: average-score,
                analyzed-at: stacks-block-height,
                analyst: tx-sender
            }
        )
        (ok true)
    )
)

(define-public (recommend-improvement (template-id uint) (description (string-ascii 200)) (priority (string-ascii 20)))
    (let
        (
            (strategy-id (+ (var-get strategy-nonce) u1))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set improvement-strategies
            { strategy-id: strategy-id }
            {
                template-id: template-id,
                recommended-by: tx-sender,
                description: description,
                priority: priority,
                implemented: false
            }
        )
        (var-set strategy-nonce strategy-id)
        (ok strategy-id)
    )
)

(define-public (add-consultant (consultant principal) (role (string-ascii 30)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-consultants
            { consultant: consultant }
            { active: true, role: role }
        )
        (ok true)
    )
)

(define-public (mark-strategy-implemented (strategy-id uint))
    (let
        (
            (strategy (unwrap! (map-get? improvement-strategies { strategy-id: strategy-id }) err-not-found))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set improvement-strategies
            { strategy-id: strategy-id }
            (merge strategy { implemented: true })
        )
        (ok true)
    )
)

(define-read-only (get-survey-template (template-id uint))
    (ok (map-get? survey-templates { template-id: template-id }))
)

(define-read-only (get-response (response-id uint))
    (ok (map-get? survey-responses { response-id: response-id }))
)

(define-read-only (get-analysis (template-id uint) (period uint))
    (ok (map-get? analysis-results { template-id: template-id, period: period }))
)

(define-read-only (get-improvement-strategy (strategy-id uint))
    (ok (map-get? improvement-strategies { strategy-id: strategy-id }))
)

