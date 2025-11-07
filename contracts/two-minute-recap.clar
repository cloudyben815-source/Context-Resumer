;; title: two-minute-recap
;; version: 1.0.0
;; summary: Generates a what/why/next summary for quick context restoration
;; description: A smart contract that creates and manages brief work summaries following
;;              the what/why/next framework, helping developers quickly understand their
;;              previous work context and what needs to be done next.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-recap (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-empty-field (err u204))
(define-constant max-what-length u500)
(define-constant max-why-length u500)
(define-constant max-next-length u500)
(define-constant max-tag-length u30)

;; Data Variables
(define-data-var recap-counter uint u0)
(define-data-var total-recaps-created uint u0)
(define-data-var contract-active bool true)

;; Data Maps
;; Main recap storage
(define-map recaps
  { recap-id: uint }
  {
    owner: principal,
    what: (string-utf8 500),
    why: (string-utf8 500),
    next: (string-utf8 500),
    project-name: (string-utf8 100),
    priority: uint,
    created-at: uint,
    updated-at: uint,
    is-completed: bool,
    linked-session-id: (optional uint)
  }
)

;; User recap index for easy lookup
(define-map user-recap-index
  { owner: principal, index: uint }
  { recap-id: uint }
)

;; User recap count
(define-map user-recap-count
  { owner: principal }
  { count: uint }
)

;; Project-based recap tracking
(define-map project-recaps
  { project-name: (string-utf8 100), index: uint }
  { recap-id: uint }
)

;; Project recap count
(define-map project-recap-count
  { project-name: (string-utf8 100) }
  { count: uint }
)

;; Tags for categorization
(define-map recap-tags
  { recap-id: uint }
  { tags: (list 5 (string-utf8 30)) }
)

;; Public Functions

;; Create a new recap
(define-public (create-recap
    (what (string-utf8 500))
    (why (string-utf8 500))
    (next (string-utf8 500))
    (project-name (string-utf8 100))
    (priority uint))
  (let
    (
      (new-recap-id (+ (var-get recap-counter) u1))
      (user tx-sender)
      (current-time stacks-block-height)
      (user-count (default-to u0 (get count (map-get? user-recap-count { owner: user }))))
      (proj-count (default-to u0 (get count (map-get? project-recap-count { project-name: project-name }))))
    )
    ;; Validate inputs
    (asserts! (> (len what) u0) err-empty-field)
    (asserts! (> (len why) u0) err-empty-field)
    (asserts! (> (len next) u0) err-empty-field)
    (asserts! (var-get contract-active) (err u205))
    
    ;; Create recap entry
    (map-set recaps
      { recap-id: new-recap-id }
      {
        owner: user,
        what: what,
        why: why,
        next: next,
        project-name: project-name,
        priority: priority,
        created-at: current-time,
        updated-at: current-time,
        is-completed: false,
        linked-session-id: none
      }
    )
    
    ;; Update user index
    (map-set user-recap-index
      { owner: user, index: user-count }
      { recap-id: new-recap-id }
    )
    
    ;; Update project index
    (map-set project-recaps
      { project-name: project-name, index: proj-count }
      { recap-id: new-recap-id }
    )
    
    ;; Update counters
    (map-set user-recap-count
      { owner: user }
      { count: (+ user-count u1) }
    )
    
    (map-set project-recap-count
      { project-name: project-name }
      { count: (+ proj-count u1) }
    )
    
    (var-set recap-counter new-recap-id)
    (var-set total-recaps-created (+ (var-get total-recaps-created) u1))
    
    (ok new-recap-id)
  )
)

;; Update an existing recap
(define-public (update-recap
    (recap-id uint)
    (what (string-utf8 500))
    (why (string-utf8 500))
    (next (string-utf8 500))
    (priority uint))
  (let
    (
      (existing-recap (unwrap! (map-get? recaps { recap-id: recap-id }) err-not-found))
      (current-time stacks-block-height)
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get owner existing-recap)) err-unauthorized)
    
    ;; Validate inputs
    (asserts! (> (len what) u0) err-empty-field)
    (asserts! (> (len why) u0) err-empty-field)
    (asserts! (> (len next) u0) err-empty-field)
    
    ;; Update recap
    (map-set recaps
      { recap-id: recap-id }
      (merge existing-recap {
        what: what,
        why: why,
        next: next,
        priority: priority,
        updated-at: current-time
      })
    )
    
    (ok true)
  )
)

;; Link recap to a workspace session
(define-public (link-to-session (recap-id uint) (session-id uint))
  (let
    (
      (existing-recap (unwrap! (map-get? recaps { recap-id: recap-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get owner existing-recap)) err-unauthorized)
    
    ;; Link session
    (map-set recaps
      { recap-id: recap-id }
      (merge existing-recap { linked-session-id: (some session-id) })
    )
    
    (ok true)
  )
)

;; Mark recap as completed
(define-public (complete-recap (recap-id uint))
  (let
    (
      (existing-recap (unwrap! (map-get? recaps { recap-id: recap-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get owner existing-recap)) err-unauthorized)
    
    ;; Mark as completed
    (map-set recaps
      { recap-id: recap-id }
      (merge existing-recap { is-completed: true })
    )
    
    (ok true)
  )
)

;; Add tags to a recap
(define-public (add-tags (recap-id uint) (tags (list 5 (string-utf8 30))))
  (let
    (
      (existing-recap (unwrap! (map-get? recaps { recap-id: recap-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get owner existing-recap)) err-unauthorized)
    
    ;; Add tags
    (map-set recap-tags
      { recap-id: recap-id }
      { tags: tags }
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get recap by ID
(define-read-only (get-recap (recap-id uint))
  (ok (map-get? recaps { recap-id: recap-id }))
)

;; Get recap tags
(define-read-only (get-recap-tags (recap-id uint))
  (ok (map-get? recap-tags { recap-id: recap-id }))
)

;; Get user's recap by index
(define-read-only (get-user-recap (owner principal) (index uint))
  (ok (map-get? user-recap-index { owner: owner, index: index }))
)

;; Get user's total recap count
(define-read-only (get-user-recap-count (owner principal))
  (ok (default-to u0 (get count (map-get? user-recap-count { owner: owner }))))
)

;; Get project recap by index
(define-read-only (get-project-recap (project-name (string-utf8 100)) (index uint))
  (ok (map-get? project-recaps { project-name: project-name, index: index }))
)

;; Get project recap count
(define-read-only (get-project-recap-count (project-name (string-utf8 100)))
  (ok (default-to u0 (get count (map-get? project-recap-count { project-name: project-name }))))
)

;; Get current recap counter
(define-read-only (get-recap-counter)
  (ok (var-get recap-counter))
)

;; Get total recaps created
(define-read-only (get-total-recaps-created)
  (ok (var-get total-recaps-created))
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Get latest recap for user
(define-read-only (get-latest-recap (owner principal))
  (let
    (
      (user-count (default-to u0 (get count (map-get? user-recap-count { owner: owner }))))
    )
    (if (> user-count u0)
      (ok (map-get? user-recap-index { owner: owner, index: (- user-count u1) }))
      (ok none)
    )
  )
)

;; Admin Functions

;; Deactivate contract (owner only)
(define-public (deactivate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active false)
    (ok true)
  )
)

;; Activate contract (owner only)
(define-public (activate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active true)
    (ok true)
  )
)

