;; Livestock Auction Coordinator Contract
;; Manages animal auctions with health verification, sales processing, transportation, and welfare standards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-params (err u103))
(define-constant err-auction-ended (err u104))
(define-constant err-auction-active (err u105))
(define-constant err-bid-too-low (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-invalid-status (err u108))
(define-constant err-insufficient-funds (err u109))
(define-constant err-certificate-expired (err u110))
(define-constant err-welfare-violation (err u111))

;; Data Variables
(define-data-var livestock-nonce uint u0)
(define-data-var auction-nonce uint u0)
(define-data-var sale-nonce uint u0)
(define-data-var transport-nonce uint u0)
(define-data-var platform-fee-percent uint u2) ;; 2% platform fee
(define-data-var min-welfare-score uint u70) ;; Minimum welfare score of 70

;; Data Maps
(define-map livestock
  { livestock-id: uint }
  {
    owner: principal,
    animal-type: (string-ascii 50),
    breed: (string-ascii 50),
    age-months: uint,
    weight-kg: uint,
    health-status: (string-ascii 20),
    welfare-score: uint,
    certificate-id: (optional (string-ascii 50)),
    certificate-expiry: (optional uint),
    registered-at: uint
  }
)

(define-map auctions
  { auction-id: uint }
  {
    livestock-id: uint,
    seller: principal,
    reserve-price: uint,
    current-bid: uint,
    highest-bidder: (optional principal),
    start-block: uint,
    end-block: uint,
    status: (string-ascii 20),
    sale-id: (optional uint)
  }
)

(define-map bids
  { auction-id: uint, bidder: principal }
  {
    amount: uint,
    bid-block: uint,
    refunded: bool
  }
)

(define-map sales
  { sale-id: uint }
  {
    auction-id: uint,
    livestock-id: uint,
    seller: principal,
    buyer: principal,
    sale-price: uint,
    platform-fee: uint,
    escrow-held: uint,
    transport-id: (optional uint),
    status: (string-ascii 20),
    completed-at: (optional uint)
  }
)

(define-map transports
  { transport-id: uint }
  {
    sale-id: uint,
    transporter: principal,
    pickup-block: uint,
    delivery-block: (optional uint),
    estimated-duration: uint,
    actual-duration: (optional uint),
    status: (string-ascii 20),
    welfare-maintained: bool
  }
)

(define-map veterinarians
  { vet-address: principal }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    approved: bool,
    certificates-issued: uint
  }
)

(define-map transporters
  { transporter-address: principal }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    approved: bool,
    transports-completed: uint,
    average-welfare-score: uint
  }
)

(define-map welfare-violations
  { violation-id: uint }
  {
    livestock-id: uint,
    reporter: principal,
    violation-type: (string-ascii 100),
    severity: uint,
    reported-at: uint,
    resolved: bool
  }
)

(define-data-var violation-nonce uint u0)

;; Public Functions

;; Register Livestock
(define-public (register-livestock (animal-type (string-ascii 50)) (breed (string-ascii 50)) (age-months uint) (weight-kg uint))
  (let
    (
      (livestock-id (+ (var-get livestock-nonce) u1))
    )
    (asserts! (> age-months u0) err-invalid-params)
    (asserts! (> weight-kg u0) err-invalid-params)
    
    (map-set livestock
      { livestock-id: livestock-id }
      {
        owner: tx-sender,
        animal-type: animal-type,
        breed: breed,
        age-months: age-months,
        weight-kg: weight-kg,
        health-status: "pending",
        welfare-score: u80,
        certificate-id: none,
        certificate-expiry: none,
        registered-at: block-height
      }
    )
    
    (var-set livestock-nonce livestock-id)
    (ok livestock-id)
  )
)

;; Verify Health Certificate (only by approved veterinarians)
(define-public (verify-health-certificate (livestock-id uint) (certificate-id (string-ascii 50)) (validity-blocks uint))
  (let
    (
      (livestock-data (unwrap! (map-get? livestock { livestock-id: livestock-id }) err-not-found))
      (vet-data (unwrap! (map-get? veterinarians { vet-address: tx-sender }) err-unauthorized))
      (expiry-block (+ block-height validity-blocks))
    )
    (asserts! (get approved vet-data) err-unauthorized)
    (asserts! (> validity-blocks u0) err-invalid-params)
    
    (map-set livestock
      { livestock-id: livestock-id }
      (merge livestock-data {
        health-status: "verified",
        certificate-id: (some certificate-id),
        certificate-expiry: (some expiry-block)
      })
    )
    
    (map-set veterinarians
      { vet-address: tx-sender }
      (merge vet-data { certificates-issued: (+ (get certificates-issued vet-data) u1) })
    )
    
    (ok true)
  )
)

