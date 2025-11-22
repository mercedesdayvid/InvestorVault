;; title: InvestorVault
;; version: 1.0.0
;; summary: Decentralized investor voting protocol with delegation support
;; description: This contract tokenizes shareholder rights and enables collective decision-making
;; through on-chain vote aggregation with support for vote delegation.

;; traits
;;

;; token definitions
;; SIP-010 compliant fungible token for shareholder rights
(define-fungible-token shareholder-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-shareholder (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-invalid-shares (err u106))
(define-constant err-insufficient-shares (err u107))
(define-constant err-self-delegation (err u108))
(define-constant err-delegation-loop (err u109))
(define-constant err-invalid-proposal (err u110))

;; Proposal states
(define-constant proposal-active u1)
(define-constant proposal-passed u2)
(define-constant proposal-rejected u3)
(define-constant proposal-expired u4)

;; data vars
;;
(define-data-var proposal-counter uint u0)
(define-data-var total-shares uint u0)
(define-data-var quorum-percentage uint u50) ;; 50% quorum required
(define-data-var approval-threshold uint u66) ;; 66% approval threshold

;; data maps
;;

;; Shareholder data
(define-map shareholders
    principal
    {
        shares: uint,
        delegated-to: (optional principal),
        voting-power: uint
    }
)

;; Proposal data
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        status: uint,
        total-voting-power: uint
    }
)

;; Track who voted on each proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, voting-power: uint }
)

;; Track delegation relationships
(define-map delegation-chain
    principal
    { delegate-count: uint }
)

;; public functions
;;

;; Initialize contract with initial shares distribution
(define-public (initialize (initial-shareholders (list 50 { shareholder: principal, shares: uint })))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (var-get total-shares) u0) (err u111)) ;; Can only initialize once
        (ok (fold distribute-initial-shares initial-shareholders u0))
    )
)

;; Issue new shares to a shareholder
(define-public (issue-shares (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-shares)
        (try! (ft-mint? shareholder-token amount recipient))
        (var-set total-shares (+ (var-get total-shares) amount))
        (let
            (
                (current-data (default-to
                    { shares: u0, delegated-to: none, voting-power: u0 }
                    (map-get? shareholders recipient)
                ))
            )
            (map-set shareholders recipient
                (merge current-data {
                    shares: (+ (get shares current-data) amount),
                    voting-power: (if (is-none (get delegated-to current-data))
                        (+ (get voting-power current-data) amount)
                        (get voting-power current-data)
                    )
                })
            )
        )
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (shareholder-data (unwrap! (map-get? shareholders tx-sender) err-not-shareholder))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration))
        )
        (asserts! (> (get shares shareholder-data) u0) err-not-shareholder)
        (asserts! (> duration u0) err-invalid-proposal)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-block: start-block,
                end-block: end-block,
                status: proposal-active,
                total-voting-power: (var-get total-shares)
            }
        )
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Delegate voting power to another address
(define-public (delegate-votes (delegate principal))
    (let
        (
            (delegator-data (unwrap! (map-get? shareholders tx-sender) err-not-shareholder))
            (delegate-data (unwrap! (map-get? shareholders delegate) err-not-shareholder))
        )
        (asserts! (not (is-eq tx-sender delegate)) err-self-delegation)
        (asserts! (> (get shares delegator-data) u0) err-not-shareholder)

        ;; Remove voting power from delegator
        (map-set shareholders tx-sender
            (merge delegator-data {
                delegated-to: (some delegate),
                voting-power: u0
            })
        )

        ;; Add voting power to delegate
        (map-set shareholders delegate
            (merge delegate-data {
                voting-power: (+ (get voting-power delegate-data) (get shares delegator-data))
            })
        )

        (ok true)
    )
)

