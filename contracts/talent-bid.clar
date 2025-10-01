;; TalentBid - Decentralized Talent Marketplace
;;
;; Title: TalentBid Protocol
;;
;; Summary:
;; A trustless auction platform enabling talent providers to monetize their skills
;; through competitive bidding mechanisms on the Stacks blockchain, secured by Bitcoin.
;;
;; Description:
;; TalentBid revolutionizes freelance marketplaces by leveraging Bitcoin's security
;; through Stacks Layer 2. Skilled professionals register as talent providers and 
;; create time-bound auctions for their services. Clients place competitive bids,
;; with smart contracts automatically handling escrow, fee distribution, and payment
;; settlement. The protocol enforces transparent pricing through minimum bid increments,
;; protects participants with escrow mechanisms, and maintains an immutable reputation
;; system. All transactions benefit from Bitcoin finality while enjoying fast Stacks
;; execution, creating a fair and efficient marketplace for digital talent.
;;

;; CONSTANTS

(define-constant CONTRACT-OWNER tx-sender)
(define-constant FEE-RATE u50) ;; 5% platform fee (50 basis points)
(define-constant MIN-AUCTION-DURATION u144) ;; Minimum 1 day (144 blocks ~24 hours)
(define-constant MAX-AUCTION-DURATION u4320) ;; Maximum 30 days (4320 blocks)
(define-constant MIN-PRICE u1000000) ;; Minimum 1 STX (1,000,000 microSTX)
(define-constant MAX-PRICE u1000000000000) ;; Maximum 1,000,000 STX

;; ERROR CODES

(define-constant ERR-NOT-AUTHORIZED (err u1))
(define-constant ERR-INVALID-STATE (err u2))
(define-constant ERR-NOT-FOUND (err u3))
(define-constant ERR-INVALID-DURATION (err u4))
(define-constant ERR-INSUFFICIENT-FUNDS (err u5))
(define-constant ERR-ALREADY-REGISTERED (err u6))
(define-constant ERR-INVALID-PRICE (err u7))
(define-constant ERR-AUCTION-EXPIRED (err u8))
(define-constant ERR-AUCTION-NOT-ENDED (err u9))
(define-constant ERR-SELF-BIDDING (err u10))
(define-constant ERR-INVALID-BID (err u11))
(define-constant ERR-EMPTY-TITLE (err u12))
(define-constant ERR-EMPTY-DESCRIPTION (err u13))
(define-constant ERR-EMPTY-CATEGORY (err u14))
(define-constant ERR-AUCTION-NOT-ACTIVE (err u15))

;; DATA VARIABLES

(define-data-var next-auction-id uint u1)
(define-data-var total-auctions-completed uint u0)
(define-data-var total-fees-collected uint u0)

;; DATA MAPS

(define-map talents
  principal
  {
    verified: bool,
    rating: uint,
    total-earnings: uint,
    auctions-completed: uint,
    registration-height: uint,
  }
)

(define-map auctions
  uint
  {
    talent: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    price: uint,
    end-height: uint,
    highest-bid: uint,
    highest-bidder: (optional principal),
    status: (string-ascii 10),
    category: (string-ascii 50),
    creation-height: uint,
  }
)

;; PRIVATE FUNCTIONS

(define-private (is-valid-string (str (string-ascii 500)))
  (> (len str) u0)
)

(define-private (check-auction-active (auction-id uint))
  (match (map-get? auctions auction-id)
    auction (is-eq (get status auction) "active")
    false
  )
)

;; PUBLIC FUNCTIONS

;; @desc Registers a new talent provider on the platform
;; @returns (response bool uint) Success boolean or error code
(define-public (register-talent)
  (let ((existing-talent (map-get? talents tx-sender)))
    ;; Verify talent is not already registered
    (asserts! (is-none existing-talent) ERR-ALREADY-REGISTERED)

    (ok (map-set talents tx-sender {
      verified: true,
      rating: u0,
      total-earnings: u0,
      auctions-completed: u0,
      registration-height: stacks-block-height,
    }))
  )
)

;; @desc Creates a new auction for talent services
;; @param title: Auction title (max 100 characters)
;; @param description: Detailed service description (max 500 characters)
;; @param category: Service category (max 50 characters)
;; @param price: Starting price in microSTX
;; @param blocks: Auction duration in blocks
;; @returns (response uint uint) Auction ID or error code
(define-public (create-auction
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (price uint)
    (blocks uint)
  )
  (let (
      (auction-id (var-get next-auction-id))
      (talent-data (map-get? talents tx-sender))
    )
    ;; Validate talent registration
    (asserts! (is-some talent-data) ERR-NOT-AUTHORIZED)

    ;; Validate input fields
    (asserts! (is-valid-string title) ERR-EMPTY-TITLE)
    (asserts! (is-valid-string description) ERR-EMPTY-DESCRIPTION)
    (asserts! (is-valid-string category) ERR-EMPTY-CATEGORY)

    ;; Validate duration and price ranges
    (asserts!
      (and (>= blocks MIN-AUCTION-DURATION) (<= blocks MAX-AUCTION-DURATION))
      ERR-INVALID-DURATION
    )
    (asserts! (and (>= price MIN-PRICE) (<= price MAX-PRICE)) ERR-INVALID-PRICE)

    ;; Create auction record
    (map-set auctions auction-id {
      talent: tx-sender,
      title: title,
      description: description,
      price: price,
      end-height: (+ stacks-block-height blocks),
      highest-bid: price,
      highest-bidder: none,
      status: "active",
      category: category,
      creation-height: stacks-block-height,
    })

    (var-set next-auction-id (+ auction-id u1))
    (ok auction-id)
  )
)

