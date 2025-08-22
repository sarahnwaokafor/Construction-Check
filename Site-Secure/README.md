# Decentralized Construction Compliance Smart Contract

A comprehensive Clarity smart contract for managing construction project compliance, inspections, and violations on the Stacks blockchain.

## Overview

This smart contract provides a decentralized platform for tracking construction projects, managing qualified inspectors, conducting compliance inspections, and handling violations. It ensures transparency and accountability in the construction compliance process through blockchain technology.

## Features

### Core Functionality
- **Project Registration**: Register and manage construction projects with detailed metadata
- **Inspector Registry**: Qualified inspectors can register with stake requirements
- **Inspection Management**: Conduct and record compliance inspections
- **Violation Tracking**: Report and manage construction violations
- **Authorization System**: Granular access control for project management

### Key Components
- **Project Lifecycle Management**: Track projects from pending to completion
- **Inspector Qualification System**: Stake-based inspector verification
- **Compliance Scoring**: Automated calculation of project compliance scores
- **Violation Severity Classification**: Four-tier severity system for violations
- **Authorization Framework**: Multi-user project management capabilities

## Data Structures

### Project Status
- `STATUS_PENDING (0)`: Project registered but not yet active
- `STATUS_ACTIVE (1)`: Project actively under construction
- `STATUS_COMPLETED (2)`: Project construction completed
- `STATUS_SUSPENDED (3)`: Project temporarily suspended
- `STATUS_CANCELLED (4)`: Project permanently cancelled

### Compliance Status
- `COMPLIANCE_PENDING (0)`: Awaiting compliance review
- `COMPLIANCE_APPROVED (1)`: Project meets compliance requirements
- `COMPLIANCE_REJECTED (2)`: Project fails compliance requirements
- `COMPLIANCE_UNDER_REVIEW (3)`: Compliance status being evaluated

### Violation Severity
- `1`: Low severity violation
- `2`: Medium severity violation
- `3`: High severity violation
- `4`: Critical severity violation

## Key Functions

### Project Management
- `register-project`: Register a new construction project
- `update-project-status`: Update project status (owner/authorized users only)
- `add-project-authorization`: Grant project management rights to additional users
- `remove-project-authorization`: Revoke project management rights

### Inspector Operations
- `register-inspector`: Register as a qualified inspector with stake
- `conduct-inspection`: Perform and record project inspections
- `report-violation`: Report compliance violations

### Violation Management
- `resolve-violation`: Mark violations as resolved (project managers only)

### Administrative Functions
- `deactivate-inspector`: Deactivate inspector and return stake (contract owner only)
- `update-min-inspector-stake`: Modify minimum stake requirements (contract owner only)

## Read-Only Functions

### Data Retrieval
- `get-project`: Retrieve project details by ID
- `get-inspector`: Get inspector information
- `get-inspection`: Fetch inspection details
- `get-violation`: Retrieve violation information
- `get-project-counter`: Current project count
- `get-inspection-counter`: Current inspection count
- `get-violation-counter`: Current violation count

### Validation and Scoring
- `can-manage-project`: Check user project management permissions
- `is-qualified-inspector`: Verify inspector qualification status
- `calculate-compliance-score`: Calculate project compliance percentage

## Stake Requirements

### Inspector Registration
- Minimum stake: 1,000,000 microSTX (1 STX)
- Stake is held in the contract during active inspector status
- Stake is returned upon deactivation

### Qualification Criteria
- Active inspector status
- Minimum stake amount maintained
- Valid license and specialization information

## Error Codes

- `ERR_UNAUTHORIZED (100)`: Insufficient permissions
- `ERR_PROJECT_NOT_FOUND (101)`: Project does not exist
- `ERR_INSPECTOR_NOT_FOUND (102)`: Inspector not registered
- `ERR_INVALID_STATUS (103)`: Invalid status value
- `ERR_ALREADY_EXISTS (104)`: Resource already exists
- `ERR_INVALID_INPUT (105)`: Invalid input parameters
- `ERR_INSUFFICIENT_STAKE (106)`: Insufficient stake amount
- `ERR_PROJECT_NOT_ACTIVE (107)`: Project not in active status
- `ERR_VIOLATION_NOT_FOUND (108)`: Violation does not exist

## Usage Examples

### Registering a Project
```clarity
(contract-call? .construction-compliance register-project 
  "Downtown Office Complex"
  "25-story office building with retail space"
  "123 Main Street, Downtown"
  u1000) ;; estimated completion block height
```

### Registering as Inspector
```clarity
(contract-call? .construction-compliance register-inspector
  "John Smith"
  "LIC-12345"
  "Structural Engineering")
```

### Conducting an Inspection
```clarity
(contract-call? .construction-compliance conduct-inspection
  u1 ;; project-id
  "Foundation Inspection"
  u1 ;; result: pass
  "Foundation meets all structural requirements"
  0x1234567890abcdef1234567890abcdef12345678) ;; verification hash
```

### Reporting a Violation
```clarity
(contract-call? .construction-compliance report-violation
  u1 ;; project-id
  "Safety Violation"
  u3 ;; severity: high
  "Missing safety barriers on third floor")
```

## Security Features

### Access Control
- Project owners have full control over their projects
- Granular authorization system for multi-user management
- Contract owner administrative privileges
- Inspector qualification verification

### Data Validation
- Input sanitization and length validation
- Status transition validation
- Existence checks for all referenced entities
- Stake amount verification

### Stake-Based Security
- Inspector stake requirements prevent malicious behavior
- Automatic stake return upon proper deactivation
- Minimum stake enforcement for inspector qualification

## Compliance Scoring

The contract automatically calculates compliance scores based on inspection results:
- Score = (Passed Inspections / Total Inspections) × 100
- Includes both full passes and conditional passes
- Updates automatically with each inspection
- Provides transparency in project compliance status

## Best Practices

### For Project Owners
- Regularly update project status to reflect current state
- Add authorized users for collaborative project management
- Address violations promptly to maintain compliance
- Monitor inspection results and compliance scores

### For Inspectors
- Maintain minimum stake requirements at all times
- Provide detailed inspection notes for transparency
- Use appropriate severity levels when reporting violations
- Include verification hashes for inspection authenticity

### For Contract Integration
- Always check return values for error handling
- Validate user permissions before calling management functions
- Monitor compliance scores for automated decision making
- Implement proper error handling for all contract calls

This smart contract provides a robust foundation for decentralized construction compliance management with built-in security, transparency, and accountability features.