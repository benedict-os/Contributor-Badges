;; Badge Issuance Smart Contract for Contributions
;; Tracks contributions and issues tiered badges as NFTs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-BADGE-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-CLAIMED (err u102))
(define-constant ERR-INSUFFICIENT-CONTRIBUTIONS (err u103))
(define-constant ERR-INVALID-BADGE-TYPE (err u104))
(define-constant ERR-BADGE-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-USER-NOT-FOUND (err u107))
(define-constant ERR-INVALID-TIER (err u108))
(define-constant ERR-INVALID-PRINCIPAL (err u109))
(define-constant ERR-INVALID-STRING (err u110))
(define-constant ERR-ISSUER-NOT-FOUND (err u111))

;; Badge tier thresholds
(define-constant BRONZE-THRESHOLD u10)
(define-constant SILVER-THRESHOLD u50)
(define-constant GOLD-THRESHOLD u100)
(define-constant PLATINUM-THRESHOLD u250)
(define-constant DIAMOND-THRESHOLD u500)

;; Data Variables
(define-data-var badge-id-nonce uint u0)
(define-data-var total-contributions uint u0)
(define-data-var total-badges-issued uint u0)

;; Data Maps
(define-map contributors 
    principal 
    {
        total-contributions: uint,
        last-contribution-block: uint,
        active: bool
    }
)

(define-map badges 
    uint 
    {
        owner: principal,
        badge-type: (string-ascii 20),
        tier: uint,
        issued-at-block: uint,
        contribution-count: uint,
        metadata-uri: (string-ascii 256)
    }
)

(define-map user-badges 
    {user: principal, badge-type: (string-ascii 20)} 
    {
        badge-id: uint,
        claimed: bool
    }
)

(define-map badge-types 
    (string-ascii 20) 
    {
        active: bool,
        total-issued: uint,
        min-contributions: uint
    }
)

(define-map contribution-history
    {user: principal, index: uint}
    {
        amount: uint,
        timestamp: uint,
        contribution-type: (string-ascii 50)
    }
)

(define-map user-contribution-count principal uint)

;; Authorization Map
(define-map authorized-issuers principal bool)

;; Read-Only Functions
(define-read-only (get-contributor-info (user principal))
    (ok (default-to 
        {total-contributions: u0, last-contribution-block: u0, active: false}
        (map-get? contributors user)
    ))
)

(define-read-only (get-badge-info (badge-id uint))
    (ok (map-get? badges badge-id))
)

(define-read-only (get-user-badge (user principal) (badge-type (string-ascii 20)))
    (ok (map-get? user-badges {user: user, badge-type: badge-type}))
)

(define-read-only (get-badge-type-info (badge-type (string-ascii 20)))
    (ok (map-get? badge-types badge-type))
)

(define-read-only (get-total-contributions)
    (ok (var-get total-contributions))
)

(define-read-only (get-total-badges-issued)
    (ok (var-get total-badges-issued))
)

(define-read-only (calculate-tier (contributions uint))
    (ok 
        (if (>= contributions DIAMOND-THRESHOLD)
            u5
            (if (>= contributions PLATINUM-THRESHOLD)
                u4
                (if (>= contributions GOLD-THRESHOLD)
                    u3
                    (if (>= contributions SILVER-THRESHOLD)
                        u2
                        (if (>= contributions BRONZE-THRESHOLD)
                            u1
                            u0
                        )
                    )
                )
            )
        )
    )
)

(define-read-only (is-authorized-issuer (user principal))
    (or 
        (is-eq user contract-owner)
        (default-to false (map-get? authorized-issuers user))
    )
)

(define-read-only (get-contribution-history (user principal) (index uint))
    (ok (map-get? contribution-history {user: user, index: index}))
)

(define-read-only (get-user-contribution-count (user principal))
    (ok (default-to u0 (map-get? user-contribution-count user)))
)

(define-read-only (can-claim-badge (user principal) (badge-type (string-ascii 20)))
    (let 
        (
            (contributor-data (unwrap! (map-get? contributors user) (ok false)))
            (badge-type-data (unwrap! (map-get? badge-types badge-type) (ok false)))
            (existing-badge (map-get? user-badges {user: user, badge-type: badge-type}))
        )
        (ok (and 
            (get active contributor-data)
            (get active badge-type-data)
            (>= (get total-contributions contributor-data) (get min-contributions badge-type-data))
            (is-none existing-badge)
        ))
    )
)

;; Public Functions
(define-public (initialize-badge-type (badge-type (string-ascii 20)) (min-contributions uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> min-contributions u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len badge-type) u0) ERR-INVALID-STRING)
        (asserts! (is-none (map-get? badge-types badge-type)) ERR-BADGE-ALREADY-EXISTS)
        (ok (map-set badge-types badge-type {
            active: true,
            total-issued: u0,
            min-contributions: min-contributions
        }))
    )
)

(define-public (record-contribution (user principal) (amount uint) (contribution-type (string-ascii 50)))
    (let
        (
            (current-data (default-to {total-contributions: u0, last-contribution-block: u0, active: true} 
                                     (map-get? contributors user)))
            (new-total (+ (get total-contributions current-data) amount))
            (contribution-count (default-to u0 (map-get? user-contribution-count user)))
            (validated-user user)
            (validated-type contribution-type)
        )
        (asserts! (is-authorized-issuer tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq validated-user contract-owner)) ERR-INVALID-PRINCIPAL)
        (asserts! (> (len validated-type) u0) ERR-INVALID-STRING)
        
        (map-set contributors validated-user {
            total-contributions: new-total,
            last-contribution-block: stacks-block-height,
            active: true
        })
        
        (map-set contribution-history {user: validated-user, index: contribution-count} {
            amount: amount,
            timestamp: stacks-block-height,
            contribution-type: validated-type
        })
        
        (map-set user-contribution-count validated-user (+ contribution-count u1))
        (var-set total-contributions (+ (var-get total-contributions) amount))
        
        (ok new-total)
    )
)

