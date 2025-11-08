(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-COMPANY-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-INVALID-TAX-RATE (err u105))
(define-constant ERR-REPORT-ALREADY-EXISTS (err u106))
(define-constant ERR-REPORT-NOT-FOUND (err u107))
(define-constant ERR-PAYMENT-FAILED (err u108))
(define-constant ERR-PAUSED (err u109))
(define-constant ERR-INSUFFICIENT-CREDITS (err u110))
(define-constant ERR-INVALID-CREDIT-AMOUNT (err u111))
(define-constant ERR-CREDIT-TRANSFER-FAILED (err u112))

(define-data-var contract-owner principal tx-sender)
(define-data-var carbon-tax-rate uint u50)
(define-data-var total-tax-collected uint u0)
(define-data-var next-company-id uint u1)
(define-data-var reporting-deadline uint u52560)
(define-data-var paused bool false)

(define-map companies
    { company-id: uint }
    {
        owner: principal,
        name: (string-ascii 64),
        industry: (string-ascii 32),
        registered-block: uint,
        is-active: bool,
        total-emissions: uint,
        total-tax-paid: uint,
    }
)

(define-map company-principals
    { owner: principal }
    { company-id: uint }
)

(define-map emission-reports
    {
        company-id: uint,
        reporting-period: uint,
    }
    {
        emissions-amount: uint,
        reported-block: uint,
        verified: bool,
        tax-calculated: uint,
        tax-paid: bool,
        reporter: principal,
    }
)

(define-map tax-payments
    {
        company-id: uint,
        payment-id: uint,
    }
    {
        amount: uint,
        block-height: uint,
        emissions-period: uint,
        payer: principal,
    }
)

(define-map carbon-credits
    { company-id: uint }
    { balance: uint }
)

(define-map credit-transfers
    { transfer-id: uint }
    {
        from-company: uint,
        to-company: uint,
        amount: uint,
        block-height: uint,
    }
)

(define-data-var next-transfer-id uint u1)

(define-data-var next-payment-id uint u1)
(define-data-var total-credits-issued uint u0)
(define-data-var emission-benchmark uint u1000)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-carbon-tax-rate)
    (var-get carbon-tax-rate)
)

(define-read-only (get-total-tax-collected)
    (var-get total-tax-collected)
)

(define-read-only (get-reporting-deadline)
    (var-get reporting-deadline)
)

(define-read-only (get-paused)
    (var-get paused)
)

(define-read-only (get-company-info (company-id uint))
    (map-get? companies { company-id: company-id })
)

(define-read-only (get-company-by-principal (owner principal))
    (match (map-get? company-principals { owner: owner })
        company-data (get-company-info (get company-id company-data))
        none
    )
)

(define-read-only (get-emission-report
        (company-id uint)
        (reporting-period uint)
    )
    (map-get? emission-reports {
        company-id: company-id,
        reporting-period: reporting-period,
    })
)

(define-read-only (calculate-carbon-tax (emissions-amount uint))
    (* emissions-amount (var-get carbon-tax-rate))
)

(define-read-only (is-reporting-overdue
        (company-id uint)
        (current-period uint)
    )
    (match (get-emission-report company-id current-period)
        report
        false (>
            (- stacks-block-height
                (* current-period (var-get reporting-deadline))
            )
            (var-get reporting-deadline)
        )
    )
)

(define-read-only (get-carbon-credits (company-id uint))
    (default-to { balance: u0 }
        (map-get? carbon-credits { company-id: company-id })
    )
)

(define-read-only (get-emission-benchmark)
    (var-get emission-benchmark)
)

(define-read-only (get-total-credits-issued)
    (var-get total-credits-issued)
)

(define-read-only (calculate-credit-reward (emissions-amount uint))
    (let ((benchmark (var-get emission-benchmark)))
        (if (< emissions-amount benchmark)
            (/ (- benchmark emissions-amount) u10)
            u0
        )
    )
)