;; Create Auction
(define-public (create-auction (livestock-id uint) (reserve-price uint) (duration-blocks uint))
  (let
    (
      (livestock-data (unwrap! (map-get? livestock { livestock-id: livestock-id }) err-not-found))
      (auction-id (+ (var-get auction-nonce) u1))
      (end-block (+ block-height duration-blocks))
    )
    (asserts! (is-eq (get owner livestock-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get health-status livestock-data) "verified") err-invalid-status)
    (asserts! (>= (get welfare-score livestock-data) (var-get min-welfare-score)) err-welfare-violation)
    (asserts! (> reserve-price u0) err-invalid-params)
    (asserts! (> duration-blocks u0) err-invalid-params)
    
    ;; Check certificate hasn't expired
    (asserts! 
      (match (get certificate-expiry livestock-data)
        expiry (> expiry block-height)
        false
      )
      err-certificate-expired
    )
    
    (map-set auctions
      { auction-id: auction-id }
      {
        livestock-id: livestock-id,
        seller: tx-sender,
        reserve-price: reserve-price,
        current-bid: u0,
        highest-bidder: none,
        start-block: block-height,
        end-block: end-block,
        status: "active",
        sale-id: none
      }
    )
    
    (var-set auction-nonce auction-id)
    (ok auction-id)
  )
)

;; Place Bid
(define-public (place-bid (auction-id uint) (bid-amount uint))
  (let
    (
      (auction-data (unwrap! (map-get? auctions { auction-id: auction-id }) err-not-found))
      (livestock-data (unwrap! (map-get? livestock { livestock-id: (get livestock-id auction-data) }) err-not-found))
    )
    (asserts! (is-eq (get status auction-data) "active") err-auction-ended)
    (asserts! (<= block-height (get end-block auction-data)) err-auction-ended)
    (asserts! (not (is-eq tx-sender (get seller auction-data))) err-unauthorized)
    (asserts! (>= bid-amount (get reserve-price auction-data)) err-bid-too-low)
    (asserts! (> bid-amount (get current-bid auction-data)) err-bid-too-low)
    
    ;; Store bid
    (map-set bids
      { auction-id: auction-id, bidder: tx-sender }
      {
        amount: bid-amount,
        bid-block: block-height,
        refunded: false
      }
    )
    
    ;; Update auction
    (map-set auctions
      { auction-id: auction-id }
      (merge auction-data {
        current-bid: bid-amount,
        highest-bidder: (some tx-sender)
      })
    )
    
    (ok true)
  )
)

;; Finalize Auction (close and create sale)
(define-public (finalize-auction (auction-id uint))
  (let
    (
      (auction-data (unwrap! (map-get? auctions { auction-id: auction-id }) err-not-found))
      (sale-id (+ (var-get sale-nonce) u1))
      (platform-fee (/ (* (get current-bid auction-data) (var-get platform-fee-percent)) u100))
      (winning-bidder (unwrap! (get highest-bidder auction-data) err-not-found))
    )
    (asserts! (is-eq (get status auction-data) "active") err-invalid-status)
    (asserts! (> block-height (get end-block auction-data)) err-auction-active)
    (asserts! (> (get current-bid auction-data) u0) err-not-found)
    
    ;; Create sale record
    (map-set sales
      { sale-id: sale-id }
      {
        auction-id: auction-id,
        livestock-id: (get livestock-id auction-data),
        seller: (get seller auction-data),
        buyer: winning-bidder,
        sale-price: (get current-bid auction-data),
        platform-fee: platform-fee,
        escrow-held: (get current-bid auction-data),
        transport-id: none,
        status: "pending-payment",
        completed-at: none
      }
    )
    
    ;; Update auction status
    (map-set auctions
      { auction-id: auction-id }
      (merge auction-data {
        status: "finalized",
        sale-id: (some sale-id)
      })
    )
    
    (var-set sale-nonce sale-id)
    (ok sale-id)
  )
)

;; Schedule Transport
(define-public (schedule-transport (sale-id uint) (transporter principal) (estimated-duration uint))
  (let
    (
      (sale-data (unwrap! (map-get? sales { sale-id: sale-id }) err-not-found))
      (transporter-data (unwrap! (map-get? transporters { transporter-address: transporter }) err-not-found))
      (transport-id (+ (var-get transport-nonce) u1))
    )
    (asserts! (is-eq (get buyer sale-data) tx-sender) err-unauthorized)
    (asserts! (get approved transporter-data) err-unauthorized)
    (asserts! (is-eq (get status sale-data) "pending-payment") err-invalid-status)
    
    (map-set transports
      { transport-id: transport-id }
      {
        sale-id: sale-id,
        transporter: transporter,
        pickup-block: block-height,
        delivery-block: none,
        estimated-duration: estimated-duration,
        actual-duration: none,
        status: "scheduled",
        welfare-maintained: true
      }
    )
    
    (map-set sales
      { sale-id: sale-id }
      (merge sale-data {
        transport-id: (some transport-id),
        status: "in-transit"
      })
    )
    
    (var-set transport-nonce transport-id)
    (ok transport-id)
  )
)

