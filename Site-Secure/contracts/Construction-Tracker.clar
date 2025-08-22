;; Decentralized Construction Compliance Smart Contract
;; This contract manages construction project compliance, inspections, and violations

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROJECT_NOT_FOUND (err u101))
(define-constant ERR_INSPECTOR_NOT_FOUND (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_INPUT (err u105))
(define-constant ERR_INSUFFICIENT_STAKE (err u106))
(define-constant ERR_PROJECT_NOT_ACTIVE (err u107))
(define-constant ERR_VIOLATION_NOT_FOUND (err u108))

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var inspection-counter uint u0)
(define-data-var violation-counter uint u0)
(define-data-var min-inspector-stake uint u1000000) ;; 1 STX minimum stake

;; Project Status Constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_COMPLETED u2)
(define-constant STATUS_SUSPENDED u3)
(define-constant STATUS_CANCELLED u4)

;; Compliance Status Constants
(define-constant COMPLIANCE_PENDING u0)
(define-constant COMPLIANCE_APPROVED u1)
(define-constant COMPLIANCE_REJECTED u2)
(define-constant COMPLIANCE_UNDER_REVIEW u3)

;; Data Maps

;; Project information
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    location: (string-ascii 200),
    status: uint,
    compliance-status: uint,
    created-at: uint,
    updated-at: uint,
    estimated-completion: uint,
    total-inspections: uint,
    passed-inspections: uint
  }
)

;; Inspector registry
(define-map inspectors
  { inspector: principal }
  {
    name: (string-ascii 50),
    license-number: (string-ascii 50),
    specialization: (string-ascii 100),
    is-active: bool,
    stake-amount: uint,
    total-inspections: uint,
    reputation-score: uint,
    registered-at: uint
  }
)

;; Inspector stakes
(define-map inspector-stakes
  { inspector: principal }
  { amount: uint }
)

;; Inspections
(define-map inspections
  { inspection-id: uint }
  {
    project-id: uint,
    inspector: principal,
    inspection-type: (string-ascii 50),
    result: uint, ;; 0=pending, 1=pass, 2=fail, 3=conditional-pass
    notes: (string-ascii 500),
    timestamp: uint,
    verification-hash: (buff 32)
  }
)

;; Violations
(define-map violations
  { violation-id: uint }
  {
    project-id: uint,
    inspector: principal,
    violation-type: (string-ascii 100),
    severity: uint, ;; 1=low, 2=medium, 3=high, 4=critical
    description: (string-ascii 500),
    status: uint, ;; 0=open, 1=resolved, 2=disputed
    reported-at: uint,
    resolved-at: (optional uint)
  }
)

;; Project authorizations (who can manage each project)
(define-map project-authorizations
  { project-id: uint, authorized-user: principal }
  { can-manage: bool }
)

;; Read-only functions

;; Get project details
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Get inspector details
(define-read-only (get-inspector (inspector principal))
  (map-get? inspectors { inspector: inspector })
)

;; Get inspection details
(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections { inspection-id: inspection-id })
)

;; Get violation details
(define-read-only (get-violation (violation-id uint))
  (map-get? violations { violation-id: violation-id })
)

;; Get current project counter
(define-read-only (get-project-counter)
  (var-get project-counter)
)

;; Get current inspection counter
(define-read-only (get-inspection-counter)
  (var-get inspection-counter)
)

;; Get current violation counter
(define-read-only (get-violation-counter)
  (var-get violation-counter)
)

;; Check if user can manage project
(define-read-only (can-manage-project (project-id uint) (user principal))
  (let ((project (unwrap! (get-project project-id) false)))
    (or 
      (is-eq (get owner project) user)
      (default-to false (get can-manage (map-get? project-authorizations { project-id: project-id, authorized-user: user })))
    )
  )
)