(define-public (issue-badge (recipient principal) (badge-type (string-ascii 20)) (metadata-uri (string-ascii 256)))
    (let
        (
            (new-badge-id (+ (var-get badge-id-nonce) u1))
            (contributor-data (unwrap! (map-get? contributors recipient) ERR-USER-NOT-FOUND))
            (badge-type-data (unwrap! (map-get? badge-types badge-type) ERR-INVALID-BADGE-TYPE))
            (calculated-tier (unwrap-panic (calculate-tier (get total-contributions contributor-data))))
            (validated-uri metadata-uri)
        )
        (asserts! (is-authorized-issuer tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (get active badge-type-data) ERR-INVALID-BADGE-TYPE)
        (asserts! (> (len validated-uri) u0) ERR-INVALID-STRING)
        (asserts! (>= (get total-contributions contributor-data) (get min-contributions badge-type-data)) 
                  ERR-INSUFFICIENT-CONTRIBUTIONS)
        (asserts! (is-none (map-get? user-badges {user: recipient, badge-type: badge-type})) 
                  ERR-ALREADY-CLAIMED)
        
        (map-set badges new-badge-id {
            owner: recipient,
            badge-type: badge-type,
            tier: calculated-tier,
            issued-at-block: stacks-block-height,
            contribution-count: (get total-contributions contributor-data),
            metadata-uri: validated-uri
        })
        
        (map-set user-badges {user: recipient, badge-type: badge-type} {
            badge-id: new-badge-id,
            claimed: true
        })
        
        (map-set badge-types badge-type (merge badge-type-data {
            total-issued: (+ (get total-issued badge-type-data) u1)
        }))
        
        (var-set badge-id-nonce new-badge-id)
        (var-set total-badges-issued (+ (var-get total-badges-issued) u1))
        
        (ok new-badge-id)
    )
)

(define-public (claim-badge (badge-type (string-ascii 20)) (metadata-uri (string-ascii 256)))
    (let
        (
            (contributor-data (unwrap! (map-get? contributors tx-sender) ERR-USER-NOT-FOUND))
            (badge-type-data (unwrap! (map-get? badge-types badge-type) ERR-INVALID-BADGE-TYPE))
        )
        (asserts! (get active badge-type-data) ERR-INVALID-BADGE-TYPE)
        (asserts! (>= (get total-contributions contributor-data) (get min-contributions badge-type-data)) 
                  ERR-INSUFFICIENT-CONTRIBUTIONS)
        (asserts! (is-none (map-get? user-badges {user: tx-sender, badge-type: badge-type})) 
                  ERR-ALREADY-CLAIMED)
        
        (issue-badge tx-sender badge-type metadata-uri)
    )
)

(define-public (add-authorized-issuer (issuer principal))
    (let
        (
            (validated-issuer issuer)
        )
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq validated-issuer contract-owner)) ERR-INVALID-PRINCIPAL)
        (ok (map-set authorized-issuers validated-issuer true))
    )
)

(define-public (remove-authorized-issuer (issuer principal))
    (let
        (
            (issuer-check (unwrap! (map-get? authorized-issuers issuer) ERR-ISSUER-NOT-FOUND))
            (validated-issuer (if (is-eq issuer-check true) issuer issuer))
        )
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-standard validated-issuer) ERR-INVALID-PRINCIPAL)
        (ok (map-delete authorized-issuers validated-issuer))
    )
)

(define-public (deactivate-badge-type (badge-type (string-ascii 20)))
    (let
        (
            (validated-badge-type badge-type)
            (badge-type-data (unwrap! (map-get? badge-types validated-badge-type) ERR-INVALID-BADGE-TYPE))
        )
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> (len validated-badge-type) u0) ERR-INVALID-STRING)
        (ok (map-set badge-types validated-badge-type (merge badge-type-data {active: false})))
    )
)

(define-public (update-badge-metadata (badge-id uint) (new-metadata-uri (string-ascii 256)))
    (let
        (
            (badge-data (unwrap! (map-get? badges badge-id) ERR-BADGE-NOT-FOUND))
            (validated-uri new-metadata-uri)
        )
        (asserts! (is-eq tx-sender (get owner badge-data)) ERR-NOT-AUTHORIZED)
        (asserts! (> (len validated-uri) u0) ERR-INVALID-STRING)
        (ok (map-set badges badge-id (merge badge-data {metadata-uri: validated-uri})))
    )
)

(define-public (deactivate-contributor (user principal))
    (let
        (
            (validated-user user)
            (contributor-data (unwrap! (map-get? contributors validated-user) ERR-USER-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq validated-user contract-owner)) ERR-INVALID-PRINCIPAL)
        (ok (map-set contributors validated-user (merge contributor-data {active: false})))
    )
)

(define-public (reactivate-contributor (user principal))
    (let
        (
            (validated-user user)
            (contributor-data (unwrap! (map-get? contributors validated-user) ERR-USER-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq validated-user contract-owner)) ERR-INVALID-PRINCIPAL)
        (ok (map-set contributors validated-user (merge contributor-data {active: true})))
    )
)