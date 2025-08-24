;; Web3Auction: Advanced Decentralized Auction Platform for Digital Assets
;; This contract implements a sophisticated auction system where:
;; 1. Users can create auctions for their digital assets with flexible parameters
;; 2. Bidders can place competitive bids on active auctions
;; 3. Auction winners can claim their assets when auctions conclude
;; 4. Auction creators receive payment with transparent fee structure

(define-constant contract-owner tx-sender)

;; Error codes
(define-constant err-unauthorized (err u100))
(define-constant err-auction-exists (err u101))
(define-constant err-auction-not-found (err u102))
(define-constant err-auction-ended (err u103))
(define-constant err-auction-not-ended (err u104))
(define-constant err-bid-too-low (err u105))
(define-constant err-not-highest-bidder (err u106))
(define-constant err-not-auction-creator (err u107))
(define-constant err-asset-already-claimed (err u108))
(define-constant err-invalid-auction-duration (err u109))
(define-constant err-invalid-starting-price (err u110))
(define-constant err-not-contract-owner (err u111))
(define-constant err-auction-not-active (err u112))

;; Data structures
(define-map auction-registry
  { auction-id: uint }
  {
    creator: principal,
    asset-name: (string-ascii 64),
    asset-description: (string-ascii 256),
    asset-uri: (string-ascii 256),
    start-block: uint,
    end-block: uint,
    starting-price: uint,
    highest-bid: uint,
    highest-bidder: (optional principal),
    is-active: bool,
    is-claimed: bool
  }
)

(define-map bid-registry
  { auction-id: uint, bidder: principal }
  { amount: uint, block-height: uint }
)

;; Counter for auction IDs
(define-data-var auction-id-counter uint u1)

;; Platform fee percentage (5% = 500 basis points)
(define-data-var platform-fee-basis-points uint u500)

;; Read-only functions

;; Get auction details
(define-read-only (get-auction-details (auction-id uint))
  (map-get? auction-registry { auction-id: auction-id })
)

;; Get bid details
(define-read-only (get-bid-details (auction-id uint) (bidder principal))
  (map-get? bid-registry { auction-id: auction-id, bidder: bidder })
)

;; Check if an auction exists
(define-read-only (auction-exists (auction-id uint))
  (is-some (get-auction-details auction-id))
)

;; Check if an auction is active
(define-read-only (is-auction-active (auction-id uint))
  (match (get-auction-details auction-id)
    auction (and 
              (get is-active auction)
              (< block-height (get end-block auction))
            )
    false
  )
)

;; Check if an auction has ended
(define-read-only (has-auction-ended (auction-id uint))
  (match (get-auction-details auction-id)
    auction (>= block-height (get end-block auction))
    false
  )
)

;; Get current auction ID
(define-read-only (get-current-auction-id)
  (var-get auction-id-counter)
)

;; Get platform fee percentage
(define-read-only (get-platform-fee-basis-points)
  (var-get platform-fee-basis-points)
)

;; Calculate platform fee amount
(define-read-only (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-basis-points)) u10000)
)

;; Helper functions

;; Calculate seller proceeds after platform fee
(define-private (calculate-seller-proceeds (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Public functions

;; Create a new auction
(define-public (create-auction 
                (asset-name (string-ascii 64))
                (asset-description (string-ascii 256))
                (asset-uri (string-ascii 256))
                (duration uint)
                (starting-price uint))
  (let ((auction-id (var-get auction-id-counter))
        (start-block block-height)
        (end-block (+ block-height duration)))
    (begin
      ;; Validate inputs
      (asserts! (> duration u0) err-invalid-auction-duration)
      (asserts! (> starting-price u0) err-invalid-starting-price)
      
      ;; Create auction
      (map-set auction-registry
        { auction-id: auction-id }
        {
          creator: tx-sender,
          asset-name: asset-name,
          asset-description: asset-description,
          asset-uri: asset-uri,
          start-block: start-block,
          end-block: end-block,
          starting-price: starting-price,
          highest-bid: u0,
          highest-bidder: none,
          is-active: true,
          is-claimed: false
        }
      )
      
      ;; Increment auction ID
      (var-set auction-id-counter (+ auction-id u1))
      
      (ok auction-id)
    )
  )
)

;; Place a bid on an auction
(define-public (place-bid (auction-id uint) (bid-amount uint))
  (let ((auction (unwrap! (get-auction-details auction-id) err-auction-not-found)))
    (begin
      ;; Check auction is active
      (asserts! (get is-active auction) err-auction-not-active)
      (asserts! (< block-height (get end-block auction)) err-auction-ended)
      
      ;; Check bid amount
      (asserts! (if (is-some (get highest-bidder auction))
                   (> bid-amount (get highest-bid auction))
                   (>= bid-amount (get starting-price auction)))
               err-bid-too-low)
      
      ;; Record the bid
      (map-set bid-registry
        { auction-id: auction-id, bidder: tx-sender }
        { amount: bid-amount, block-height: block-height }
      )
      
      ;; Update auction with new highest bid
      (map-set auction-registry
        { auction-id: auction-id }
        (merge auction {
          highest-bid: bid-amount,
          highest-bidder: (some tx-sender)
        })
      )
      
      (ok true)
    )
  )
)

;; End an auction early (only by creator)
(define-public (end-auction-early (auction-id uint))
  (let ((auction (unwrap! (get-auction-details auction-id) err-auction-not-found)))
    (begin
      ;; Check sender is auction creator
      (asserts! (is-eq tx-sender (get creator auction)) err-not-auction-creator)
      
      ;; Check auction is active
      (asserts! (get is-active auction) err-auction-not-active)
      (asserts! (< block-height (get end-block auction)) err-auction-ended)
      
      ;; Update auction to mark as inactive but not claimed
      (map-set auction-registry
        { auction-id: auction-id }
        (merge auction {
          is-active: false,
          end-block: block-height
        })
      )
      
      (ok true)
    )
  )
)

;; Cancel auction (only by creator and only if no bids)
(define-public (cancel-auction (auction-id uint))
  (let ((auction (unwrap! (get-auction-details auction-id) err-auction-not-found)))
    (begin
      ;; Check sender is auction creator
      (asserts! (is-eq tx-sender (get creator auction)) err-not-auction-creator)
      
      ;; Check auction is active
      (asserts! (get is-active auction) err-auction-not-active)
      
      ;; Check no bids have been placed
      (asserts! (is-eq (get highest-bid auction) u0) err-bid-too-low)
      
      ;; Update auction to mark as inactive
      (map-set auction-registry
        { auction-id: auction-id }
        (merge auction { is-active: false })
      )
      
      (ok true)
    )
  )
)

;; Admin functions

;; Update platform fee (only by contract owner)
(define-public (update-platform-fee (new-fee-basis-points uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-contract-owner)
    (asserts! (<= new-fee-basis-points u1000) err-unauthorized)  ;; Max 10%
    (ok (var-set platform-fee-basis-points new-fee-basis-points))
  )
)