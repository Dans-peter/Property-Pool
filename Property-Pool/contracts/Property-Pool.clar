;; PropertyPool - Advanced Real Estate Investment Pool
;; Allows investors to pool funds and collectively delegate credit for property purchases

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-property-exists (err u103))
(define-constant err-property-not-found (err u104))
(define-constant err-already-member (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-voting-closed (err u107))
(define-constant err-already-voted (err u108))
(define-constant err-not-property-owner (err u109))
(define-constant err-property-not-funded (err u110))
(define-constant err-refund-failed (err u111))
(define-constant err-property-active (err u112))
(define-constant err-invalid-threshold (err u113))

;; Data Variables
(define-data-var total-pool-balance uint u0)
(define-data-var next-property-id uint u1)
(define-data-var minimum-contribution uint u1000000) ;; 1 STX minimum
(define-data-var voting-period uint u144) ;; ~24 hours in blocks
(define-data-var approval-threshold uint u51) ;; 51% approval needed

;; Data Maps
(define-map members 
  principal 
  {
    balance: uint,
    join-height: uint,
    reputation: uint
  }
)

(define-map properties 
  uint 
  {
    address: (string-ascii 100),
    price: uint,
    funded: uint,
    is-funded: bool,
    is-active: bool,
    owner: principal,
    created-at: uint,
    voting-ends: uint,
    votes-for: uint,
    votes-against: uint,
    approved: bool
  }
)

(define-map property-contributors 
  {property-id: uint, contributor: principal}
  uint
)

(define-map property-votes
  {property-id: uint, voter: principal}
  bool
)

(define-map property-dividends
  {property-id: uint, member: principal}
  uint
)

;; Read-only functions
(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-member-balance (member principal))
  (match (map-get? members member)
    member-data (get balance member-data)
    u0
  )
)

(define-read-only (get-pool-balance)
  (var-get total-pool-balance)
)

(define-read-only (get-property (property-id uint))
  (map-get? properties property-id)
)

(define-read-only (get-contribution (property-id uint) (contributor principal))
  (default-to u0 (map-get? property-contributors {property-id: property-id, contributor: contributor}))
)

(define-read-only (get-dividends (property-id uint) (member principal))
  (default-to u0 (map-get? property-dividends {property-id: property-id, member: member}))
)

(define-read-only (is-member (address principal))
  (is-some (map-get? members address))
)

(define-read-only (get-vote (property-id uint) (voter principal))
  (map-get? property-votes {property-id: property-id, voter: voter})
)

(define-read-only (get-ownership-percentage (property-id uint) (contributor principal))
  (match (get-property property-id)
    property-data
      (let
        (
          (contribution (get-contribution property-id contributor))
          (total-funded (get funded property-data))
        )
        (if (is-eq total-funded u0)
          u0
          (/ (* contribution u10000) total-funded)
        )
      )
    u0
  )
)

(define-read-only (get-minimum-contribution)
  (var-get minimum-contribution)
)

(define-read-only (get-voting-period)
  (var-get voting-period)
)

(define-read-only (get-approval-threshold)
  (var-get approval-threshold)
)

;; Public functions

;; Join the pool with initial deposit
(define-public (join-pool (amount uint))
  (let
    (
      (sender tx-sender)
      (current-member (map-get? members sender))
    )
    (asserts! (>= amount (var-get minimum-contribution)) err-invalid-amount)
    (asserts! (is-none current-member) err-already-member)
    
    (try! (stx-transfer? amount sender (as-contract tx-sender)))
    
    (map-set members sender {
      balance: amount,
      join-height: stacks-block-height,
      reputation: u0
    })
    (var-set total-pool-balance (+ (var-get total-pool-balance) amount))
    (ok true)
  )
)

;; Add funds to member balance
(define-public (add-funds (amount uint))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (get-member-info sender) err-not-member))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount sender (as-contract tx-sender)))
    
    (map-set members sender (merge member-data {
      balance: (+ (get balance member-data) amount)
    }))
    (var-set total-pool-balance (+ (var-get total-pool-balance) amount))
    (ok true)
  )
)

;; Propose a new property for pool investment with voting
(define-public (propose-property (address (string-ascii 100)) (price uint))
  (let
    (
      (sender tx-sender)
      (property-id (var-get next-property-id))
    )
    (asserts! (is-some (get-member-info sender)) err-not-member)
    (asserts! (> price u0) err-invalid-amount)
    
    (map-set properties property-id {
      address: address,
      price: price,
      funded: u0,
      is-funded: false,
      is-active: true,
      owner: sender,
      created-at: stacks-block-height,
      voting-ends: (+ stacks-block-height (var-get voting-period)),
      votes-for: u0,
      votes-against: u0,
      approved: false
    })
    
    (var-set next-property-id (+ property-id u1))
    (ok property-id)
  )
)

;; Vote on a property proposal
(define-public (vote-on-property (property-id uint) (vote-for bool))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (get-member-info sender) err-not-member))
      (property-data (unwrap! (get-property property-id) err-property-not-found))
      (member-balance (get balance member-data))
    )
    (asserts! (<= stacks-block-height (get voting-ends property-data)) err-voting-closed)
    (asserts! (is-none (get-vote property-id sender)) err-already-voted)
    (asserts! (get is-active property-data) err-property-active)
    
    (map-set property-votes {property-id: property-id, voter: sender} vote-for)
    
    (map-set properties property-id (merge property-data {
      votes-for: (if vote-for (+ (get votes-for property-data) member-balance) (get votes-for property-data)),
      votes-against: (if (not vote-for) (+ (get votes-against property-data) member-balance) (get votes-against property-data))
    }))
    
    (ok true)
  )
)

