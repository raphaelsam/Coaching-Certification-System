;; Coaching Certification System Smart Contract
;; A comprehensive system for managing coach certifications, courses, and credentials

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-expired (err u105))
(define-constant err-not-completed (err u106))
(define-constant err-invalid-level (err u107))
(define-constant err-prerequisite-missing (err u108))
(define-constant err-invalid-input (err u109))

;; Data Variables
(define-data-var cert-id-nonce uint u0)
(define-data-var course-id-nonce uint u0)
(define-data-var enrollment-id-nonce uint u0)

;; Data Maps
(define-map certifications
    uint
    {
        coach: principal,
        course-id: uint,
        issued-at: uint,
        expires-at: uint,
        level: (string-ascii 20),
        status: (string-ascii 20),
        issuer: principal,
        score: uint
    }
)

(define-map courses
    uint
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        level: (string-ascii 20),
        duration: uint,
        max-students: uint,
        enrolled-count: uint,
        prerequisite: (optional uint),
        active: bool,
        created-by: principal
    }
)

(define-map enrollments
    uint
    {
        student: principal,
        course-id: uint,
        enrolled-at: uint,
        completed: bool,
        progress: uint,
        final-score: uint
    }
)

(define-map coach-profiles
    principal
    {
        name: (string-ascii 100),
        specialization: (string-ascii 100),
        total-certs: uint,
        active-certs: uint,
        registered-at: uint
    }
)

(define-map authorized-issuers principal bool)
(define-map course-instructors { course-id: uint, instructor: principal } bool)
(define-map student-courses { student: principal, course-id: uint } uint)

;; Read-only functions
(define-read-only (get-certification (cert-id uint))
    (ok (map-get? certifications cert-id))
)

(define-read-only (get-course (course-id uint))
    (ok (map-get? courses course-id))
)

(define-read-only (get-enrollment (enrollment-id uint))
    (ok (map-get? enrollments enrollment-id))
)

(define-read-only (get-coach-profile (coach principal))
    (ok (map-get? coach-profiles coach))
)

(define-read-only (is-authorized-issuer (issuer principal))
    (ok (default-to false (map-get? authorized-issuers issuer)))
)

(define-read-only (is-certification-valid (cert-id uint))
    (let ((cert (unwrap! (map-get? certifications cert-id) (ok false))))
        (ok (and 
            (is-eq (get status cert) "active")
            (> (get expires-at cert) block-height)
        ))
    )
)

(define-read-only (get-student-enrollment (student principal) (course-id uint))
    (ok (map-get? student-courses { student: student, course-id: course-id }))
)