;; Check if inspector is active and qualified
(define-read-only (is-qualified-inspector (inspector principal))
  (match (get-inspector inspector)
    inspector-data (and 
      (get is-active inspector-data)
      (>= (get amount (default-to { amount: u0 } (map-get? inspector-stakes { inspector: inspector }))) (var-get min-inspector-stake))
    )
    false
  )
)

;; Calculate project compliance score
(define-read-only (calculate-compliance-score (project-id uint))
  (match (get-project project-id)
    project-data 
      (let ((total (get total-inspections project-data))
            (passed (get passed-inspections project-data)))
        (if (is-eq total u0)
          u0
          (/ (* passed u100) total)
        )
      )
    u0
  )
)

;; Helper function to validate string input
(define-private (is-valid-string (input (string-ascii 500)))
  (and (> (len input) u0) (<= (len input) u500))
)

;; Helper function to validate project exists
(define-private (validate-project-exists (project-id uint))
  (is-some (get-project project-id))
)

;; Helper function to validate inspector exists
(define-private (validate-inspector-exists (inspector principal))
  (is-some (get-inspector inspector))
)

;; Helper function to validate violation exists
(define-private (validate-violation-exists (violation-id uint))
  (is-some (get-violation violation-id))
)

;; Public functions

;; Register a new construction project
(define-public (register-project (name (string-ascii 100)) (description (string-ascii 500)) (location (string-ascii 200)) (estimated-completion uint))
  (let ((new-project-id (+ (var-get project-counter) u1))
        (validated-name (if (and (> (len name) u0) (<= (len name) u100)) name ""))
        (validated-description (if (and (>= (len description) u0) (<= (len description) u500)) description ""))
        (validated-location (if (and (> (len location) u0) (<= (len location) u200)) location "")))
    (begin
      (asserts! (> (len validated-name) u0) ERR_INVALID_INPUT)
      (asserts! (> (len validated-location) u0) ERR_INVALID_INPUT)
      (asserts! (> estimated-completion block-height) ERR_INVALID_INPUT)
      
      (map-set projects
        { project-id: new-project-id }
        {
          owner: tx-sender,
          name: validated-name,
          description: validated-description,
          location: validated-location,
          status: STATUS_PENDING,
          compliance-status: COMPLIANCE_PENDING,
          created-at: block-height,
          updated-at: block-height,
          estimated-completion: estimated-completion,
          total-inspections: u0,
          passed-inspections: u0
        }
      )
      
      (var-set project-counter new-project-id)
      (ok new-project-id)
    )
  )
)

;; Register as an inspector
(define-public (register-inspector (name (string-ascii 50)) (license-number (string-ascii 50)) (specialization (string-ascii 100)))
  (let ((stake-amount (var-get min-inspector-stake))
        (validated-name (if (and (> (len name) u0) (<= (len name) u50)) name ""))
        (validated-license (if (and (> (len license-number) u0) (<= (len license-number) u50)) license-number ""))
        (validated-specialization (if (and (>= (len specialization) u0) (<= (len specialization) u100)) specialization "")))
    (begin
      (asserts! (> (len validated-name) u0) ERR_INVALID_INPUT)
      (asserts! (> (len validated-license) u0) ERR_INVALID_INPUT)
      (asserts! (is-none (get-inspector tx-sender)) ERR_ALREADY_EXISTS)
      
      ;; Transfer stake to contract
      (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
      
      (map-set inspectors
        { inspector: tx-sender }
        {
          name: validated-name,
          license-number: validated-license,
          specialization: validated-specialization,
          is-active: true,
          stake-amount: stake-amount,
          total-inspections: u0,
          reputation-score: u100, ;; Start with 100% reputation
          registered-at: block-height
        }
      )
      
      (map-set inspector-stakes
        { inspector: tx-sender }
        { amount: stake-amount }
      )
      
      (ok true)
    )
  )
)

;; Update project status (only project owner or authorized users)
(define-public (update-project-status (project-id uint) (new-status uint))
  (let ((project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND)))
    (begin
      (asserts! (validate-project-exists project-id) ERR_PROJECT_NOT_FOUND)
      (asserts! (can-manage-project project-id tx-sender) ERR_UNAUTHORIZED)
      (asserts! (<= new-status STATUS_CANCELLED) ERR_INVALID_STATUS)
      
      (map-set projects
        { project-id: project-id }
        (merge project { 
          status: new-status, 
          updated-at: block-height 
        })
      )
      
      (ok true)
    )
  )
)