(define-public (register-company
        (name (string-ascii 64))
        (industry (string-ascii 32))
    )
    (let (
            (company-id (var-get next-company-id))
            (caller tx-sender)
        )
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (is-none (map-get? company-principals { owner: caller }))
            ERR-ALREADY-REGISTERED
        )
        (map-set companies { company-id: company-id } {
            owner: caller,
            name: name,
            industry: industry,
            registered-block: stacks-block-height,
            is-active: true,
            total-emissions: u0,
            total-tax-paid: u0,
        })
        (map-set company-principals { owner: caller } { company-id: company-id })
        (var-set next-company-id (+ company-id u1))
        (ok company-id)
    )
)

(define-public (report-emissions
        (emissions-amount uint)
        (reporting-period uint)
    )
    (let (
            (caller tx-sender)
            (company-data (unwrap! (map-get? company-principals { owner: caller })
                ERR-COMPANY-NOT-FOUND
            ))
            (company-id (get company-id company-data))
            (tax-amount (calculate-carbon-tax emissions-amount))
        )
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (> emissions-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none (get-emission-report company-id reporting-period))
            ERR-REPORT-ALREADY-EXISTS
        )
        (map-set emission-reports {
            company-id: company-id,
            reporting-period: reporting-period,
        } {
            emissions-amount: emissions-amount,
            reported-block: stacks-block-height,
            verified: false,
            tax-calculated: tax-amount,
            tax-paid: false,
            reporter: caller,
        })
        (match (map-get? companies { company-id: company-id })
            company-info (map-set companies { company-id: company-id }
                (merge company-info { total-emissions: (+ (get total-emissions company-info) emissions-amount) })
            )
            false
        )
        (let (
                (credit-reward (calculate-credit-reward emissions-amount))
                (current-credits (get balance (get-carbon-credits company-id)))
            )
            (if (> credit-reward u0)
                (begin
                    (map-set carbon-credits { company-id: company-id } { balance: (+ current-credits credit-reward) })
                    (var-set total-credits-issued
                        (+ (var-get total-credits-issued) credit-reward)
                    )
                )
                false
            )
        )
        (ok tax-amount)
    )
)

(define-public (verify-emission-report
        (company-id uint)
        (reporting-period uint)
    )
    (let ((caller tx-sender))
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (is-eq caller (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (match (get-emission-report company-id reporting-period)
            report (begin
                (map-set emission-reports {
                    company-id: company-id,
                    reporting-period: reporting-period,
                }
                    (merge report { verified: true })
                )
                (ok true)
            )
            ERR-REPORT-NOT-FOUND
        )
    )
)

(define-public (pay-carbon-tax
        (company-id uint)
        (reporting-period uint)
    )
    (let (
            (caller tx-sender)
            (report (unwrap! (get-emission-report company-id reporting-period)
                ERR-REPORT-NOT-FOUND
            ))
            (tax-amount (get tax-calculated report))
            (payment-id (var-get next-payment-id))
        )
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (get verified report) ERR-NOT-AUTHORIZED)
        (asserts! (not (get tax-paid report)) ERR-INVALID-AMOUNT)
        (asserts! (> tax-amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? tax-amount caller (var-get contract-owner)))
        (map-set emission-reports {
            company-id: company-id,
            reporting-period: reporting-period,
        }
            (merge report { tax-paid: true })
        )
        (map-set tax-payments {
            company-id: company-id,
            payment-id: payment-id,
        } {
            amount: tax-amount,
            block-height: stacks-block-height,
            emissions-period: reporting-period,
            payer: caller,
        })
        (match (map-get? companies { company-id: company-id })
            company-info (map-set companies { company-id: company-id }
                (merge company-info { total-tax-paid: (+ (get total-tax-paid company-info) tax-amount) })
            )
            false
        )
        (var-set total-tax-collected (+ (var-get total-tax-collected) tax-amount))
        (var-set next-payment-id (+ payment-id u1))
        (ok payment-id)
    )
)

(define-public (pay-carbon-tax-with-credits
        (company-id uint)
        (reporting-period uint)
        (credits-to-use uint)
    )
    (let (
            (caller tx-sender)
            (report (unwrap! (get-emission-report company-id reporting-period)
                ERR-REPORT-NOT-FOUND
            ))
            (tax-amount (get tax-calculated report))
            (credit-balance (get balance (get-carbon-credits company-id)))
            (credit-value (* credits-to-use (var-get carbon-tax-rate)))
            (remaining-payment (if (>= credit-value tax-amount)
                u0
                (- tax-amount credit-value)
            ))
            (payment-id (var-get next-payment-id))
        )
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (get verified report) ERR-NOT-AUTHORIZED)
        (asserts! (not (get tax-paid report)) ERR-INVALID-AMOUNT)
        (asserts! (> tax-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= credit-balance credits-to-use) ERR-INSUFFICIENT-CREDITS)
        (asserts! (> credits-to-use u0) ERR-INVALID-CREDIT-AMOUNT)
        (if (> remaining-payment u0)
            (try! (stx-transfer? remaining-payment caller (var-get contract-owner)))
            true
        )
        (map-set carbon-credits { company-id: company-id } { balance: (- credit-balance credits-to-use) })
        (map-set emission-reports {
            company-id: company-id,
            reporting-period: reporting-period,
        }
            (merge report { tax-paid: true })
        )
        (map-set tax-payments {
            company-id: company-id,
            payment-id: payment-id,
        } {
            amount: tax-amount,
            block-height: stacks-block-height,
            emissions-period: reporting-period,
            payer: caller,
        })
        (match (map-get? companies { company-id: company-id })
            company-info (map-set companies { company-id: company-id }
                (merge company-info { total-tax-paid: (+ (get total-tax-paid company-info) tax-amount) })
            )
            false
        )
        (var-set total-tax-collected (+ (var-get total-tax-collected) tax-amount))
        (var-set next-payment-id (+ payment-id u1))
        (ok payment-id)
    )
)

