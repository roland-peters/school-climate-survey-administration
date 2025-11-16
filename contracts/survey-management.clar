
(define-constant err-unauthorized (err u1))
(define-constant err-survey-not-found (err u2))
(define-constant err-invalid-response (err u3))

(define-data-var survey-counter uint u0)
(define-data-var response-counter uint u0)
(define-data-var school-counter uint u0)

(define-map schools
  { school-id: uint }
  {
    name: (string-ascii 256),
    admin: principal,
    grade-levels: (string-ascii 128),
    total-students: uint,
    registered-at: uint
  }
)

(define-map surveys
  { survey-id: uint }
  {
    school-id: uint,
    survey-type: (string-ascii 64),
    deployment-status: (string-ascii 32),
    total-questions: uint,
    total-responses: uint,
    created-at: uint,
    deadline: uint
  }
)

(define-map response-collection
  { response-id: uint }
  {
    survey-id: uint,
    respondent: principal,
    response-data-hash: (string-ascii 256),
    submitted-at: uint,
    is-anonymous: bool
  }
)

(define-map data-analysis
  { survey-id: uint, metric-id: uint }
  {
    metric-name: (string-ascii 64),
    calculated-value: uint,
    analysis-timestamp: uint,
    trend-direction: (string-ascii 32)
  }
)

(define-map reporting-records
  { report-id: uint }
  {
    survey-id: uint,
    report-generated-at: uint,
    prepared-by: principal,
    data-aggregated: bool,
    insights-included: bool
  }
)

(define-public (register-school (name (string-ascii 256)) (grades (string-ascii 128)) (students uint))
  (let
    (
      (new-id (+ (var-get school-counter) u1))
      (caller tx-sender)
    )
    (map-set schools
      { school-id: new-id }
      {
        name: name,
        admin: caller,
        grade-levels: grades,
        total-students: students,
        registered-at: u0
      }
    )
    (var-set school-counter new-id)
    (ok new-id)
  )
)

(define-public (deploy-survey (school-id uint) (survey-type (string-ascii 64)) (total-questions uint))
  (let
    (
      (school (map-get? schools { school-id: school-id }))
      (new-survey-id (+ (var-get survey-counter) u1))
    )
    (match school
      school-data
        (if (is-eq (get admin school-data) tx-sender)
          (begin
            (map-set surveys
              { survey-id: new-survey-id }
              {
                school-id: school-id,
                survey-type: survey-type,
                deployment-status: "active",
                total-questions: total-questions,
                total-responses: u0,
                created-at: u0,
                deadline: u0
              }
            )
            (var-set survey-counter new-survey-id)
            (ok new-survey-id)
          )
          err-unauthorized
        )
      err-survey-not-found
    )
  )
)

(define-public (submit-response (survey-id uint) (respondent principal) (data-hash (string-ascii 256)) (anonymous bool))
  (let
    (
      (survey (map-get? surveys { survey-id: survey-id }))
      (new-response-id (+ (var-get response-counter) u1))
    )
    (match survey
      survey-data
        (begin
          (map-set response-collection
            { response-id: new-response-id }
            {
              survey-id: survey-id,
              respondent: respondent,
              response-data-hash: data-hash,
              submitted-at: u0,
              is-anonymous: anonymous
            }
          )
          (map-set surveys
            { survey-id: survey-id }
            (merge survey-data
              { total-responses: (+ (get total-responses survey-data) u1) }
            )
          )
          (var-set response-counter new-response-id)
          (ok new-response-id)
        )
      err-invalid-response
    )
  )
)

(define-public (record-analysis-metric (survey-id uint) (metric-id uint) (metric-name (string-ascii 64)) (value uint) (trend (string-ascii 32)))
  (let ((survey (map-get? surveys { survey-id: survey-id })))
    (match survey
      survey-data
        (begin
          (map-set data-analysis
            { survey-id: survey-id, metric-id: metric-id }
            {
              metric-name: metric-name,
              calculated-value: value,
              analysis-timestamp: u0,
              trend-direction: trend
            }
          )
          (ok true)
        )
      err-survey-not-found
    )
  )
)

(define-public (generate-report (survey-id uint) (generated-by principal))
  (let
    (
      (survey (map-get? surveys { survey-id: survey-id }))
      (new-report-id (+ (var-get response-counter) u1))
    )
    (match survey
      survey-data
        (begin
          (map-set reporting-records
            { report-id: new-report-id }
            {
              survey-id: survey-id,
              report-generated-at: u0,
              prepared-by: generated-by,
              data-aggregated: true,
              insights-included: true
            }
          )
          (ok new-report-id)
        )
      err-survey-not-found
    )
  )
)

(define-public (close-survey (survey-id uint))
  (let ((survey (map-get? surveys { survey-id: survey-id })))
    (match survey
      survey-data
        (begin
          (map-set surveys
            { survey-id: survey-id }
            (merge survey-data { deployment-status: "closed" })
          )
          (ok true)
        )
      err-survey-not-found
    )
  )
)

(define-read-only (get-school-info (school-id uint))
  (map-get? schools { school-id: school-id })
)

(define-read-only (get-survey-info (survey-id uint))
  (map-get? surveys { survey-id: survey-id })
)

(define-read-only (get-response-info (response-id uint))
  (map-get? response-collection { response-id: response-id })
)

(define-read-only (get-analysis-metric (survey-id uint) (metric-id uint))
  (map-get? data-analysis { survey-id: survey-id, metric-id: metric-id })
)

(define-read-only (get-report-info (report-id uint))
  (map-get? reporting-records { report-id: report-id })
)

(define-read-only (get-total-surveys)
  (var-get survey-counter)
)

(define-read-only (get-total-responses)
  (var-get response-counter)
)

