;; SpaceExplorer
;; A cosmic discovery and stellar achievement smart contract with nebula-based rewards

(define-non-fungible-token stellar-achievement uint)
(define-non-fungible-token nebula-shard uint)

(define-map cosmic-expeditions 
    { expedition-id: uint } 
    { 
        mission-name: (string-ascii 50),
        launch-time: uint,
        max-explorers: uint,
        current-explorers: uint,
        stardust-reward: uint,
        galaxy-sectors: (list 10 (string-ascii 20))
    }
)

(define-map explorer-achievements 
    { explorer: principal } 
    { achievements: (list 100 uint) }
)

(define-map explorer-stardust
    { explorer: principal }
    { 
        total-stardust: uint,
        consumed-stardust: uint,
        sector-resonance: (list 10 uint)
    }
)

(define-map expedition-explorers
    { expedition-id: uint }
    { explorers: (list 1000 principal) }
)

(define-map sector-amplifiers
    { sector-name: (string-ascii 20) }
    { amplifier-power: uint }
)

(define-data-var achievement-counter uint u0)
(define-data-var expedition-counter uint u0)

;; Error constants
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-EXPEDITION-FULL (err u101))
(define-constant ERR-ALREADY-ENLISTED (err u102))
(define-constant ERR-INSUFFICIENT-STARDUST (err u103))
(define-constant ERR-STARDUST-ALLOCATION-FAILED (err u104))
(define-constant ERR-INVALID-EXPEDITION-PARAMS (err u105))
(define-constant ERR-SECTOR-NOT-EXISTS (err u106))
(define-constant ERR-INVALID-SECTOR-NAME (err u107))

;; Validation Constants
(define-constant MAX-MISSION-NAME-LENGTH u50)
(define-constant MAX-EXPLORERS u1000)
(define-constant MAX-STARDUST-REWARD u10000)
(define-constant MAX-GALAXY-SECTORS u10)
(define-constant MAX-AMPLIFIER-POWER u5)
(define-constant MAX-SECTOR-NAME-LENGTH u20)

;; Administrative Functions

(define-public (configure-sector-amplifier 
    (sector-name (string-ascii 20)) 
    (power uint))
    (begin
        ;; Validate sector-name
        (asserts! 
            (and 
                (> (len sector-name) u0)
                (<= (len sector-name) MAX-SECTOR-NAME-LENGTH))
            ERR-INVALID-SECTOR-NAME)

        ;; Validate power
        (asserts! 
            (and 
                (> power u0)
                (<= power MAX-AMPLIFIER-POWER))
            ERR-INVALID-EXPEDITION-PARAMS)

        (try! (validate-mission-commander))
        (map-set sector-amplifiers 
            { sector-name: sector-name }
            { amplifier-power: power })
        (ok sector-name)))

