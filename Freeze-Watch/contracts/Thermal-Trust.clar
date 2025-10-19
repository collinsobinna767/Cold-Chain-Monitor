;; Temperature-Controlled Supply Chain Management Contract
;; Provides blockchain-based monitoring and compliance verification for temperature-sensitive 
;; cargo transport including pharmaceuticals, vaccines, biologics, and perishable foods.
;; Maintains immutable audit trails and automated violation detection.

;; Error codes for exception handling
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-SHIPMENT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-TEMPERATURE (err u102))
(define-constant ERR-SHIPMENT-ALREADY-EXISTS (err u103))
(define-constant ERR-TEMPERATURE-VIOLATION (err u104))
(define-constant ERR-INVALID-TIMESTAMP (err u105))
(define-constant ERR-SHIPMENT-COMPLETED (err u106))
(define-constant ERR-INVALID-THRESHOLD (err u107))
(define-constant ERR-SENSOR-NOT-AUTHORIZED (err u108))
(define-constant ERR-INVALID-STATUS (err u109))
(define-constant ERR-INVALID-INPUT (err u110))
(define-constant ERR-INVALID-SENSOR-ID (err u111))
(define-constant ERR-INVALID-PRINCIPAL (err u112))
(define-constant ERR-INVALID-STRING (err u113))

;; Temperature range boundaries in Celsius multiplied by 100 for decimal precision
(define-constant minimum-allowed-temperature -8000)
(define-constant maximum-allowed-temperature 6000)
(define-constant maximum-timestamp-value u4294967295)
(define-constant maximum-humidity-percentage u100)
(define-constant maximum-shipment-identifier u4294967295)

;; Administrative principal with elevated privileges
(define-constant contract-administrator tx-sender)

;; Shipment lifecycle state identifiers
(define-constant shipment-status-created u0)
(define-constant shipment-status-in-transit u1)
(define-constant shipment-status-delivered u2)
(define-constant shipment-status-compromised u3)

;; Core shipment data repository containing transport metadata and compliance parameters
(define-map cargo-shipments
  { shipment-identifier: uint }
  {
    originating-party: principal,
    destination-party: principal,
    transport-provider: principal,
    cargo-description: (string-ascii 50),
    minimum-temperature-threshold: int,
    maximum-temperature-threshold: int,
    initialization-timestamp: uint,
    current-shipment-status: uint,
    total-violation-incidents: uint,
    most-recent-update: uint
  }
)

;; Comprehensive temperature monitoring data with environmental context
(define-map environmental-measurements
  { shipment-identifier: uint, measurement-identifier: uint }
  {
    recorded-temperature: int,
    recorded-humidity: uint,
    measurement-timestamp: uint,
    monitoring-device-id: (string-ascii 32),
    geographic-coordinates: (string-ascii 100),
    threshold-violation-flag: bool
  }
)

;; Sequential measurement tracking per shipment
(define-map measurement-sequence-counters
  { shipment-identifier: uint }
  { total-measurements: uint }
)

;; Registry of certified temperature monitoring devices
(define-map certified-monitoring-devices
  { monitoring-device-id: (string-ascii 32) }
  {
    device-operator: principal,
    certification-status: bool,
    most-recent-calibration: uint
  }
)

;; Auto-incrementing shipment identifier generator
(define-data-var subsequent-shipment-identifier uint u1)

;; Comprehensive audit trail for compliance reporting
(define-map compliance-event-registry
  { event-identifier: uint }
  {
    event-classification: (string-ascii 20),
    associated-shipment: uint,
    event-timestamp: uint,
    supplementary-information: (string-ascii 200)
  }
)

(define-data-var subsequent-event-identifier uint u1)

;; Validates monitoring device identifier format and length constraints
(define-private (validate-device-identifier (device-id (string-ascii 32)))
  (and 
    (> (len device-id) u0)
    (<= (len device-id) u32)
  )
)

;; Ensures cargo description meets format requirements
(define-private (validate-cargo-description (description (string-ascii 50)))
  (and 
    (> (len description) u0)
    (<= (len description) u50)
  )
)