;; Revoke delegation and reclaim voting power
(define-public (revoke-delegation)
    (let
        (
            (delegator-data (unwrap! (map-get? shareholders tx-sender) err-not-shareholder))
            (delegate (unwrap! (get delegated-to delegator-data) (err u112))) ;; No delegation to revoke
            (delegate-data (unwrap! (map-get? shareholders delegate) err-not-shareholder))
        )
        ;; Return voting power to delegator
        (map-set shareholders tx-sender
            (merge delegator-data {
                delegated-to: none,
                voting-power: (get shares delegator-data)
            })
        )

        ;; Remove voting power from delegate
        (map-set shareholders delegate
            (merge delegate-data {
                voting-power: (- (get voting-power delegate-data) (get shares delegator-data))
            })
        )

        (ok true)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (voter-data (unwrap! (map-get? shareholders tx-sender) err-not-shareholder))
            (voting-power (get voting-power voter-data))
        )
        ;; Verify proposal is active
        (asserts! (is-eq (get status proposal) proposal-active) err-proposal-not-active)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
        (asserts! (>= stacks-block-height (get start-block proposal)) err-proposal-not-active)

        ;; Verify voter has voting power
        (asserts! (> voting-power u0) err-not-shareholder)

        ;; Verify hasn't already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, voting-power: voting-power }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) voting-power)
                    (get votes-for proposal)
                ),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) voting-power)
                )
            })
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (votes-for (get votes-for proposal))
            (votes-against (get votes-against proposal))
            (total-votes (+ votes-for votes-against))
            (total-power (get total-voting-power proposal))
            (quorum-met (>= (* total-votes u100) (* total-power (var-get quorum-percentage))))
            (approval-met (>= (* votes-for u100) (* total-votes (var-get approval-threshold))))
        )
        ;; Verify proposal is active
        (asserts! (is-eq (get status proposal) proposal-active) err-proposal-not-active)

        ;; Verify voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) (err u113))

        ;; Determine final status
        (let
            (
                (new-status (if (and quorum-met approval-met)
                    proposal-passed
                    (if quorum-met
                        proposal-rejected
                        proposal-expired
                    )
                ))
            )
            (map-set proposals proposal-id
                (merge proposal { status: new-status })
            )
            (ok new-status)
        )
    )
)

;; Update governance parameters (owner only)
(define-public (update-quorum (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> new-quorum u0) (<= new-quorum u100)) (err u114))
        (var-set quorum-percentage new-quorum)
        (ok true)
    )
)

(define-public (update-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> new-threshold u50) (<= new-threshold u100)) (err u115))
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)

;; read only functions
;;

;; Get shareholder information
(define-read-only (get-shareholder (address principal))
    (ok (map-get? shareholders address))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get total shares
(define-read-only (get-total-shares)
    (ok (var-get total-shares))
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get governance parameters
(define-read-only (get-governance-params)
    (ok {
        quorum: (var-get quorum-percentage),
        approval-threshold: (var-get approval-threshold)
    })
)

;; Check if proposal passed
(define-read-only (is-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (is-eq (get status proposal) proposal-passed))
        (ok false)
    )
)

;; Get voting power for an address
(define-read-only (get-voting-power (address principal))
    (match (map-get? shareholders address)
        shareholder (ok (get voting-power shareholder))
        (ok u0)
    )
)

;; Calculate proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
            status: (get status proposal),
            for-percentage: (if (> (+ (get votes-for proposal) (get votes-against proposal)) u0)
                (/ (* (get votes-for proposal) u100) (+ (get votes-for proposal) (get votes-against proposal)))
                u0
            )
        })
        err-proposal-not-found
    )
)

;; private functions
;;

;; Helper function to distribute initial shares
(define-private (distribute-initial-shares (entry { shareholder: principal, shares: uint }) (acc uint))
    (let
        (
            (shareholder (get shareholder entry))
            (shares (get shares entry))
        )
        (if (> shares u0)
            (begin
                (unwrap-panic (ft-mint? shareholder-token shares shareholder))
                (map-set shareholders shareholder
                    {
                        shares: shares,
                        delegated-to: none,
                        voting-power: shares
                    }
                )
                (+ acc shares)
            )
            acc
        )
    )
)
