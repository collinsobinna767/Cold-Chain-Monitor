# Temperature-Controlled Supply Chain Management Contract

## Overview

This Clarity smart contract provides blockchain-based monitoring and compliance verification for temperature-sensitive cargo transport. It is designed for pharmaceuticals, vaccines, biologics, and perishable foods that require strict temperature control throughout the supply chain.

The contract maintains immutable audit trails and provides automated violation detection to ensure cargo integrity and regulatory compliance.

## Key Features

- Immutable temperature monitoring records
- Real-time violation detection and alerting
- Certified sensor device registry
- Multi-party authorization system
- Comprehensive audit trail
- Compliance rate calculation
- Shipment lifecycle management

## Core Functionality

### Shipment Management

**Initialize Cargo Shipment**
```clarity
(initialize-cargo-shipment recipient carrier cargo-type min-temp max-temp)
```
Creates a new temperature-controlled shipment with defined temperature thresholds. Returns a unique shipment identifier.

**Modify Shipment Status**
```clarity
(modify-shipment-status shipment-id new-status)
```
Updates the shipment lifecycle status. Only authorized parties (originator, recipient, or carrier) can modify status.

### Temperature Monitoring

**Record Environmental Data**
```clarity
(record-environmental-data shipment-id temperature humidity device-id location)
```
Records temperature and humidity readings from certified monitoring devices. Automatically detects threshold violations and updates shipment status.

**Register Monitoring Device**
```clarity
(register-monitoring-device device-id operator-address)
```
Registers and certifies a temperature monitoring device. Only the contract administrator can register devices.

### Data Retrieval

**Fetch Shipment Details**
```clarity
(fetch-shipment-details shipment-id)
```
Returns complete shipment metadata including parties, thresholds, status, and violation count.

**Fetch Environmental Measurement**
```clarity
(fetch-environmental-measurement shipment-id measurement-index)
```
Retrieves a specific temperature reading by shipment and measurement index.

**Check Violation History**
```clarity
(check-violation-history shipment-id)
```
Returns whether a shipment has experienced any temperature violations.

**Calculate Compliance Rate**
```clarity
(calculate-compliance-rate shipment-id)
```
Calculates the percentage of measurements within acceptable temperature thresholds.

## Temperature Specifications

- Minimum Allowed Temperature: -80.00°C (-8000 in contract units)
- Maximum Allowed Temperature: 60.00°C (6000 in contract units)
- Temperature values are stored with two decimal places precision (multiplied by 100)

## Shipment Status Codes

- 0: Created - Shipment initialized but not yet in transit
- 1: In Transit - Shipment is being transported
- 2: Delivered - Shipment successfully completed
- 3: Compromised - Temperature violation detected

## Access Control

### Administrator Functions
- Register monitoring devices
- Revoke device certifications

### Shipment Parties (Originator, Recipient, Carrier)
- Modify shipment status
- View shipment details

### Device Operators
- Record environmental measurements (with certified devices only)

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (100): Caller lacks required permissions
- ERR-SHIPMENT-NOT-FOUND (101): Shipment ID does not exist
- ERR-INVALID-TEMPERATURE (102): Temperature outside allowed range
- ERR-SHIPMENT-ALREADY-EXISTS (103): Duplicate shipment ID
- ERR-TEMPERATURE-VIOLATION (104): Temperature threshold exceeded
- ERR-INVALID-TIMESTAMP (105): Invalid timestamp value
- ERR-SHIPMENT-COMPLETED (106): Cannot modify completed shipment
- ERR-INVALID-THRESHOLD (107): Invalid temperature threshold configuration
- ERR-SENSOR-NOT-AUTHORIZED (108): Device not certified or revoked
- ERR-INVALID-STATUS (109): Invalid status code
- ERR-INVALID-INPUT (110): General input validation failure
- ERR-INVALID-SENSOR-ID (111): Invalid device identifier format
- ERR-INVALID-PRINCIPAL (112): Invalid blockchain address
- ERR-INVALID-STRING (113): Invalid string format or length

## Data Structures

### Cargo Shipments
Stores shipment metadata including parties, temperature thresholds, status, and violation counts.

### Environmental Measurements
Records temperature, humidity, timestamp, device ID, location, and violation flags for each reading.

### Certified Monitoring Devices
Maintains registry of authorized temperature sensors with certification status and calibration history.

### Compliance Event Registry
Immutable audit trail of significant events (shipment creation, violations, status changes).

## Usage Example

### 1. Register a Monitoring Device
```clarity
(register-monitoring-device "SENSOR-001" 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 2. Initialize a Shipment
```clarity
(initialize-cargo-shipment 
  'ST1RECIPIENT-ADDRESS
  'ST1CARRIER-ADDRESS
  "COVID-19 Vaccines"
  -800    ;; -8.00°C minimum
  -200)   ;; -2.00°C maximum
```

### 3. Record Temperature Reading
```clarity
(record-environmental-data
  u1              ;; shipment-id
  -500            ;; -5.00°C
  u65             ;; 65% humidity
  "SENSOR-001"
  "Lat: 40.7128, Lon: -74.0060")
```

### 4. Check Compliance
```clarity
(calculate-compliance-rate u1)  ;; Returns percentage
(check-violation-history u1)     ;; Returns true/false
```

## Compliance and Audit Trail

All significant events are automatically recorded in the compliance event registry:
- Shipment creation
- Temperature violations
- Status changes

Events include timestamp, shipment association, and supplementary information for regulatory reporting.

## Limitations

- Temperature readings require certified monitoring devices
- String conversion functions support limited numeric ranges (0-9)
- Completed or delivered shipments cannot be modified
- Maximum shipment ID: 4,294,967,295
- Device IDs limited to 32 characters
- Location strings limited to 100 characters

## Security Considerations

- Only the contract administrator can register or revoke device certifications
- Shipment status can only be modified by authorized parties
- All temperature data is immutable once recorded
- Invalid principals are rejected to prevent accidental burns

## Integration Requirements

- Temperature monitoring devices must be registered before use
- All temperature values must be provided in hundredths of degrees Celsius
- Humidity values must be provided as whole percentages (0-100)
- Geographic coordinates should be provided as formatted strings