;; Conduct an inspection
(define-public (conduct-inspection 
                 (project-id uint) 
                 (inspection-type (string-ascii 50)) 
                 (result uint) 
                 (notes (string-ascii 500))
                 (verification-hash (buff 32)))
  (let ((project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND))
        (new-inspection-id (+ (var-get inspection-counter) u1))
        (validated-type (if (and (> (len inspection-type) u0) (<= (len inspection-type) u50)) inspection-type ""))
        (validated-notes (if (and (>= (len notes) u0) (<= (len notes) u500)) notes ""))
        (validated-hash (if (is-eq (len verification-hash) u32) verification-hash 0x00000000000000000000000000000000)))
    (begin
      (asserts! (validate-project-exists project-id) ERR_PROJECT_NOT_FOUND)
      (asserts! (is-qualified-inspector tx-sender) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status project) STATUS_ACTIVE) ERR_PROJECT_NOT_ACTIVE)
      (asserts! (<= result u3) ERR_INVALID_INPUT)
      (asserts! (> (len validated-type) u0) ERR_INVALID_INPUT)
      
      ;; Record the inspection
      (map-set inspections
        { inspection-id: new-inspection-id }
        {
          project-id: project-id,
          inspector: tx-sender,
          inspection-type: validated-type,
          result: result,
          notes: validated-notes,
          timestamp: block-height,
          verification-hash: validated-hash
        }
      )
      
      ;; Update project inspection counters
      (let ((updated-total (+ (get total-inspections project) u1))
            (updated-passed (if (or (is-eq result u1) (is-eq result u3)) ;; pass or conditional pass
                              (+ (get passed-inspections project) u1)
                              (get passed-inspections project))))
        (map-set projects
          { project-id: project-id }
          (merge project {
            total-inspections: updated-total,
            passed-inspections: updated-passed,
            updated-at: block-height
          })
        )
      )
      
      ;; Update inspector stats
      (match (get-inspector tx-sender)
        inspector-data
          (map-set inspectors
            { inspector: tx-sender }
            (merge inspector-data {
              total-inspections: (+ (get total-inspections inspector-data) u1)
            })
          )
        false ;; Should not happen due to qualification check
      )
      
      (var-set inspection-counter new-inspection-id)
      (ok new-inspection-id)
    )
  )
)

;; Report a violation
(define-public (report-violation 
                 (project-id uint) 
                 (violation-type (string-ascii 100)) 
                 (severity uint) 
                 (description (string-ascii 500)))
  (let ((project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND))
        (new-violation-id (+ (var-get violation-counter) u1))
        (validated-type (if (and (> (len violation-type) u0) (<= (len violation-type) u100)) violation-type ""))
        (validated-description (if (and (> (len description) u0) (<= (len description) u500)) description "")))
    (begin
      (asserts! (validate-project-exists project-id) ERR_PROJECT_NOT_FOUND)
      (asserts! (is-qualified-inspector tx-sender) ERR_UNAUTHORIZED)
      (asserts! (and (>= severity u1) (<= severity u4)) ERR_INVALID_INPUT)
      (asserts! (> (len validated-type) u0) ERR_INVALID_INPUT)
      (asserts! (> (len validated-description) u0) ERR_INVALID_INPUT)
      
      (map-set violations
        { violation-id: new-violation-id }
        {
          project-id: project-id,
          inspector: tx-sender,
          violation-type: validated-type,
          severity: severity,
          description: validated-description,
          status: u0, ;; open
          reported-at: block-height,
          resolved-at: none
        }
      )
      
      ;; Update project compliance status based on severity
      (if (>= severity u3) ;; high or critical severity
        (map-set projects
          { project-id: project-id }
          (merge project { 
            compliance-status: COMPLIANCE_REJECTED,
            status: STATUS_SUSPENDED,
            updated-at: block-height
          })
        )
        (map-set projects
          { project-id: project-id }
          (merge project { 
            compliance-status: COMPLIANCE_UNDER_REVIEW,
            updated-at: block-height
          })
        )
      )
      
      (var-set violation-counter new-violation-id)
      (ok new-violation-id)
    )
  )
)