;; Private functions
(define-private (is-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (check-prerequisite (course-id uint) (student principal))
    (let ((course (unwrap! (map-get? courses course-id) false)))
        (match (get prerequisite course)
            prereq-id (match (map-get? student-courses { student: student, course-id: prereq-id })
                enrollment-id (let ((enrollment (unwrap! (map-get? enrollments enrollment-id) false)))
                    (get completed enrollment)
                )
                false
            )
            true
        )
    )
)

(define-private (validate-level (level (string-ascii 20)))
    (or (is-eq level "beginner")
        (is-eq level "intermediate")
        (is-eq level "advanced")
        (is-eq level "expert")
        (is-eq level "master"))
)

(define-private (validate-string-not-empty (str (string-ascii 100)))
    (> (len str) u0)
)

(define-private (validate-description (desc (string-ascii 500)))
    (> (len desc) u0)
)

;; Public functions - Administration
(define-public (add-authorized-issuer (issuer principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (not (is-eq issuer contract-owner)) err-invalid-input)
        (let ((validated-issuer issuer))
            (ok (map-set authorized-issuers validated-issuer true))
        )
    )
)

(define-public (remove-authorized-issuer (issuer principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (let ((validated-issuer issuer))
            (ok (map-delete authorized-issuers validated-issuer))
        )
    )
)

;; Public functions - Course Management
(define-public (create-course (name (string-ascii 100)) (description (string-ascii 500)) 
                               (level (string-ascii 20)) (duration uint) (max-students uint)
                               (prerequisite (optional uint)))
    (let (
        (course-id (+ (var-get course-id-nonce) u1))
        (validated-name name)
        (validated-desc description)
        (validated-level level)
        (validated-duration duration)
        (validated-max max-students)
        (validated-prereq prerequisite)
    )
        (asserts! (or (is-owner) (default-to false (map-get? authorized-issuers tx-sender))) err-unauthorized)
        (asserts! (validate-string-not-empty validated-name) err-invalid-input)
        (asserts! (validate-description validated-desc) err-invalid-input)
        (asserts! (validate-level validated-level) err-invalid-level)
        (asserts! (> validated-duration u0) err-invalid-input)
        (asserts! (> validated-max u0) err-invalid-input)
        (map-set courses course-id {
            name: validated-name,
            description: validated-desc,
            level: validated-level,
            duration: validated-duration,
            max-students: validated-max,
            enrolled-count: u0,
            prerequisite: validated-prereq,
            active: true,
            created-by: tx-sender
        })
        (map-set course-instructors { course-id: course-id, instructor: tx-sender } true)
        (var-set course-id-nonce course-id)
        (ok course-id)
    )
)

(define-public (update-course-status (course-id uint) (active bool))
    (let ((course (unwrap! (map-get? courses course-id) err-not-found)))
        (asserts! (is-eq tx-sender (get created-by course)) err-unauthorized)
        (ok (map-set courses course-id (merge course { active: active })))
    )
)

;; Public functions - Enrollment
(define-public (enroll-in-course (course-id uint))
    (let (
        (course (unwrap! (map-get? courses course-id) err-not-found))
        (enrollment-id (+ (var-get enrollment-id-nonce) u1))
    )
        (asserts! (get active course) err-invalid-status)
        (asserts! (< (get enrolled-count course) (get max-students course)) err-invalid-status)
        (asserts! (is-none (map-get? student-courses { student: tx-sender, course-id: course-id })) err-already-exists)
        (asserts! (check-prerequisite course-id tx-sender) err-prerequisite-missing)
        (map-set enrollments enrollment-id {
            student: tx-sender,
            course-id: course-id,
            enrolled-at: block-height,
            completed: false,
            progress: u0,
            final-score: u0
        })
        (map-set student-courses { student: tx-sender, course-id: course-id } enrollment-id)
        (map-set courses course-id (merge course { enrolled-count: (+ (get enrolled-count course) u1) }))
        (var-set enrollment-id-nonce enrollment-id)
        (ok enrollment-id)
    )
)

(define-public (update-progress (enrollment-id uint) (progress uint))
    (let ((enrollment (unwrap! (map-get? enrollments enrollment-id) err-not-found)))
        (asserts! (is-eq tx-sender (get student enrollment)) err-unauthorized)
        (asserts! (<= progress u100) err-invalid-status)
        (ok (map-set enrollments enrollment-id (merge enrollment { progress: progress })))
    )
)

(define-public (complete-course (enrollment-id uint) (final-score uint))
    (let (
        (validated-id enrollment-id)
        (validated-score final-score)
        (enrollment (unwrap! (map-get? enrollments validated-id) err-not-found))
        (course (unwrap! (map-get? courses (get course-id enrollment)) err-not-found))
    )
        (asserts! (default-to false (map-get? course-instructors 
            { course-id: (get course-id enrollment), instructor: tx-sender })) err-unauthorized)
        (asserts! (<= validated-score u100) err-invalid-status)
        (ok (map-set enrollments validated-id (merge enrollment { 
            completed: true, 
            progress: u100,
            final-score: validated-score 
        })))
    )
)

;; Public functions - Certification
(define-public (issue-certification (coach principal) (course-id uint) 
                                     (validity-period uint) (level (string-ascii 20)) (score uint))
    (let (
        (cert-id (+ (var-get cert-id-nonce) u1))
        (validated-coach coach)
        (validated-course course-id)
        (validated-period validity-period)
        (validated-level level)
        (validated-score score)
        (enrollment-id (unwrap! (map-get? student-courses { student: validated-coach, course-id: validated-course }) err-not-found))
        (enrollment (unwrap! (map-get? enrollments enrollment-id) err-not-found))
        (profile (default-to { name: "", specialization: "", total-certs: u0, active-certs: u0, registered-at: block-height }
                             (map-get? coach-profiles validated-coach)))
    )
        (asserts! (default-to false (map-get? authorized-issuers tx-sender)) err-unauthorized)
        (asserts! (get completed enrollment) err-not-completed)
        (asserts! (<= validated-score u100) err-invalid-status)
        (asserts! (validate-level validated-level) err-invalid-level)
        (asserts! (> validated-period u0) err-invalid-input)
        (map-set certifications cert-id {
            coach: validated-coach,
            course-id: validated-course,
            issued-at: block-height,
            expires-at: (+ block-height validated-period),
            level: validated-level,
            status: "active",
            issuer: tx-sender,
            score: validated-score
        })
        (map-set coach-profiles validated-coach (merge profile {
            total-certs: (+ (get total-certs profile) u1),
            active-certs: (+ (get active-certs profile) u1)
        }))
        (var-set cert-id-nonce cert-id)
        (ok cert-id)
    )
)

(define-public (revoke-certification (cert-id uint))
    (let ((cert (unwrap! (map-get? certifications cert-id) err-not-found)))
        (asserts! (is-eq tx-sender (get issuer cert)) err-unauthorized)
        (asserts! (is-eq (get status cert) "active") err-invalid-status)
        (ok (map-set certifications cert-id (merge cert { status: "revoked" })))
    )
)

(define-public (renew-certification (cert-id uint) (validity-period uint))
    (let ((cert (unwrap! (map-get? certifications cert-id) err-not-found)))
        (asserts! (default-to false (map-get? authorized-issuers tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status cert) "active") err-invalid-status)
        (ok (map-set certifications cert-id (merge cert { 
            expires-at: (+ block-height validity-period) 
        })))
    )
)

;; Public functions - Profile Management
(define-public (register-coach (name (string-ascii 100)) (specialization (string-ascii 100)))
    (let (
        (validated-name name)
        (validated-spec specialization)
    )
        (asserts! (is-none (map-get? coach-profiles tx-sender)) err-already-exists)
        (asserts! (validate-string-not-empty validated-name) err-invalid-input)
        (asserts! (validate-string-not-empty validated-spec) err-invalid-input)
        (ok (map-set coach-profiles tx-sender {
            name: validated-name,
            specialization: validated-spec,
            total-certs: u0,
            active-certs: u0,
            registered-at: block-height
        }))
    )
)

(define-public (update-coach-profile (name (string-ascii 100)) (specialization (string-ascii 100)))
    (let (
        (validated-name name)
        (validated-spec specialization)
        (profile (unwrap! (map-get? coach-profiles tx-sender) err-not-found))
    )
        (asserts! (validate-string-not-empty validated-name) err-invalid-input)
        (asserts! (validate-string-not-empty validated-spec) err-invalid-input)
        (ok (map-set coach-profiles tx-sender (merge profile {
            name: validated-name,
            specialization: validated-spec
        })))
    )
)