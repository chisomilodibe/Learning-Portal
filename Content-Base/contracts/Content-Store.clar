;; Digital Learning Content Marketplace Smart Contract
;; A blockchain-powered educational platform enabling content creators to publish and monetize 
;; digital learning materials while providing students with secure, time-limited access to 
;; educational resources through transparent payment processing and automated access management.

(define-constant contract-owner tx-sender)

;; System error codes
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-ACCESS-DENIED (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-CONTENT-DISABLED (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))

;; Platform operational constants
(define-constant max-content-items-per-creator u100)
(define-constant content-access-period-blocks u90000) ;; Approximately 6 months in blocks
(define-constant fee-calculation-basis u10000)
(define-constant max-platform-fee-percentage u2500) ;; 25% maximum platform fee

;; Primary data store for educational content metadata
(define-map digital-content-catalog
  { content-id: uint }
  {
    creator-address: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    price-ustx: uint,
    category: (string-ascii 50),
    created-at: uint,
    active-status: bool
  }
)

;; Maps creators to their published content collections
(define-map creator-content-index
  { creator: principal }
  { content-ids: (list 100 uint) }
)

;; Tracks individual purchase transactions and access rights
(define-map student-access-records
  { student: principal, content-id: uint }
  { purchased-at: uint, expires-at: uint }
)

;; Maps students to their purchased content libraries
(define-map student-content-library
  { student: principal }
  { owned-content-ids: (list 100 uint) }
)

;; Configurable platform fee percentage (in basis points)
(define-data-var platform-fee-rate uint u250)

;; Auto-incrementing content identifier generator
(define-data-var current-content-id-counter uint u1)

;; Generates unique sequential content identifiers
(define-private (create-next-content-id)
  (let
    ((next-id (var-get current-content-id-counter)))
    (begin
      (var-set current-content-id-counter (+ next-id u1))
      next-id
    )
  )
)

;; Calculates platform fee from total transaction amount
(define-private (calculate-platform-fee (total-amount uint))
  (/ (* total-amount (var-get platform-fee-rate)) fee-calculation-basis)
)

;; Safely appends content ID to user's content list with bounds checking
(define-private (add-content-to-list (content-id uint) (current-list (list 100 uint)))
  (if (>= (len current-list) u99)
    current-list
    (unwrap! (as-max-len? (append current-list content-id) u100) current-list)
  )
)

;; Validates content title meets length requirements
(define-private (validate-title (title (string-ascii 100)))
  (and
    (> (len title) u0)
    (<= (len title) u100)
  )
)

;; Validates content description meets length requirements
(define-private (validate-description (description (string-utf8 500)))
  (and
    (> (len description) u0)
    (<= (len description) u500)
  )
)

;; Validates content category meets format requirements
(define-private (validate-category (category (string-ascii 50)))
  (and
    (> (len category) u0)
    (<= (len category) u50)
  )
)

;; Validates content ID is within acceptable range
(define-private (validate-content-id (content-id uint))
  (and
    (> content-id u0)
    (< content-id (var-get current-content-id-counter))
  )
)

;; Checks if student has purchased specific content item
(define-read-only (check-student-ownership (student principal) (content-id uint))
  (is-some (map-get? student-access-records { student: student, content-id: content-id }))
)

;; Verifies content exists and is available for purchase
(define-read-only (check-content-availability (content-id uint))
  (match (map-get? digital-content-catalog { content-id: content-id })
    content-data (get active-status content-data)
    false
  )
)

;; Retrieves complete content information by ID
(define-read-only (fetch-content-info (content-id uint))
  (map-get? digital-content-catalog { content-id: content-id })
)

;; Gets all content published by specific creator
(define-read-only (fetch-creator-portfolio (creator principal))
  (map-get? creator-content-index { creator: creator })
)

;; Gets all content owned by specific student
(define-read-only (fetch-student-library (student principal))
  (map-get? student-content-library { student: student })
)

;; Retrieves detailed purchase information for specific transaction
(define-read-only (fetch-purchase-details (student principal) (content-id uint))
  (map-get? student-access-records { student: student, content-id: content-id })
)

