;; ==========================================================
;; Project: Stacked Infrastructure Bonds (SIB)
;; Purpose: Tokenized DeFi bonds for funding real-world projects
;; Author: [Your Name]
;; Network: Stacks Mainnet / Testnet
;; ==========================================================

;; -----------------------------
;; Data Storage
;; -----------------------------

;; Counter for all bond series
(define-data-var bond-counter uint u0)

;; Bond metadata registry
(define-map bonds
  {bond-id: uint}
  {project-id: uint,
   issuer: principal,
   maturity: uint,
   interest-rate: uint,
   total-supply: uint,
   raised: uint,
   active: bool})

;; Each investors participation record
(define-map bond-holders
  {bond-id: uint, holder: principal}
  {amount: uint,
   redeemed: bool,
   interest: uint})

;; Tracks locked STX for each bond
(define-data-var total-locked uint u0)

;; DAO admin (for project verification)
(define-data-var admin principal tx-sender)

;; -----------------------------
;; Helper Read-only Functions
;; -----------------------------

(define-read-only (get-bond (bond-id uint))
  (map-get? bonds {bond-id: bond-id}))

(define-read-only (get-holder (bond-id uint) (holder principal))
  (map-get? bond-holders {bond-id: bond-id, holder: holder}))

(define-read-only (is-admin (who principal))
  (is-eq (var-get admin) who))

(define-read-only (bond-active? (bond-id uint))
  (let ((b (map-get? bonds {bond-id: bond-id})))
    (if (is-some b)
        (get active (unwrap-panic b))
        false)))

;; -----------------------------
;; Bond Issuance
;; -----------------------------

(define-public (issue-bond
    (project-id uint)
    (maturity uint)
    (interest-rate uint)
    (total-supply uint))
  (begin
    (asserts! (> total-supply u0) (err u100))
    (asserts! (> maturity stacks-block-height) (err u101))
    (let ((bond-id (var-get bond-counter)))
      (map-insert bonds
        {bond-id: bond-id}
        {project-id: project-id,
         issuer: tx-sender,
         maturity: maturity,
         interest-rate: interest-rate,
         total-supply: total-supply,
         raised: u0,
         active: true})
      (var-set bond-counter (+ bond-id u1))
      (ok bond-id))))

;; -----------------------------
;; Investor Purchase
;; -----------------------------

(define-public (buy-bond (bond-id uint) (amount uint))
  (let ((b (map-get? bonds {bond-id: bond-id})))
    (asserts! (is-some b) (err u200))
    (let ((bond (unwrap! b (err u201))))
      (asserts! (get active bond) (err u202))
      (asserts! (> amount u0) (err u203))
      (let ((new-raised (+ (get raised bond) amount)))
        (asserts! (<= new-raised (get total-supply bond)) (err u204))
        ;; Transfer STX to contract escrow
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        ;; Record holder
        (let ((holder-entry (map-get? bond-holders {bond-id: bond-id, holder: tx-sender})))
          (if (is-some holder-entry)
              (let ((existing (unwrap! holder-entry (err u205))))
                (map-set bond-holders
                  {bond-id: bond-id, holder: tx-sender}
                  {amount: (+ (get amount existing) amount),
                   redeemed: (get redeemed existing),
                   interest: (get interest existing)}))
              (map-insert bond-holders
                {bond-id: bond-id, holder: tx-sender}
                {amount: amount, redeemed: false, interest: u0})))
        ;; Update totals
        (map-set bonds
          {bond-id: bond-id}
          {project-id: (get project-id bond),
           issuer: (get issuer bond),
           maturity: (get maturity bond),
           interest-rate: (get interest-rate bond),
           total-supply: (get total-supply bond),
           raised: new-raised,
           active: (get active bond)})
        (var-set total-locked (+ (var-get total-locked) amount))
        (ok amount)))))

;; -----------------------------
;; Yield Distribution
;; -----------------------------

(define-public (distribute-yield (bond-id uint) (yield-amount uint))
  (let ((b (map-get? bonds {bond-id: bond-id})))
    (asserts! (is-some b) (err u300))
    (let ((bond (unwrap! b (err u301))))
      (asserts! (is-eq (get issuer bond) tx-sender) (err u302))
      (asserts! (> yield-amount u0) (err u303))
      ;; Deposit yield into contract
      (try! (stx-transfer? yield-amount tx-sender (as-contract tx-sender)))
      ;; Simplified: adds yield proportionally to all holders
      (ok "Yield deposited off-chain or DAO handles distribution for now"))))

;; -----------------------------
;; Bond Redemption (after maturity)
;; -----------------------------

(define-public (redeem-bond (bond-id uint))
  (let ((b (map-get? bonds {bond-id: bond-id})))
    (asserts! (is-some b) (err u400))
    (let ((bond (unwrap! b (err u401))))
      (asserts! (> stacks-block-height (get maturity bond)) (err u402))
      (let ((h (map-get? bond-holders {bond-id: bond-id, holder: tx-sender})))
        (asserts! (is-some h) (err u403))
        (let ((holder (unwrap! h (err u404))))
          (asserts! (not (get redeemed holder)) (err u405))
          ;; Calculate total payout = principal + interest
          (let (
                (principal (get amount holder))
                (rate (get interest-rate bond))
                (payout (+ principal (/ (* principal rate) u100)))
               )
            (try! (stx-transfer? payout (as-contract tx-sender) tx-sender))
            (map-set bond-holders
              {bond-id: bond-id, holder: tx-sender}
              {amount: principal, redeemed: true, interest: (/ (* principal rate) u100)})
            (var-set total-locked (- (var-get total-locked) principal))
            (ok payout)))))))

;; -----------------------------
;; Administrative Functions
;; -----------------------------

(define-public (close-bond (bond-id uint))
  (let ((b (map-get? bonds {bond-id: bond-id})))
    (asserts! (is-some b) (err u500))
    (let ((bond (unwrap! b (err u501))))
      (asserts! (is-eq (get issuer bond) tx-sender) (err u502))
      (map-set bonds
        {bond-id: bond-id}
        {project-id: (get project-id bond),
         issuer: (get issuer bond),
         maturity: (get maturity bond),
         interest-rate: (get interest-rate bond),
         total-supply: (get total-supply bond),
         raised: (get raised bond),
         active: false})
      (ok true))))

(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) (err u600))
    (var-set admin new-admin)
    (ok new-admin)))

;; -----------------------------
;; End of Contract
;; -----------------------------
