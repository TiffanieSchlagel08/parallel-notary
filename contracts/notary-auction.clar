;; title: notary-auction
;; version: 1.0.0
;; summary: Auction engine handling bids and settlements for notary services
;; description: Manages auction lifecycle, bid processing, and notarization fulfillment

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-auction-ended (err u104))
(define-constant err-auction-active (err u105))
(define-constant err-already-settled (err u106))
(define-constant err-no-bids (err u107))
(define-constant err-not-winner (err u108))
(define-constant err-already-notarized (err u109))
(define-constant err-invalid-status (err u110))

(define-constant min-auction-duration u10) ;; minimum blocks
(define-constant max-auction-duration u1440) ;; ~10 days
(define-constant min-bid-amount u500000) ;; 0.5 STX minimum
(define-constant platform-fee-percent u2) ;; 2% platform fee

;; data vars
(define-data-var auction-nonce uint u0)
(define-data-var total-auctions uint u0)
(define-data-var total-notarizations uint u0)
(define-data-var total-volume uint u0)

;; data maps
(define-map auctions
  uint
  {
    creator: principal,
    document-hash: (buff 32),
    description: (string-utf8 256),
    start-block: uint,
    end-block: uint,
    min-bid: uint,
    status: (string-ascii 20),
    winner: (optional principal),
    winning-bid: uint,
    total-bids: uint
  }
)

(define-map bids
  { auction-id: uint, bidder: principal }
  {
    amount: uint,
    delivery-time: uint,
    bid-time: uint,
    withdrawn: bool
  }
)

(define-map notarizations
  uint
  {
    notary: principal,
    document-hash: (buff 32),
    signature-hash: (buff 32),
    timestamp: uint,
    verified: bool
  }
)

(define-map notary-stats
  principal
  {
    total-completed: uint,
    total-earned: uint,
    reputation-score: uint,
    active: bool
  }
)

(define-map user-auctions principal (list 50 uint))

;; public functions

;; Create a new auction
(define-public (create-auction 
    (document-hash (buff 32))
    (description (string-utf8 256))
    (duration uint)
    (min-bid uint))
  (let
    (
      (auction-id (var-get auction-nonce))
      (caller tx-sender)
      (end-block (+ stacks-block-height duration))
    )
    (asserts! (>= duration min-auction-duration) err-invalid-status)
    (asserts! (<= duration max-auction-duration) err-invalid-status)
    (asserts! (>= min-bid min-bid-amount) err-invalid-amount)
    
    (map-set auctions auction-id {
      creator: caller,
      document-hash: document-hash,
      description: description,
      start-block: stacks-block-height,
      end-block: end-block,
      min-bid: min-bid,
      status: "active",
      winner: none,
      winning-bid: u0,
      total-bids: u0
    })
    
    ;; Track user auctions
    (map-set user-auctions caller
      (unwrap-panic (as-max-len? 
        (append (default-to (list) (map-get? user-auctions caller)) auction-id) 
        u50))
    )
    
    (var-set auction-nonce (+ auction-id u1))
    (var-set total-auctions (+ (var-get total-auctions) u1))
    (ok auction-id)
  )
)

;; Submit a bid
(define-public (submit-bid 
    (auction-id uint) 
    (amount uint)
    (delivery-time uint))
  (let
    (
      (caller tx-sender)
      (auction (unwrap! (map-get? auctions auction-id) err-not-found))
    )
    (asserts! (is-eq (get status auction) "active") err-auction-ended)
    (asserts! (<= stacks-block-height (get end-block auction)) err-auction-ended)
    (asserts! (>= amount (get min-bid auction)) err-invalid-amount)
    
    ;; Transfer bid amount to contract
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    ;; Record bid
    (map-set bids { auction-id: auction-id, bidder: caller } {
      amount: amount,
      delivery-time: delivery-time,
      bid-time: stacks-block-height,
      withdrawn: false
    })
    
    ;; Update auction bid count
    (map-set auctions auction-id (merge auction {
      total-bids: (+ (get total-bids auction) u1)
    }))
    
    (ok true)
  )
)

;; Settle auction and select winner
(define-public (settle-auction (auction-id uint) (winner principal))
  (let
    (
      (caller tx-sender)
      (auction (unwrap! (map-get? auctions auction-id) err-not-found))
      (winning-bid (unwrap! (map-get? bids { auction-id: auction-id, bidder: winner }) err-not-found))
    )
    (asserts! (is-eq caller (get creator auction)) err-unauthorized)
    (asserts! (> stacks-block-height (get end-block auction)) err-auction-active)
    (asserts! (is-eq (get status auction) "active") err-already-settled)
    (asserts! (> (get total-bids auction) u0) err-no-bids)
    
    ;; Mark auction as settled
    (map-set auctions auction-id (merge auction {
      status: "settled",
      winner: (some winner),
      winning-bid: (get amount winning-bid)
    }))
    
    (ok true)
  )
)