;; Verifies geographic location string validity
(define-private (validate-location-string (coordinates (string-ascii 100)))
  (and 
    (> (len coordinates) u0)
    (<= (len coordinates) u100)
  )
)

;; Prevents use of invalid or zero principals
(define-private (validate-principal-address (participant-address principal))
  (not (is-eq participant-address 'ST000000000000000000002AMW42H))
)

;; Confirms shipment identifier within acceptable range
(define-private (validate-shipment-identifier (identifier uint))
  (and 
    (> identifier u0)
    (<= identifier maximum-shipment-identifier)
  )
)

;; Checks humidity reading is within physical limits
(define-private (validate-humidity-reading (humidity-value uint))
  (<= humidity-value maximum-humidity-percentage)
)

;; Registers new temperature monitoring device with certification credentials
(define-public (register-monitoring-device (device-id (string-ascii 32)) (operator-address principal))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-device-identifier device-id) ERR-INVALID-SENSOR-ID)
    (asserts! (validate-principal-address operator-address) ERR-INVALID-PRINCIPAL)
    (map-set certified-monitoring-devices
      { monitoring-device-id: device-id }
      {
        device-operator: operator-address,
        certification-status: true,
        most-recent-calibration: block-height
      }
    )
    (ok true)
  )
)

;; Initializes new temperature-controlled shipment with compliance parameters
(define-public (initialize-cargo-shipment 
  (recipient-address principal) 
  (carrier-address principal) 
  (cargo-type (string-ascii 50))
  (lower-temperature-limit int)
  (upper-temperature-limit int))
  (let ((new-shipment-id (var-get subsequent-shipment-identifier)))
    (asserts! (validate-principal-address recipient-address) ERR-INVALID-PRINCIPAL)
    (asserts! (validate-principal-address carrier-address) ERR-INVALID-PRINCIPAL)
    (asserts! (validate-cargo-description cargo-type) ERR-INVALID-STRING)
    (asserts! (and (>= lower-temperature-limit minimum-allowed-temperature) 
                   (<= upper-temperature-limit maximum-allowed-temperature)) ERR-INVALID-THRESHOLD)
    (asserts! (< lower-temperature-limit upper-temperature-limit) ERR-INVALID-THRESHOLD)
    (asserts! (is-none (map-get? cargo-shipments { shipment-identifier: new-shipment-id })) 
              ERR-SHIPMENT-ALREADY-EXISTS)
    (map-set cargo-shipments
      { shipment-identifier: new-shipment-id }
      {
        originating-party: tx-sender,
        destination-party: recipient-address,
        transport-provider: carrier-address,
        cargo-description: cargo-type,
        minimum-temperature-threshold: lower-temperature-limit,
        maximum-temperature-threshold: upper-temperature-limit,
        initialization-timestamp: block-height,
        current-shipment-status: shipment-status-created,
        total-violation-incidents: u0,
        most-recent-update: block-height
      }
    )
    (map-set measurement-sequence-counters
      { shipment-identifier: new-shipment-id }
      { total-measurements: u0 }
    )
    (var-set subsequent-shipment-identifier (+ new-shipment-id u1))
    (unwrap! (record-compliance-event "SHIPMENT_CREATED" new-shipment-id "New shipment initialized") 
             ERR-UNAUTHORIZED-ACCESS)
    (ok new-shipment-id)
  )
)