;; Validates if student's content access is still within valid time period
(define-read-only (check-access-validity (student principal) (content-id uint))
  (let
    ((access-record (map-get? student-access-records { student: student, content-id: content-id })))
    
    (match access-record
      purchase-data (>= (get expires-at purchase-data) block-height)
      false)
  )
)

;; Creates and publishes new educational content to the marketplace
(define-public (create-content 
                (title (string-ascii 100)) 
                (description (string-utf8 500)) 
                (price-ustx uint) 
                (category (string-ascii 50)))
  (let
    (
      (new-content-id (create-next-content-id))
    )
    ;; Comprehensive input validation
    (asserts! (validate-title title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-description description) ERR-INVALID-PARAMETERS)
    (asserts! (validate-category category) ERR-INVALID-PARAMETERS)
    (asserts! (> price-ustx u0) ERR-INVALID-AMOUNT)
    
    ;; Store content metadata in catalog
    (map-set digital-content-catalog
      { content-id: new-content-id }
      {
        creator-address: tx-sender,
        title: title,
        description: description,
        price-ustx: price-ustx,
        category: category,
        created-at: block-height,
        active-status: true
      }
    )
    
    ;; Update creator's content index
    (match (map-get? creator-content-index { creator: tx-sender })
      existing-index (map-set creator-content-index 
                      { creator: tx-sender }
                      { content-ids: (add-content-to-list new-content-id (get content-ids existing-index)) })
      (map-set creator-content-index
        { creator: tx-sender }
        { content-ids: (list new-content-id) })
    )
    
    (ok new-content-id)
  )
)

;; Updates existing content information (creator-only operation)
(define-public (update-content-info 
                (content-id uint) 
                (new-title (string-ascii 100)) 
                (new-description (string-utf8 500)) 
                (new-price uint) 
                (new-category (string-ascii 50)))
  (let
    ((content-data (map-get? digital-content-catalog { content-id: content-id })))
    
    ;; Validate all input parameters
    (asserts! (validate-content-id content-id) ERR-INVALID-PARAMETERS)
    (asserts! (validate-title new-title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-description new-description) ERR-INVALID-PARAMETERS)
    (asserts! (validate-category new-category) ERR-INVALID-PARAMETERS)
    (asserts! (> new-price u0) ERR-INVALID-AMOUNT)
    (asserts! (is-some content-data) ERR-NOT-FOUND)
    
    (let ((content-record (unwrap-panic content-data)))
      (asserts! (is-eq (get creator-address content-record) tx-sender) ERR-ACCESS-DENIED)
      
      ;; Update content with new information
      (map-set digital-content-catalog
        { content-id: content-id }
        {
          creator-address: (get creator-address content-record),
          title: new-title,
          description: new-description,
          price-ustx: new-price,
          category: new-category,
          created-at: (get created-at content-record),
          active-status: (get active-status content-record)
        })
      
      (ok true)
    )
  )
)

;; Deactivates content (removes from marketplace while preserving data)
(define-public (deactivate-content (content-id uint))
  (let
    ((content-data (map-get? digital-content-catalog { content-id: content-id })))
    
    (asserts! (validate-content-id content-id) ERR-INVALID-PARAMETERS)
    (asserts! (is-some content-data) ERR-NOT-FOUND)
    
    (let ((content-record (unwrap-panic content-data)))
      (asserts! (or 
                  (is-eq (get creator-address content-record) tx-sender)
                  (is-eq tx-sender contract-owner)
                ) 
                ERR-ACCESS-DENIED)
      
      ;; Set content status to inactive
      (map-set digital-content-catalog
        { content-id: content-id }
        {
          creator-address: (get creator-address content-record),
          title: (get title content-record),
          description: (get description content-record),
          price-ustx: (get price-ustx content-record),
          category: (get category content-record),
          created-at: (get created-at content-record),
          active-status: false
        })
      
      (ok true)
    )
  )
)