;; Finalize voting and approve/reject property
(define-public (finalize-voting (property-id uint))
  (let
    (
      (property-data (unwrap! (get-property property-id) err-property-not-found))
      (total-votes (+ (get votes-for property-data) (get votes-against property-data)))
      (approval-rate (if (is-eq total-votes u0) u0 (/ (* (get votes-for property-data) u100) total-votes)))
    )
    (asserts! (> stacks-block-height (get voting-ends property-data)) err-voting-closed)
    (asserts! (get is-active property-data) err-property-active)
    
    (map-set properties property-id (merge property-data {
      approved: (>= approval-rate (var-get approval-threshold))
    }))
    
    (ok (>= approval-rate (var-get approval-threshold)))
  )
)

;; Contribute to an approved property purchase
(define-public (contribute-to-property (property-id uint) (amount uint))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (get-member-info sender) err-not-member))
      (member-balance (get balance member-data))
      (property-data (unwrap! (get-property property-id) err-property-not-found))
      (current-contribution (get-contribution property-id sender))
      (new-funded (+ (get funded property-data) amount))
    )
    (asserts! (get approved property-data) err-voting-closed)
    (asserts! (>= member-balance amount) err-insufficient-balance)
    (asserts! (not (get is-funded property-data)) err-property-exists)
    (asserts! (>= amount (var-get minimum-contribution)) err-invalid-amount)
    
    ;; Update member balance
    (map-set members sender (merge member-data {
      balance: (- member-balance amount),
      reputation: (+ (get reputation member-data) u1)
    }))
    
    ;; Update property contribution
    (map-set property-contributors 
      {property-id: property-id, contributor: sender}
      (+ current-contribution amount)
    )
    
    ;; Update property funded amount
    (map-set properties property-id 
      (merge property-data {
        funded: new-funded,
        is-funded: (>= new-funded (get price property-data))
      })
    )
    
    (ok true)
  )
)

;; Distribute dividends from property rental income
(define-public (distribute-dividends (property-id uint))
  (let
    (
      (sender tx-sender)
      (property-data (unwrap! (get-property property-id) err-property-not-found))
    )
    (asserts! (is-eq sender (get owner property-data)) err-not-property-owner)
    (asserts! (get is-funded property-data) err-property-not-funded)
    
    (ok true)
  )
)

;; Claim dividends for a property
(define-public (claim-dividends (property-id uint))
  (let
    (
      (sender tx-sender)
      (dividend-amount (get-dividends property-id sender))
    )
    (asserts! (> dividend-amount u0) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? dividend-amount tx-sender sender)))
    
    (map-set property-dividends {property-id: property-id, member: sender} u0)
    (ok dividend-amount)
  )
)

;; Request refund if property not funded within voting period
(define-public (refund-contribution (property-id uint))
  (let
    (
      (sender tx-sender)
      (property-data (unwrap! (get-property property-id) err-property-not-found))
      (contribution (get-contribution property-id sender))
      (member-data (unwrap! (get-member-info sender) err-not-member))
    )
    (asserts! (> stacks-block-height (+ (get voting-ends property-data) (var-get voting-period))) err-property-active)
    (asserts! (not (get is-funded property-data)) err-property-exists)
    (asserts! (> contribution u0) err-insufficient-balance)
    
    ;; Return contribution to member balance
    (map-set members sender (merge member-data {
      balance: (+ (get balance member-data) contribution)
    }))
    
    ;; Clear contribution
    (map-delete property-contributors {property-id: property-id, contributor: sender})
    
    ;; Update property funded amount
    (map-set properties property-id 
      (merge property-data {
        funded: (- (get funded property-data) contribution)
      })
    )
    
    (ok contribution)
  )
)

;; Cancel property proposal (owner only, before funding completes)
(define-public (cancel-property (property-id uint))
  (let
    (
      (sender tx-sender)
      (property-data (unwrap! (get-property property-id) err-property-not-found))
    )
    (asserts! (is-eq sender (get owner property-data)) err-not-property-owner)
    (asserts! (not (get is-funded property-data)) err-property-exists)
    
    (map-set properties property-id (merge property-data {
      is-active: false
    }))
    
    (ok true)
  )
)

;; Withdraw unused funds
(define-public (withdraw (amount uint))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (get-member-info sender) err-not-member))
      (member-balance (get balance member-data))
    )
    (asserts! (>= member-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? amount tx-sender sender)))
    
    (map-set members sender (merge member-data {
      balance: (- member-balance amount)
    }))
    (var-set total-pool-balance (- (var-get total-pool-balance) amount))
    (ok true)
  )
)

;; Admin: Update minimum contribution
(define-public (set-minimum-contribution (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-minimum u0) err-invalid-amount)
    (var-set minimum-contribution new-minimum)
    (ok true)
  )
)

;; Admin: Update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-amount)
    (var-set voting-period new-period)
    (ok true)
  )
)

;; Admin: Update approval threshold
(define-public (set-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> new-threshold u0) (<= new-threshold u100)) err-invalid-threshold)
    (var-set approval-threshold new-threshold)
    (ok true)
  )
)