;; Records environmental measurement from certified monitoring device
(define-public (record-environmental-data 
  (target-shipment-id uint)
  (temperature-reading int)
  (humidity-reading uint)
  (device-identifier (string-ascii 32))
  (location-data (string-ascii 100)))
  (let (
    (shipment-details (unwrap! (map-get? cargo-shipments { shipment-identifier: target-shipment-id }) 
                               ERR-SHIPMENT-NOT-FOUND))
    (device-info (unwrap! (map-get? certified-monitoring-devices { monitoring-device-id: device-identifier }) 
                          ERR-SENSOR-NOT-AUTHORIZED))
    (measurement-tracker (default-to { total-measurements: u0 } 
                                     (map-get? measurement-sequence-counters { shipment-identifier: target-shipment-id })))
    (current-measurement-id (get total-measurements measurement-tracker))
    (is-threshold-violation (or (< temperature-reading (get minimum-temperature-threshold shipment-details)) 
                                (> temperature-reading (get maximum-temperature-threshold shipment-details))))
  )
    (asserts! (validate-shipment-identifier target-shipment-id) ERR-INVALID-INPUT)
    (asserts! (validate-humidity-reading humidity-reading) ERR-INVALID-INPUT)
    (asserts! (validate-device-identifier device-identifier) ERR-INVALID-SENSOR-ID)
    (asserts! (validate-location-string location-data) ERR-INVALID-STRING)
    (asserts! (get certification-status device-info) ERR-SENSOR-NOT-AUTHORIZED)
    (asserts! (and (>= temperature-reading minimum-allowed-temperature) 
                   (<= temperature-reading maximum-allowed-temperature)) ERR-INVALID-TEMPERATURE)
    (asserts! (< (get current-shipment-status shipment-details) shipment-status-delivered) 
              ERR-SHIPMENT-COMPLETED)
    (map-set environmental-measurements
      { shipment-identifier: target-shipment-id, measurement-identifier: current-measurement-id }
      {
        recorded-temperature: temperature-reading,
        recorded-humidity: humidity-reading,
        measurement-timestamp: block-height,
        monitoring-device-id: device-identifier,
        geographic-coordinates: location-data,
        threshold-violation-flag: is-threshold-violation
      }
    )
    (map-set measurement-sequence-counters
      { shipment-identifier: target-shipment-id }
      { total-measurements: (+ current-measurement-id u1) }
    )
    (map-set cargo-shipments
      { shipment-identifier: target-shipment-id }
      (merge shipment-details {
        most-recent-update: block-height,
        total-violation-incidents: (if is-threshold-violation 
          (+ (get total-violation-incidents shipment-details) u1)
          (get total-violation-incidents shipment-details)
        ),
        current-shipment-status: (if is-threshold-violation 
                                    shipment-status-compromised 
                                    (get current-shipment-status shipment-details))
      })
    )
    (if is-threshold-violation
      (begin
        (unwrap! (record-compliance-event "TEMP_VIOLATION" target-shipment-id 
          (concat "Temp: " (convert-int-to-string temperature-reading))) ERR-UNAUTHORIZED-ACCESS)
        (ok current-measurement-id)
      )
      (ok current-measurement-id)
    )
  )
)

;; Modifies shipment lifecycle status with authorization verification
(define-public (modify-shipment-status (target-shipment-id uint) (updated-status uint))
  (let ((shipment-details (unwrap! (map-get? cargo-shipments { shipment-identifier: target-shipment-id }) 
                                   ERR-SHIPMENT-NOT-FOUND)))
    (asserts! (validate-shipment-identifier target-shipment-id) ERR-INVALID-INPUT)
    (asserts! (or 
      (is-eq tx-sender (get originating-party shipment-details))
      (is-eq tx-sender (get destination-party shipment-details))
      (is-eq tx-sender (get transport-provider shipment-details))
    ) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= updated-status shipment-status-compromised) ERR-INVALID-STATUS)
    (map-set cargo-shipments
      { shipment-identifier: target-shipment-id }
      (merge shipment-details { 
        current-shipment-status: updated-status,
        most-recent-update: block-height
      })
    )
    (unwrap! (record-compliance-event "STATUS_UPDATE" target-shipment-id 
      (concat "New status: " (convert-uint-to-ascii updated-status))) ERR-UNAUTHORIZED-ACCESS)
    (ok true)
  )
)

;; Retrieves complete shipment metadata and current state
(define-read-only (fetch-shipment-details (target-shipment-id uint))
  (map-get? cargo-shipments { shipment-identifier: target-shipment-id })
)