;; Submit notarization (winner only)
(define-public (submit-notarization 
    (auction-id uint)
    (signature-hash (buff 32)))
  (let
    (
      (caller tx-sender)
      (auction (unwrap! (map-get? auctions auction-id) err-not-found))
      (winner (unwrap! (get winner auction) err-not-found))
      (winning-bid-data (unwrap! (map-get? bids { auction-id: auction-id, bidder: winner }) err-not-found))
      (bid-amount (get amount winning-bid-data))
      (platform-fee (/ (* bid-amount platform-fee-percent) u100))
      (notary-payment (- bid-amount platform-fee))
    )
    (asserts! (is-eq caller winner) err-not-winner)
    (asserts! (is-eq (get status auction) "settled") err-invalid-status)
    
    ;; Store notarization
    (map-set notarizations auction-id {
      notary: caller,
      document-hash: (get document-hash auction),
      signature-hash: signature-hash,
      timestamp: stacks-block-height,
      verified: true
    })
    
    ;; Update auction status
    (map-set auctions auction-id (merge auction {
      status: "completed"
    }))
    
    ;; Update notary stats
    (let
      (
        (notary-data (default-to 
          { total-completed: u0, total-earned: u0, reputation-score: u100, active: true }
          (map-get? notary-stats caller)))
      )
      (map-set notary-stats caller {
        total-completed: (+ (get total-completed notary-data) u1),
        total-earned: (+ (get total-earned notary-data) notary-payment),
        reputation-score: (+ (get reputation-score notary-data) u5),
        active: true
      })
    )
    
    ;; Pay the notary
    (try! (as-contract (stx-transfer? notary-payment tx-sender caller)))
    
    (var-set total-notarizations (+ (var-get total-notarizations) u1))
    (var-set total-volume (+ (var-get total-volume) bid-amount))
    (ok notary-payment)
  )
)

;; Withdraw non-winning bid
(define-public (withdraw-bid (auction-id uint))
  (let
    (
      (caller tx-sender)
      (auction (unwrap! (map-get? auctions auction-id) err-not-found))
      (bid-data (unwrap! (map-get? bids { auction-id: auction-id, bidder: caller }) err-not-found))
      (winner (get winner auction))
    )
    (asserts! (is-eq (get status auction) "settled") err-invalid-status)
    (asserts! (not (is-eq (some caller) winner)) err-not-winner)
    (asserts! (not (get withdrawn bid-data)) err-already-settled)
    
    ;; Mark as withdrawn
    (map-set bids { auction-id: auction-id, bidder: caller }
      (merge bid-data { withdrawn: true })
    )
    
    ;; Refund bid amount
    (try! (as-contract (stx-transfer? (get amount bid-data) tx-sender caller)))
    
    (ok (get amount bid-data))
  )
)

;; Cancel auction (creator only, before any bids)
(define-public (cancel-auction (auction-id uint))
  (let
    (
      (caller tx-sender)
      (auction (unwrap! (map-get? auctions auction-id) err-not-found))
    )
    (asserts! (is-eq caller (get creator auction)) err-unauthorized)
    (asserts! (is-eq (get status auction) "active") err-invalid-status)
    (asserts! (is-eq (get total-bids auction) u0) err-invalid-status)
    
    (map-set auctions auction-id (merge auction {
      status: "cancelled"
    }))
    
    (ok true)
  )
)

;; Register as notary provider
(define-public (register-notary)
  (let
    (
      (caller tx-sender)
    )
    (map-set notary-stats caller {
      total-completed: u0,
      total-earned: u0,
      reputation-score: u100,
      active: true
    })
    (ok true)
  )
)

;; read only functions

;; Get auction details
(define-read-only (get-auction (auction-id uint))
  (map-get? auctions auction-id)
)

;; Get bid details
(define-read-only (get-bid (auction-id uint) (bidder principal))
  (map-get? bids { auction-id: auction-id, bidder: bidder })
)

;; Get notarization
(define-read-only (get-notarization (auction-id uint))
  (map-get? notarizations auction-id)
)

;; Get notary stats
(define-read-only (get-notary-stats (notary principal))
  (map-get? notary-stats notary)
)

;; Get user auctions
(define-read-only (get-user-auctions (user principal))
  (ok (default-to (list) (map-get? user-auctions user)))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-auctions: (var-get total-auctions),
    total-notarizations: (var-get total-notarizations),
    total-volume: (var-get total-volume),
    platform-fee-percent: platform-fee-percent
  })
)

;; Check if auction is active
(define-read-only (is-auction-active (auction-id uint))
  (match (map-get? auctions auction-id)
    auction (ok (and 
      (is-eq (get status auction) "active")
      (<= stacks-block-height (get end-block auction))))
    (ok false)
  )
)

;; Verify notarization exists
(define-read-only (verify-notarization (auction-id uint) (document-hash (buff 32)))
  (match (map-get? notarizations auction-id)
    notarization (ok (and
      (get verified notarization)
      (is-eq (get document-hash notarization) document-hash)))
    (ok false)
  )
)