(define-public (transfer-carbon-credits
        (to-company-id uint)
        (amount uint)
    )
    (let (
            (caller tx-sender)
            (from-company-data (unwrap! (map-get? company-principals { owner: caller })
                ERR-COMPANY-NOT-FOUND
            ))
            (from-company-id (get company-id from-company-data))
            (from-balance (get balance (get-carbon-credits from-company-id)))
            (to-balance (get balance (get-carbon-credits to-company-id)))
            (transfer-id (var-get next-transfer-id))
        )
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (> amount u0) ERR-INVALID-CREDIT-AMOUNT)
        (asserts! (>= from-balance amount) ERR-INSUFFICIENT-CREDITS)
        (asserts! (is-some (map-get? companies { company-id: to-company-id }))
            ERR-COMPANY-NOT-FOUND
        )
        (map-set carbon-credits { company-id: from-company-id } { balance: (- from-balance amount) })
        (map-set carbon-credits { company-id: to-company-id } { balance: (+ to-balance amount) })
        (map-set credit-transfers { transfer-id: transfer-id } {
            from-company: from-company-id,
            to-company: to-company-id,
            amount: amount,
            block-height: stacks-block-height,
        })
        (var-set next-transfer-id (+ transfer-id u1))
        (ok transfer-id)
    )
)

(define-public (set-emission-benchmark (new-benchmark uint))
    (begin
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-benchmark u0) ERR-INVALID-AMOUNT)
        (var-set emission-benchmark new-benchmark)
        (ok new-benchmark)
    )
)

(define-public (set-carbon-tax-rate (new-rate uint))
    (begin
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-rate u0) ERR-INVALID-TAX-RATE)
        (asserts! (<= new-rate u1000) ERR-INVALID-TAX-RATE)
        (var-set carbon-tax-rate new-rate)
        (ok new-rate)
    )
)

(define-public (set-reporting-deadline (new-deadline uint))
    (begin
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-deadline u0) ERR-INVALID-AMOUNT)
        (var-set reporting-deadline new-deadline)
        (ok new-deadline)
    )
)

(define-public (deactivate-company (company-id uint))
    (begin
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (match (map-get? companies { company-id: company-id })
            company-info (begin
                (map-set companies { company-id: company-id }
                    (merge company-info { is-active: false })
                )
                (ok true)
            )
            ERR-COMPANY-NOT-FOUND
        )
    )
)

(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (not (var-get paused)) ERR-PAUSED)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok new-owner)
    )
)

(define-public (set-paused (value bool))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set paused value)
        (ok value)
    )
)