;; Accesses specific environmental measurement by indices
(define-read-only (fetch-environmental-measurement (target-shipment-id uint) (measurement-index uint))
  (map-get? environmental-measurements { shipment-identifier: target-shipment-id, measurement-identifier: measurement-index })
)

;; Determines if shipment experienced any threshold violations
(define-read-only (check-violation-history (target-shipment-id uint))
  (match (map-get? cargo-shipments { shipment-identifier: target-shipment-id })
    shipment-data (ok (> (get total-violation-incidents shipment-data) u0))
    ERR-SHIPMENT-NOT-FOUND
  )
)

;; Returns total number of recorded measurements for shipment
(define-read-only (fetch-measurement-count (target-shipment-id uint))
  (match (map-get? measurement-sequence-counters { shipment-identifier: target-shipment-id })
    counter-data (ok (get total-measurements counter-data))
    (ok u0)
  )
)

;; Verifies monitoring device certification status
(define-read-only (verify-device-certification (device-identifier (string-ascii 32)))
  (match (map-get? certified-monitoring-devices { monitoring-device-id: device-identifier })
    device-data (ok (get certification-status device-data))
    (ok false)
  )
)

;; Calculates percentage of measurements within acceptable thresholds
(define-read-only (calculate-compliance-rate (target-shipment-id uint))
  (let (
    (shipment-data (unwrap! (map-get? cargo-shipments { shipment-identifier: target-shipment-id }) 
                            ERR-SHIPMENT-NOT-FOUND))
    (measurement-count (unwrap-panic (fetch-measurement-count target-shipment-id)))
    (violation-count (get total-violation-incidents shipment-data))
  )
    (if (is-eq measurement-count u0)
      (ok u100)
      (ok (/ (* (- measurement-count violation-count) u100) measurement-count))
    )
  )
)

;; Persists significant events to immutable audit trail
(define-private (record-compliance-event (event-type (string-ascii 20)) (related-shipment uint) (event-data (string-ascii 200)))
  (let ((new-event-id (var-get subsequent-event-identifier)))
    (map-set compliance-event-registry
      { event-identifier: new-event-id }
      {
        event-classification: event-type,
        associated-shipment: related-shipment,
        event-timestamp: block-height,
        supplementary-information: event-data
      }
    )
    (var-set subsequent-event-identifier (+ new-event-id u1))
    (ok new-event-id)
  )
)

;; Transforms unsigned integer to ASCII representation for logging
(define-read-only (convert-uint-to-ascii (numeric-value uint))
  (if (is-eq numeric-value u0) "0"
    (if (is-eq numeric-value u1) "1"
      (if (is-eq numeric-value u2) "2"
        (if (is-eq numeric-value u3) "3"
          (if (is-eq numeric-value u4) "4"
            (if (is-eq numeric-value u5) "5"
              (if (is-eq numeric-value u6) "6"
                (if (is-eq numeric-value u7) "7"
                  (if (is-eq numeric-value u8) "8"
                    (if (is-eq numeric-value u9) "9"
                      "N"
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Converts signed integer to string representation including negative values
(define-read-only (convert-int-to-string (numeric-value int))
  (if (>= numeric-value 0)
    (convert-uint-to-ascii (to-uint numeric-value))
    (concat "-" (convert-uint-to-ascii (to-uint (* numeric-value -1))))
  )
)

;; Disables compromised monitoring device certification
(define-public (revoke-device-certification (device-identifier (string-ascii 32)))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-device-identifier device-identifier) ERR-INVALID-SENSOR-ID)
    (match (map-get? certified-monitoring-devices { monitoring-device-id: device-identifier })
      device-data (begin
        (map-set certified-monitoring-devices
          { monitoring-device-id: device-identifier }
          (merge device-data { certification-status: false })
        )
        (ok true)
      )
      ERR-SENSOR-NOT-AUTHORIZED
    )
  )
)

;; Retrieves historical event record for audit review
(define-read-only (fetch-compliance-event (event-index uint))
  (map-get? compliance-event-registry { event-identifier: event-index })
)