(define-public (launch-cosmic-expedition 
    (mission-name (string-ascii 50)) 
    (launch-time uint) 
    (max-explorers uint) 
    (stardust-reward uint)
    (galaxy-sectors (list 10 (string-ascii 20))))
    ;; Input validation
    (begin
        ;; Validate mission name length
        (asserts! 
            (and 
                (> (len mission-name) u0)
                (<= (len mission-name) MAX-MISSION-NAME-LENGTH))
            ERR-INVALID-EXPEDITION-PARAMS)

        ;; Validate galaxy sectors
        (asserts! 
            (<= (len galaxy-sectors) MAX-GALAXY-SECTORS) 
            ERR-INVALID-EXPEDITION-PARAMS)

        ;; Validate launch time (ensure it's a future date)
        (asserts! (> launch-time block-height) ERR-INVALID-EXPEDITION-PARAMS)

        ;; Validate max explorers
        (asserts! 
            (and 
                (> max-explorers u0)
                (<= max-explorers MAX-EXPLORERS))
            ERR-INVALID-EXPEDITION-PARAMS)

        ;; Validate stardust reward
        (asserts! 
            (and 
                (> stardust-reward u0)
                (<= stardust-reward MAX-STARDUST-REWARD))
            ERR-INVALID-EXPEDITION-PARAMS)

        ;; Proceed with expedition creation
        (let ((expedition-id (+ (var-get expedition-counter) u1)))
            (try! (validate-mission-commander))
            (map-set cosmic-expeditions 
                { expedition-id: expedition-id }
                {
                    mission-name: mission-name,
                    launch-time: launch-time,
                    max-explorers: max-explorers,
                    current-explorers: u0,
                    stardust-reward: stardust-reward,
                    galaxy-sectors: galaxy-sectors
                })
            (var-set expedition-counter expedition-id)
            (ok expedition-id))))

(define-public (join-expedition (expedition-id uint))
    (let ((expedition (unwrap! (map-get? cosmic-expeditions { expedition-id: expedition-id }) (err u404)))
          (current-count (get current-explorers expedition))
          (max-count (get max-explorers expedition)))
        
        ;; Check if expedition is full
        (asserts! (< current-count max-count) ERR-EXPEDITION-FULL)
        
        ;; Check if explorer has already joined
        (asserts! (has-not-enlisted tx-sender expedition-id) ERR-ALREADY-ENLISTED)
        
        ;; Mint achievement and calculate sector stardust
        (let ((achievement-id (+ (var-get achievement-counter) u1))
              (stardust-result (calculate-sector-stardust 
                  tx-sender 
                  (get stardust-reward expedition) 
                  (get galaxy-sectors expedition))))
            
            ;; Ensure stardust was allocated successfully
            (unwrap! stardust-result ERR-STARDUST-ALLOCATION-FAILED)
            
            ;; Update achievement counter
            (var-set achievement-counter achievement-id)
            
            ;; Mint NFT achievement
            (try! (nft-mint? stellar-achievement achievement-id tx-sender))
            
            ;; Update explorer achievements
            (map-set explorer-achievements
                { explorer: tx-sender }
                { achievements: (append-achievement (default-to (list) (get achievements (map-get? explorer-achievements { explorer: tx-sender }))) achievement-id) })
            
            ;; Update expedition explorers
            (map-set cosmic-expeditions 
                { expedition-id: expedition-id }
                (merge expedition { current-explorers: (+ current-count u1) }))
            
            (ok achievement-id))))

(define-public (harness-stardust (points uint))
    (let ((explorer-info (unwrap! (map-get? explorer-stardust { explorer: tx-sender }) (err u404)))
          (available-stardust (- (get total-stardust explorer-info) (get consumed-stardust explorer-info))))
        
        ;; Check if explorer has enough stardust
        (asserts! (>= available-stardust points) ERR-INSUFFICIENT-STARDUST)
        
        ;; Update consumed stardust
        (map-set explorer-stardust
            { explorer: tx-sender }
            { 
                total-stardust: (get total-stardust explorer-info),
                consumed-stardust: (+ (get consumed-stardust explorer-info) points),
                sector-resonance: (get sector-resonance explorer-info)
            })
        
        (ok points)))

;; Helper Functions

(define-private (validate-mission-commander)
    (ok (asserts! (is-eq tx-sender contract-caller) ERR-ACCESS-DENIED)))

(define-private (has-not-enlisted (explorer principal) (expedition-id uint))
    (is-none (index-of 
        (default-to (list) 
            (get explorers (map-get? expedition-explorers { expedition-id: expedition-id })))
        explorer)))

(define-private (append-achievement (achievements (list 100 uint)) (achievement-id uint))
    (unwrap! (as-max-len? (append achievements achievement-id) u100) achievements))

(define-private (calculate-sector-stardust 
    (explorer principal) 
    (base-stardust uint)
    (expedition-sectors (list 10 (string-ascii 20))))
    (let ((current-stardust (default-to 
            { 
                total-stardust: u0, 
                consumed-stardust: u0, 
                sector-resonance: (list) 
            } 
            (map-get? explorer-stardust { explorer: explorer })))
          (sector-bonus (calculate-sector-bonus expedition-sectors)))
        
        (map-set explorer-stardust
            { explorer: explorer }
            {
                total-stardust: (+ 
                    (get total-stardust current-stardust) 
                    (* base-stardust (+ u1 sector-bonus))),
                consumed-stardust: (get consumed-stardust current-stardust),
                sector-resonance: (append-resonance 
                    (get sector-resonance current-stardust) 
                    sector-bonus)
            })
        (ok base-stardust)))

(define-private (calculate-sector-bonus (sectors (list 10 (string-ascii 20))))
    (fold 
        + 
        (map get-sector-boost sectors)
        u0))

(define-private (get-sector-boost (sector-name (string-ascii 20)))
    (default-to u0 
        (get amplifier-power 
            (map-get? sector-amplifiers { sector-name: sector-name }))))

(define-private (append-resonance 
    (resonances (list 10 uint)) 
    (boost uint))
    (unwrap! 
        (as-max-len? 
            (if (is-none (index-of resonances boost))
                (append resonances boost)
                resonances) 
            u10) 
        resonances))

;; Read-Only Functions

(define-read-only (get-explorer-achievements (explorer principal))
    (map-get? explorer-achievements { explorer: explorer }))

(define-read-only (get-explorer-stardust (explorer principal))
    (map-get? explorer-stardust { explorer: explorer }))

(define-read-only (get-expedition-details (expedition-id uint))
    (map-get? cosmic-expeditions { expedition-id: expedition-id }))

(define-read-only (get-sector-amplifier (sector-name (string-ascii 20)))
    (map-get? sector-amplifiers { sector-name: sector-name }))