;; Resolve a violation (only project owner or authorized users)
(define-public (resolve-violation (violation-id uint))
  (let ((violation (unwrap! (get-violation violation-id) ERR_VIOLATION_NOT_FOUND)))
    (begin
      (asserts! (validate-violation-exists violation-id) ERR_VIOLATION_NOT_FOUND)
      (asserts! (can-manage-project (get project-id violation) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (is-eq (get status violation) u0) ERR_INVALID_STATUS) ;; must be open
      
      (map-set violations
        { violation-id: violation-id }
        (merge violation {
          status: u1, ;; resolved
          resolved-at: (some block-height)
        })
      )
      
      (ok true)
    )
  )
)

;; Add authorized user to project
(define-public (add-project-authorization (project-id uint) (authorized-user principal))
  (let ((project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND))
        (validated-user (if (not (is-eq authorized-user tx-sender)) authorized-user tx-sender)))
    (begin
      (asserts! (validate-project-exists project-id) ERR_PROJECT_NOT_FOUND)
      (asserts! (is-eq (get owner project) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (not (is-eq validated-user tx-sender)) ERR_INVALID_INPUT) ;; Can't authorize yourself
      
      (map-set project-authorizations
        { project-id: project-id, authorized-user: validated-user }
        { can-manage: true }
      )
      
      (ok true)
    )
  )
)

;; Remove authorized user from project
(define-public (remove-project-authorization (project-id uint) (authorized-user principal))
  (let ((project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND))
        (auth-key { project-id: project-id, authorized-user: authorized-user }))
    (begin
      (asserts! (validate-project-exists project-id) ERR_PROJECT_NOT_FOUND)
      (asserts! (is-eq (get owner project) tx-sender) ERR_UNAUTHORIZED)
      
      ;; Validate that the authorization exists before attempting to remove
      (asserts! (is-some (map-get? project-authorizations auth-key)) ERR_UNAUTHORIZED)
      
      (map-delete project-authorizations auth-key)
      
      (ok true)
    )
  )
)

;; Deactivate inspector (only contract owner)
(define-public (deactivate-inspector (inspector principal))
  (let ((inspector-data (unwrap! (get-inspector inspector) ERR_INSPECTOR_NOT_FOUND))
        (validated-inspector inspector))
    (begin
      (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
      (asserts! (validate-inspector-exists validated-inspector) ERR_INSPECTOR_NOT_FOUND)
      
      (map-set inspectors
        { inspector: validated-inspector }
        (merge inspector-data { is-active: false })
      )
      
      ;; Return stake
      (let ((stake-info (unwrap! (map-get? inspector-stakes { inspector: validated-inspector }) ERR_INSPECTOR_NOT_FOUND)))
        (try! (as-contract (stx-transfer? (get amount stake-info) tx-sender validated-inspector)))
        (map-delete inspector-stakes { inspector: validated-inspector })
      )
      
      (ok true)
    )
  )
)

;; Update minimum inspector stake (only contract owner)
(define-public (update-min-inspector-stake (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> new-amount u0) ERR_INVALID_INPUT)
    
    (var-set min-inspector-stake new-amount)
    (ok true)
  )
)