;; Confirm Delivery
(define-public (confirm-delivery (transport-id uint))
  (let
    (
      (transport-data (unwrap! (map-get? transports { transport-id: transport-id }) err-not-found))
      (sale-data (unwrap! (map-get? sales { sale-id: (get sale-id transport-data) }) err-not-found))
      (actual-duration (- block-height (get pickup-block transport-data)))
    )
    (asserts! (is-eq (get buyer sale-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status transport-data) "scheduled") err-invalid-status)
    
    (map-set transports
      { transport-id: transport-id }
      (merge transport-data {
        delivery-block: (some block-height),
        actual-duration: (some actual-duration),
        status: "delivered"
      })
    )
    
    (map-set sales
      { sale-id: (get sale-id transport-data) }
      (merge sale-data {
        status: "completed",
        completed-at: (some block-height)
      })
    )
    
    ;; Transfer livestock ownership
    (let
      (
        (livestock-data (unwrap! (map-get? livestock { livestock-id: (get livestock-id sale-data) }) err-not-found))
      )
      (map-set livestock
        { livestock-id: (get livestock-id sale-data) }
        (merge livestock-data { owner: (get buyer sale-data) })
      )
    )
    
    (ok true)
  )
)

;; Report Welfare Violation
(define-public (report-welfare-violation (livestock-id uint) (violation-type (string-ascii 100)) (severity uint))
  (let
    (
      (violation-id (+ (var-get violation-nonce) u1))
      (livestock-data (unwrap! (map-get? livestock { livestock-id: livestock-id }) err-not-found))
    )
    (asserts! (<= severity u10) err-invalid-params)
    
    (map-set welfare-violations
      { violation-id: violation-id }
      {
        livestock-id: livestock-id,
        reporter: tx-sender,
        violation-type: violation-type,
        severity: severity,
        reported-at: block-height,
        resolved: false
      }
    )
    
    ;; Reduce welfare score based on severity
    (let
      (
        (score-reduction (* severity u5))
        (new-score (if (>= (get welfare-score livestock-data) score-reduction)
                      (- (get welfare-score livestock-data) score-reduction)
                      u0))
      )
      (map-set livestock
        { livestock-id: livestock-id }
        (merge livestock-data { welfare-score: new-score })
      )
    )
    
    (var-set violation-nonce violation-id)
    (ok violation-id)
  )
)

;; Admin Functions

;; Register Veterinarian
(define-public (register-veterinarian (vet-address principal) (name (string-ascii 100)) (license-number (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set veterinarians
      { vet-address: vet-address }
      {
        name: name,
        license-number: license-number,
        approved: true,
        certificates-issued: u0
      }
    )
    
    (ok true)
  )
)

;; Register Transporter
(define-public (register-transporter (transporter-address principal) (name (string-ascii 100)) (license-number (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set transporters
      { transporter-address: transporter-address }
      {
        name: name,
        license-number: license-number,
        approved: true,
        transports-completed: u0,
        average-welfare-score: u100
      }
    )
    
    (ok true)
  )
)

;; Update Platform Fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-params) ;; Max 10%
    
    (var-set platform-fee-percent new-fee)
    (ok true)
  )
)

;; Update Minimum Welfare Score
(define-public (update-min-welfare-score (new-score uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-params)
    
    (var-set min-welfare-score new-score)
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-livestock (livestock-id uint))
  (map-get? livestock { livestock-id: livestock-id })
)

(define-read-only (get-auction (auction-id uint))
  (map-get? auctions { auction-id: auction-id })
)

(define-read-only (get-bid (auction-id uint) (bidder principal))
  (map-get? bids { auction-id: auction-id, bidder: bidder })
)

(define-read-only (get-sale (sale-id uint))
  (map-get? sales { sale-id: sale-id })
)

(define-read-only (get-transport (transport-id uint))
  (map-get? transports { transport-id: transport-id })
)

(define-read-only (get-veterinarian (vet-address principal))
  (map-get? veterinarians { vet-address: vet-address })
)

(define-read-only (get-transporter (transporter-address principal))
  (map-get? transporters { transporter-address: transporter-address })
)

(define-read-only (get-welfare-violation (violation-id uint))
  (map-get? welfare-violations { violation-id: violation-id })
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percent)
)

(define-read-only (get-min-welfare-score)
  (var-get min-welfare-score)
)

(define-read-only (get-livestock-count)
  (var-get livestock-nonce)
)

(define-read-only (get-auction-count)
  (var-get auction-nonce)
)

(define-read-only (get-sale-count)
  (var-get sale-nonce)
)


;; title: livestock-auction-coordinator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