;; Processes content purchase with payment distribution and access management
(define-public (buy-content (content-id uint))
  (let
    (
      (content-data (map-get? digital-content-catalog { content-id: content-id }))
    )
    
    (asserts! (validate-content-id content-id) ERR-INVALID-PARAMETERS)
    (asserts! (is-some content-data) ERR-NOT-FOUND)
    
    (let 
      (
        (content-info (unwrap-panic content-data))
      )
      
      (asserts! (get active-status content-info) ERR-CONTENT-DISABLED)
      
      (let
        (
          (creator-address (get creator-address content-info))
          (total-price (get price-ustx content-info))
          (platform-fee (calculate-platform-fee total-price))
          (creator-earnings (- total-price platform-fee))
          (access-expiry (+ block-height content-access-period-blocks))
        )
        
        ;; Transfer payment to content creator
        (let ((creator-transfer (stx-transfer? creator-earnings tx-sender creator-address)))
          (asserts! (is-ok creator-transfer) ERR-INSUFFICIENT-BALANCE)
          
          ;; Transfer platform fee to contract owner
          (let ((platform-transfer (stx-transfer? platform-fee tx-sender contract-owner)))
            (asserts! (is-ok platform-transfer) ERR-INSUFFICIENT-BALANCE)
            
            ;; Record purchase and access rights
            (map-set student-access-records
              { student: tx-sender, content-id: content-id }
              { purchased-at: block-height, expires-at: access-expiry }
            )
            
            ;; Add content to student's library
            (match (map-get? student-content-library { student: tx-sender })
              existing-library (map-set student-content-library 
                                { student: tx-sender }
                                { owned-content-ids: (add-content-to-list content-id (get owned-content-ids existing-library)) })
              (map-set student-content-library
                { student: tx-sender }
                { owned-content-ids: (list content-id) })
            )
            
            (ok true)
          )
        )
      )
    )
  )
)

;; Extends access period for previously purchased content
(define-public (renew-content-access (content-id uint))
  (let
    (
      (access-record (map-get? student-access-records { student: tx-sender, content-id: content-id }))
      (content-data (map-get? digital-content-catalog { content-id: content-id }))
    )
    
    (asserts! (validate-content-id content-id) ERR-INVALID-PARAMETERS)
    (asserts! (is-some access-record) ERR-NOT-FOUND)
    (asserts! (is-some content-data) ERR-NOT-FOUND)
    
    (let 
      (
        (purchase-info (unwrap-panic access-record))
        (content-info (unwrap-panic content-data))
      )
      
      (asserts! (get active-status content-info) ERR-CONTENT-DISABLED)
      
      (let
        (
          (creator-address (get creator-address content-info))
          (renewal-price (get price-ustx content-info))
          (platform-fee (calculate-platform-fee renewal-price))
          (creator-earnings (- renewal-price platform-fee))
          (current-expiry (get expires-at purchase-info))
          (new-expiry (+ current-expiry content-access-period-blocks))
        )
        
        ;; Process renewal payment to creator
        (let ((creator-transfer (stx-transfer? creator-earnings tx-sender creator-address)))
          (asserts! (is-ok creator-transfer) ERR-INSUFFICIENT-BALANCE)
          
          ;; Process platform fee for renewal
          (let ((platform-transfer (stx-transfer? platform-fee tx-sender contract-owner)))
            (asserts! (is-ok platform-transfer) ERR-INSUFFICIENT-BALANCE)
            
            ;; Update access expiration date
            (map-set student-access-records
              { student: tx-sender, content-id: content-id }
              { 
                purchased-at: (get purchased-at purchase-info),
                expires-at: new-expiry 
              }
            )
            
            (ok true)
          )
        )
      )
    )
  )
)

;; Updates platform fee percentage (owner-only administrative function)
(define-public (set-platform-fee-rate (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (asserts! (<= new-fee-rate max-platform-fee-percentage) ERR-INVALID-AMOUNT)
    (var-set platform-fee-rate new-fee-rate)
    (ok true)
  )
)

;; Emergency fund withdrawal for contract maintenance (owner-only)
(define-public (withdraw-contract-funds (withdrawal-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (asserts! (<= withdrawal-amount (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-BALANCE)
    (as-contract (stx-transfer? withdrawal-amount tx-sender contract-owner))
  )
)