;; @desc Places a bid on an active auction with automatic escrow
;; @param auction-id: Target auction identifier
;; @param amount: Bid amount in microSTX
;; @returns (response bool uint) Success boolean or error code
(define-public (place-bid
    (auction-id uint)
    (amount uint)
  )
  (let (
      (auction (unwrap! (map-get? auctions auction-id) ERR-NOT-FOUND))
      (fee (/ (* amount FEE-RATE) u1000))
      (min-increment (/ (get highest-bid auction) u20)) ;; 5% minimum increment
    )
    ;; Validate auction state
    (asserts! (check-auction-active auction-id) ERR-AUCTION-NOT-ACTIVE)
    (asserts! (< stacks-block-height (get end-height auction))
      ERR-AUCTION-EXPIRED
    )
    (asserts! (not (is-eq tx-sender (get talent auction))) ERR-SELF-BIDDING)

    ;; Validate bid amount
    (asserts! (> amount (+ (get highest-bid auction) min-increment))
      ERR-INVALID-BID
    )
    (asserts! (<= amount (stx-get-balance tx-sender)) ERR-INSUFFICIENT-FUNDS)

    ;; Escrow bid amount and collect fee
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (try! (as-contract (stx-transfer? fee tx-sender CONTRACT-OWNER)))

    ;; Update fee counter
    (var-set total-fees-collected (+ (var-get total-fees-collected) fee))

    ;; Refund previous highest bidder
    (match (get highest-bidder auction)
      prev-bidder (try! (as-contract (stx-transfer? (get highest-bid auction) tx-sender prev-bidder)))
      true
    )

    ;; Update auction with new highest bid
    (ok (map-set auctions auction-id
      (merge auction {
        highest-bid: amount,
        highest-bidder: (some tx-sender),
      })
    ))
  )
)

;; @desc Completes an auction and transfers payment to talent
;; @param auction-id: Target auction identifier
;; @returns (response bool uint) Success boolean or error code
(define-public (complete-auction (auction-id uint))
  (let (
      (auction (unwrap! (map-get? auctions auction-id) ERR-NOT-FOUND))
      (talent-data (unwrap! (map-get? talents tx-sender) ERR-NOT-FOUND))
    )
    ;; Validate auction state and authorization
    (asserts! (check-auction-active auction-id) ERR-AUCTION-NOT-ACTIVE)
    (asserts! (>= stacks-block-height (get end-height auction))
      ERR-AUCTION-NOT-ENDED
    )
    (asserts! (is-eq (get talent auction) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (get highest-bidder auction)) ERR-INVALID-STATE)

    ;; Transfer escrowed payment to talent
    (try! (as-contract (stx-transfer? (get highest-bid auction) tx-sender (get talent auction))))

    ;; Update talent statistics
    (map-set talents tx-sender
      (merge talent-data {
        total-earnings: (+ (get total-earnings talent-data) (get highest-bid auction)),
        auctions-completed: (+ (get auctions-completed talent-data) u1),
      })
    )

    ;; Update global statistics
    (var-set total-auctions-completed (+ (var-get total-auctions-completed) u1))

    ;; Mark auction as completed
    (ok (map-set auctions auction-id (merge auction { status: "completed" })))
  )
)

;; READ-ONLY FUNCTIONS

;; @desc Retrieves auction details by ID
;; @param auction-id: Auction identifier
;; @returns (optional auction-data) Auction record or none
(define-read-only (get-auction (auction-id uint))
  (map-get? auctions auction-id)
)

;; @desc Retrieves talent provider information
;; @param address: Talent provider's principal address
;; @returns (optional talent-data) Talent record or none
(define-read-only (get-talent-info (address principal))
  (map-get? talents address)
)

;; @desc Retrieves platform-wide statistics
;; @returns {total-auctions: uint, total-fees: uint}
(define-read-only (get-contract-stats)
  {
    total-auctions: (var-get total-auctions-completed),
    total-fees: (var-get total-fees-collected),
  }
)

;; @desc Checks if an address is registered as talent
;; @param address: Principal address to check
;; @returns bool Registration status
(define-read-only (is-registered (address principal))
  (is-some (map-get? talents address))
)

;; @desc Checks if an auction can be completed
;; @param auction-id: Auction identifier
;; @returns bool Completion eligibility status
(define-read-only (can-complete-auction (auction-id uint))
  (match (map-get? auctions auction-id)
    auction (and
      (is-eq (get status auction) "active")
      (>= stacks-block-height (get end-height auction))
      (is-some (get highest-bidder auction))
    )
    false
  )
)
