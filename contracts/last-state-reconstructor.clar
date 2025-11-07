;; title: last-state-reconstructor
;; version: 1.0.0
;; summary: Restores tabs, files, and active branches from previous work sessions
;; description: A smart contract that manages workspace state snapshots for developers,
;;              allowing them to save and restore their complete working environment
;;              including open files, tabs, branch information, and workspace metadata.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-session (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))
(define-constant max-string-length u500)
(define-constant max-tabs u50)

;; Data Variables
(define-data-var session-counter uint u0)
(define-data-var total-states-saved uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
;; Main workspace state storage
(define-map workspace-states
  { session-id: uint }
  {
    owner: principal,
    project-name: (string-utf8 100),
    active-branch: (string-utf8 50),
    open-files: (list 10 (string-utf8 200)),
    tab-positions: (list 10 uint),
    workspace-layout: (string-utf8 100),
    timestamp: uint,
    last-modified: uint,
    is-active: bool
  }
)

;; Session metadata for quick lookups
(define-map session-metadata
  { owner: principal, index: uint }
  { session-id: uint }
)

;; User session count tracking
(define-map user-session-count
  { owner: principal }
  { count: uint }
)

;; Uncommitted changes tracker
(define-map uncommitted-changes
  { session-id: uint }
  {
    files-changed: (list 10 (string-utf8 200)),
    lines-added: uint,
    lines-removed: uint,
    has-conflicts: bool
  }
)

;; Public Functions

;; Save a new workspace state
(define-public (save-state 
    (project-name (string-utf8 100))
    (active-branch (string-utf8 50))
    (open-files (list 10 (string-utf8 200)))
    (tab-positions (list 10 uint))
    (workspace-layout (string-utf8 100)))
  (let
    (
      (new-session-id (+ (var-get session-counter) u1))
      (user tx-sender)
      (current-time stacks-block-height)
      (user-count (default-to u0 (get count (map-get? user-session-count { owner: user }))))
    )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) (err u105))
    
    ;; Create new state entry
    (map-set workspace-states
      { session-id: new-session-id }
      {
        owner: user,
        project-name: project-name,
        active-branch: active-branch,
        open-files: open-files,
        tab-positions: tab-positions,
        workspace-layout: workspace-layout,
        timestamp: current-time,
        last-modified: current-time,
        is-active: true
      }
    )
    
    ;; Update session metadata
    (map-set session-metadata
      { owner: user, index: user-count }
      { session-id: new-session-id }
    )
    
    ;; Update counters
    (map-set user-session-count
      { owner: user }
      { count: (+ user-count u1) }
    )
    
    (var-set session-counter new-session-id)
    (var-set total-states-saved (+ (var-get total-states-saved) u1))
    
    (ok new-session-id)
  )
)

;; Update an existing workspace state
(define-public (update-state
    (session-id uint)
    (open-files (list 10 (string-utf8 200)))
    (tab-positions (list 10 uint))
    (workspace-layout (string-utf8 100)))
  (let
    (
      (existing-state (unwrap! (map-get? workspace-states { session-id: session-id }) err-not-found))
      (current-time stacks-block-height)
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get owner existing-state)) err-unauthorized)
    
    ;; Update state
    (map-set workspace-states
      { session-id: session-id }
      (merge existing-state {
        open-files: open-files,
        tab-positions: tab-positions,
        workspace-layout: workspace-layout,
        last-modified: current-time
      })
    )
    
    (ok true)
  )
)

;; Save uncommitted changes information
(define-public (save-uncommitted-changes
    (session-id uint)
    (files-changed (list 10 (string-utf8 200)))
    (lines-added uint)
    (lines-removed uint)
    (has-conflicts bool))
  (let
    (
      (state (unwrap! (map-get? workspace-states { session-id: session-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get owner state)) err-unauthorized)
    
    (map-set uncommitted-changes
      { session-id: session-id }
      {
        files-changed: files-changed,
        lines-added: lines-added,
        lines-removed: lines-removed,
        has-conflicts: has-conflicts
      }
    )
    
    (ok true)
  )
)

;; Deactivate a session
(define-public (deactivate-session (session-id uint))
  (let
    (
      (state (unwrap! (map-get? workspace-states { session-id: session-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner state)) err-unauthorized)
    
    (map-set workspace-states
      { session-id: session-id }
      (merge state { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get workspace state by session ID
(define-read-only (get-state (session-id uint))
  (ok (map-get? workspace-states { session-id: session-id }))
)

;; Get uncommitted changes for a session
(define-read-only (get-uncommitted-changes (session-id uint))
  (ok (map-get? uncommitted-changes { session-id: session-id }))
)

;; Get session ID by user and index
(define-read-only (get-user-session (owner principal) (index uint))
  (ok (map-get? session-metadata { owner: owner, index: index }))
)

;; Get total number of sessions for a user
(define-read-only (get-user-session-count (owner principal))
  (ok (default-to u0 (get count (map-get? user-session-count { owner: owner }))))
)

;; Get current session counter
(define-read-only (get-session-counter)
  (ok (var-get session-counter))
)

;; Get total states saved
(define-read-only (get-total-states-saved)
  (ok (var-get total-states-saved))
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Private Functions

;; Admin function to pause contract (owner only)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin function to unpause contract (owner only)
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

