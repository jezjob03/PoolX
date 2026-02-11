;; PoolX - Peer Investment Pools Smart Contract
;; A decentralized platform for creating and managing shared investment pools

;; ===========================================
;; CONSTANTS
;; ===========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-POOL-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-POOL-CLOSED (err u103))
(define-constant ERR-MINIMUM-NOT-MET (err u104))
(define-constant ERR-POOL-CAP-EXCEEDED (err u105))
(define-constant ERR-NO-CONTRIBUTION (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))
(define-constant ERR-POOL-NOT-ACTIVE (err u108))
(define-constant ERR-ALREADY-VOTED (err u109))
(define-constant ERR-VOTING-CLOSED (err u110))

;; Platform constants
(define-constant PLATFORM-FEE u100) ;; 1% (basis points: 100/10000)
(define-constant DEFAULT-MANAGEMENT-FEE u50) ;; 0.5% (basis points: 50/10000)
(define-constant MIN-POOL-DURATION u144) ;; Minimum 144 blocks (~24 hours)
(define-constant MAX-POOLS-PER-USER u10) ;; Maximum pools a user can create
(define-constant VOTING-PERIOD u1008) ;; 1008 blocks (~7 days)

;; Pool status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-CLOSED u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-EMERGENCY u4)

;; ===========================================
;; DATA VARIABLES
;; ===========================================

;; Contract administrator
(define-data-var contract-admin principal tx-sender)

;; Platform treasury for fees
(define-data-var platform-treasury principal tx-sender)

;; Global pool counter
(define-data-var pool-counter uint u0)

;; Emergency pause mechanism
(define-data-var contract-paused bool false)

;; Platform fee collector
(define-data-var total-platform-fees uint u0)

;; ===========================================
;; DATA MAPS
;; ===========================================

;; Pool information storage
(define-map pools 
  { pool-id: uint }
  {
    creator: principal,
    name: (string-ascii 50),
    description: (string-ascii 200),
    min-contribution: uint,
    max-pool-size: uint,
    current-size: uint,
    total-contributions: uint,
    management-fee: uint,
    status: uint,
    created-at: uint,
    profit-balance: uint,
    total-participants: uint
  }
)

;; User contributions per pool
(define-map user-pool-contributions
  { user: principal, pool-id: uint }
  {
    amount: uint,
    contributed-at: uint,
    withdrawn: bool,
    profit-claimed: uint
  }
)

;; Pool participant list for profit distribution
(define-map pool-participants
  { pool-id: uint, participant: principal }
  { active: bool, contribution-percentage: uint }
)

;; User pool creation count
(define-map user-pool-count
  { user: principal }
  { count: uint }
)

;; Pool voting mechanism
(define-map pool-votes
  { pool-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Pool voting proposals
(define-map pool-proposals
  { pool-id: uint }
  {
    proposal-type: (string-ascii 50),
    description: (string-ascii 200),
    votes-for: uint,
    votes-against: uint,
    voting-ends: uint,
    executed: bool
  }
)

;; ===========================================
;; PRIVATE FUNCTIONS
;; ===========================================

;; Check if caller is contract admin
(define-private (is-contract-admin)
  (is-eq tx-sender (var-get contract-admin))
)

;; Check if caller is pool creator
(define-private (is-pool-creator (pool-id uint))
  (match (map-get? pools { pool-id: pool-id })
    pool-data (is-eq tx-sender (get creator pool-data))
    false
  )
)

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM-FEE) u10000)
)

;; Calculate management fee
(define-private (calculate-management-fee (amount uint) (fee-rate uint))
  (/ (* amount fee-rate) u10000)
)

;; Get user contribution percentage in pool
(define-private (get-contribution-percentage (user principal) (pool-id uint))
  (match (map-get? user-pool-contributions { user: user, pool-id: pool-id })
    contribution-data
      (match (map-get? pools { pool-id: pool-id })
        pool-data
          (if (> (get total-contributions pool-data) u0)
            (/ (* (get amount contribution-data) u10000) (get total-contributions pool-data))
            u0)
        u0)
    u0
  )
)

;; Update participant percentage
(define-private (update-participant-percentage (user principal) (pool-id uint))
  (let ((percentage (get-contribution-percentage user pool-id)))
    (map-set pool-participants
      { pool-id: pool-id, participant: user }
      { active: true, contribution-percentage: percentage }
    )
    percentage
  )
)

