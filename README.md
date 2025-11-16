
A blockchain-based system for recording and verifying witness sightings of missing persons. This smart contract provides an immutable, transparent ledger for law enforcement, families, and verified witnesses to collaborate in missing person investigations.

## Overview

The Missing Person Trail Recorder creates a decentralized database of verified witness reports that can help piece together the movements and whereabouts of missing individuals. Each sighting is timestamped, geotagged, and linked to verified witnesses, creating an auditable trail that aids investigation efforts.

## Core Features

### Missing Person Case Management
- Register new missing person cases with detailed information
- Track case status (active, resolved, closed)
- Store physical descriptions, last known locations, and timestamps
- Link cases to authorized family contacts and investigators

### Verified Witness Sightings
- Submit detailed sighting reports with location and time data
- Include witness contact information for follow-up
- Add physical descriptions and circumstantial details
- Track verification status of each sighting

### Witness Verification System
- Multi-tiered verification levels (unverified, preliminary, confirmed, law-enforcement)
- Credibility scoring based on verification history
- Track witness participation and accuracy over time

### Investigation Tools
- Query sightings by case, location, and time range
- Track investigation progress and updates
- Reward system for verified helpful sightings
- Authorized investigator access controls

## Data Structures

### Missing Person Record
- Unique case ID
- Personal identifiers (name, age, physical description)
- Last known location and timestamp
- Case status and priority level
- Authorized contacts and investigators

### Sighting Record
- Linked to specific missing person case
- Witness information and verification level
- Geolocation data (latitude/longitude approximation)
- Detailed observation notes
- Timestamp and verification status

### Witness Profile
- Credibility score
- Number of submissions
- Verified sightings count
- Reward balance

## Usage

### For Families and Authorities
1. Register a missing person case with all relevant details
2. Authorize investigators to access case information
3. Review and verify incoming sighting reports
4. Update case status as investigation progresses

### For Witnesses
1. Submit sighting reports with accurate details
2. Provide contact information for follow-up verification
3. Earn credibility through verified reports
4. Receive rewards for helpful information

### For Investigators
1. Access authorized cases for investigation
2. Review and verify witness sightings
3. Update investigation status and notes
4. Cross-reference sighting patterns

## Security Considerations

- Only authorized parties can register new cases
- Witness verification requires proper authority
- Case updates restricted to authorized investigators
- Sensitive personal data handled with privacy controls
- Reward distribution requires verification

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Immutable audit trail of all activities
- Gas-optimized for frequent sighting submissions
- Comprehensive error handling and validation

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Deploy to local devnet
clarinet integrate
```

## License

This project is designed for public safety and missing person recovery efforts.