;; Distribute profit to a participant
(define-private (distribute-profit-to-user (user principal) (pool-id uint) (total-profit uint))
  (let (
    (user-percentage (get-contribution-percentage user pool-id))
    (user-profit (/ (* total-profit user-percentage) u10000))
  )
    (if (> user-profit u0)
      (begin
        ;; Update user's claimed profit
        (match (map-get? user-pool-contributions { user: user, pool-id: pool-id })
          contribution-data
            (map-set user-pool-contributions
              { user: user, pool-id: pool-id }
              (merge contribution-data { profit-claimed: (+ (get profit-claimed contribution-data) user-profit) })
            )
          false
        )
        ;; Transfer profit to user
        (try! (as-contract (stx-transfer? user-profit tx-sender user)))
        (ok user-profit)
      )
      (ok u0)
    )
  )
)

;; ===========================================
;; READ ONLY FUNCTIONS
;; ===========================================

;; Get pool information
(define-read-only (get-pool-info (pool-id uint))
  (map-get? pools { pool-id: pool-id })
)

;; Get user contribution in specific pool
(define-read-only (get-user-contribution (user principal) (pool-id uint))
  (map-get? user-pool-contributions { user: user, pool-id: pool-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-pools: (var-get pool-counter),
    total-fees-collected: (var-get total-platform-fees),
    contract-admin: (var-get contract-admin),
    contract-paused: (var-get contract-paused)
  }
)

;; Get user's total pools created
(define-read-only (get-user-pool-count (user principal))
  (default-to u0 (get count (map-get? user-pool-count { user: user })))
)

;; Check if pool is active
(define-read-only (is-pool-active (pool-id uint))
  (match (map-get? pools { pool-id: pool-id })
    pool-data (is-eq (get status pool-data) STATUS-ACTIVE)
    false
  )
)

;; Get pool proposal
(define-read-only (get-pool-proposal (pool-id uint))
  (map-get? pool-proposals { pool-id: pool-id })
)

;; ===========================================
;; PUBLIC FUNCTIONS
;; ===========================================

;; Create a new investment pool
(define-public (create-pool (min-contribution uint) (max-pool-size uint) (pool-name (string-ascii 50)) (pool-description (string-ascii 200)))
  (let (
    (new-pool-id (+ (var-get pool-counter) u1))
    (user-pools (get-user-pool-count tx-sender))
  )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    
    ;; Check user hasn't exceeded pool creation limit
    (asserts! (< user-pools MAX-POOLS-PER-USER) ERR-NOT-AUTHORIZED)
    
    ;; Validate inputs
    (asserts! (> min-contribution u0) ERR-INVALID-AMOUNT)
    (asserts! (> max-pool-size min-contribution) ERR-INVALID-AMOUNT)
    
    ;; Create the pool
    (map-set pools
      { pool-id: new-pool-id }
      {
        creator: tx-sender,
        name: pool-name,
        description: pool-description,
        min-contribution: min-contribution,
        max-pool-size: max-pool-size,
        current-size: u0,
        total-contributions: u0,
        management-fee: DEFAULT-MANAGEMENT-FEE,
        status: STATUS-ACTIVE,
        created-at: stacks-block-height,
        profit-balance: u0,
        total-participants: u0
      }
    )
    
    ;; Update counters
    (var-set pool-counter new-pool-id)
    (map-set user-pool-count 
      { user: tx-sender }
      { count: (+ user-pools u1) }
    )
    
    (ok new-pool-id)
  )
)

;; Contribute STX to an investment pool
(define-public (contribute-to-pool (pool-id uint) (amount uint))
  (let (
    (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    (platform-fee (calculate-platform-fee amount))
    (net-contribution (- amount platform-fee))
    (existing-contribution (get amount (default-to { amount: u0, contributed-at: u0, withdrawn: false, profit-claimed: u0 }
                                                   (map-get? user-pool-contributions { user: tx-sender, pool-id: pool-id }))))
  )
    ;; Validate pool and contribution
    (asserts! (is-eq (get status pool-data) STATUS-ACTIVE) ERR-POOL-NOT-ACTIVE)
    (asserts! (>= amount (get min-contribution pool-data)) ERR-MINIMUM-NOT-MET)
    (asserts! (<= (+ (get current-size pool-data) net-contribution) (get max-pool-size pool-data)) ERR-POOL-CAP-EXCEEDED)
    
    ;; Transfer STX from user to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Transfer platform fee to treasury
    (try! (as-contract (stx-transfer? platform-fee tx-sender (var-get platform-treasury))))
    
    ;; Update pool data
    (map-set pools
      { pool-id: pool-id }
      (merge pool-data {
        current-size: (+ (get current-size pool-data) net-contribution),
        total-contributions: (+ (get total-contributions pool-data) net-contribution),
        total-participants: (if (is-eq existing-contribution u0) 
                              (+ (get total-participants pool-data) u1)
                              (get total-participants pool-data))
      })
    )
    
    ;; Update user contribution
    (map-set user-pool-contributions
      { user: tx-sender, pool-id: pool-id }
      {
        amount: (+ existing-contribution net-contribution),
        contributed-at: stacks-block-height,
        withdrawn: false,
        profit-claimed: u0
      }
    )
    
    ;; Update participant percentage
    (update-participant-percentage tx-sender pool-id)
    
    ;; Update platform fee tracker
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    (ok net-contribution)
  )
)

;; Withdraw from pool (proportional share)
(define-public (withdraw-from-pool (pool-id uint))
  (let (
    (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
    (user-contribution (unwrap! (map-get? user-pool-contributions { user: tx-sender, pool-id: pool-id }) ERR-NO-CONTRIBUTION))
    (user-percentage (get-contribution-percentage tx-sender pool-id))
    (withdrawal-amount (/ (* (get current-size pool-data) user-percentage) u10000))
  )
    ;; Check if user has contribution and hasn't withdrawn
    (asserts! (not (get withdrawn user-contribution)) ERR-NO-CONTRIBUTION)
    (asserts! (> (get amount user-contribution) u0) ERR-NO-CONTRIBUTION)
    
    ;; Transfer withdrawal amount to user
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    
    ;; Mark as withdrawn
    (map-set user-pool-contributions
      { user: tx-sender, pool-id: pool-id }
      (merge user-contribution { withdrawn: true })
    )
    
    ;; Update pool size
    (map-set pools
      { pool-id: pool-id }
      (merge pool-data {
        current-size: (- (get current-size pool-data) withdrawal-amount),
        total-participants: (- (get total-participants pool-data) u1)
      })
    )
    
    ;; Deactivate participant
    (map-set pool-participants
      { pool-id: pool-id, participant: tx-sender }
      { active: false, contribution-percentage: u0 }
    )
    
    (ok withdrawal-amount)
  )
)

;; Add profit to pool (only pool creator)
(define-public (add-profit-to-pool (pool-id uint) (profit-amount uint))
  (let (
    (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
  )
    ;; Only pool creator can add profits
    (asserts! (is-eq tx-sender (get creator pool-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status pool-data) STATUS-ACTIVE) ERR-POOL-NOT-ACTIVE)
    
    ;; Transfer profit from creator to contract
    (try! (stx-transfer? profit-amount tx-sender (as-contract tx-sender)))
    
    ;; Update pool profit balance
    (map-set pools
      { pool-id: pool-id }
      (merge pool-data {
        profit-balance: (+ (get profit-balance pool-data) profit-amount)
      })
    )
    
    (ok profit-amount)
  )
)

;; Close pool (only creator)
(define-public (close-pool (pool-id uint))
  (let (
    (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) ERR-POOL-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get creator pool-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status pool-data) STATUS-ACTIVE) ERR-POOL-NOT-ACTIVE)
    
    ;; Close the pool
    (map-set pools
      { pool-id: pool-id }
      (merge pool-data { status: STATUS-CLOSED })
    )
    
    (ok true)
  )
)

;; Emergency pause contract (admin only)
(define-public (emergency-pause)
  (begin
    (asserts! (is-contract-admin) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Resume contract (admin only)
(define-public (resume-contract)
  (begin
    (asserts! (is-contract-admin) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Update platform treasury (admin only)
(define-public (update-platform-treasury (new-treasury principal))
  (begin
    (asserts! (is-contract-admin) ERR-NOT-AUTHORIZED)
    (var-set platform-treasury new-treasury)
    (ok true)
  )
)

;; Transfer admin rights (current admin only)
(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-contract-admin) ERR-NOT-AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)
