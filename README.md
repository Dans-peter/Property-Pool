# PropertyPool Smart Contract

A decentralized real estate investment platform built on the Stacks blockchain using Clarity. PropertyPool enables investors to collectively pool funds, vote on property proposals, and share ownership in real estate purchases.

## 🏗️ Overview

PropertyPool creates a DAO-like structure for real estate investment where members can:
- Pool STX tokens for collective real estate investments
- Propose and vote on property purchases
- Contribute funds to approved properties
- Track ownership percentages
- Receive and claim dividends from rental income
- Request refunds for unfunded properties

## ✨ Key Features

### 1. **Membership System**
- Join the pool with an initial STX deposit
- Track member balance, join date, and reputation
- Add funds anytime to increase investment capacity
- Withdraw unused funds

### 2. **Democratic Voting**
- Members vote on property proposals before funding
- Weighted voting based on member STX balance
- Configurable voting period (default: ~24 hours)
- Configurable approval threshold (default: 51%)
- Transparent vote counting

### 3. **Property Management**
- Propose properties with address and price
- Track funding progress in real-time
- Automatic funding completion detection
- Property owners can cancel unfunded proposals
- Active/inactive status tracking

### 4. **Investment Tracking**
- Transparent contribution tracking per property
- Calculate ownership percentage for each investor
- Track total pool balance
- Individual member balance management

### 5. **Dividend Distribution**
- Property owners can distribute rental income
- Members claim dividends proportional to ownership
- Automatic dividend calculation based on contributions

### 6. **Refund Mechanism**
- Contributors can reclaim funds from unfunded properties
- Time-based refund eligibility after voting period expires
- Automatic balance restoration

### 7. **Reputation System**
- Members earn reputation points for contributions
- Track investment activity and participation

### 8. **Admin Controls**
- Adjustable minimum contribution requirements
- Configurable voting periods
- Customizable approval thresholds

## 📋 Contract Functions

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-member-info` | Get complete member profile information |
| `get-member-balance` | Get member's available STX balance |
| `get-pool-balance` | Get total pool balance across all members |
| `get-property` | Get detailed property information |
| `get-contribution` | Get a member's contribution to a specific property |
| `get-dividends` | Get claimable dividends for a member |
| `is-member` | Check if an address is a pool member |
| `get-vote` | Get a member's vote on a property |
| `get-ownership-percentage` | Calculate ownership percentage (in basis points) |
| `get-minimum-contribution` | Get current minimum contribution requirement |
| `get-voting-period` | Get current voting period in blocks |
| `get-approval-threshold` | Get current approval threshold percentage |

### Public Functions

#### Member Functions
- **`join-pool`** - Join the investment pool with initial deposit
- **`add-funds`** - Add more STX to your member balance
- **`withdraw`** - Withdraw unused funds from your balance

#### Property Functions
- **`propose-property`** - Propose a new property for investment
- **`vote-on-property`** - Vote for or against a property proposal
- **`finalize-voting`** - Complete voting and approve/reject property
- **`contribute-to-property`** - Contribute funds to an approved property
- **`cancel-property`** - Cancel an unfunded property (owner only)

#### Dividend Functions
- **`distribute-dividends`** - Distribute rental income (property owner only)
- **`claim-dividends`** - Claim your dividends from a property

#### Refund Functions
- **`refund-contribution`** - Get refund for unfunded property contributions

#### Admin Functions
- **`set-minimum-contribution`** - Update minimum contribution amount
- **`set-voting-period`** - Update voting period duration
- **`set-approval-threshold`** - Update approval threshold percentage

## 🚀 Usage Examples

### Joining the Pool

```clarity
;; Join with 10 STX (10,000,000 micro-STX)
(contract-call? .property-pool join-pool u10000000)
```

### Proposing a Property

```clarity
;; Propose a property at "123 Main St" for 1,000 STX
(contract-call? .property-pool propose-property "123 Main St, City" u1000000000)
```

### Voting on a Property

```clarity
;; Vote YES on property ID 1
(contract-call? .property-pool vote-on-property u1 true)

;; Vote NO on property ID 1
(contract-call? .property-pool vote-on-property u1 false)
```

### Finalizing Voting

```clarity
;; Finalize voting for property ID 1 (after voting period ends)
(contract-call? .property-pool finalize-voting u1)
```

### Contributing to a Property

```clarity
;; Contribute 5 STX to approved property ID 1
(contract-call? .property-pool contribute-to-property u1 u5000000)
```

### Claiming Dividends

```clarity
;; Claim dividends from property ID 1
(contract-call? .property-pool claim-dividends u1)
```

### Requesting a Refund

```clarity
;; Request refund for unfunded property ID 1
(contract-call? .property-pool refund-contribution u1)
```

## 📊 Property Lifecycle

1. **Proposal** - Member proposes a property with address and price
2. **Voting Period** - Members vote for/against (~24 hours)
3. **Finalization** - Voting is finalized, property approved/rejected
4. **Funding** - Members contribute STX to approved properties
5. **Completion** - Property is fully funded
6. **Dividends** - Rental income distributed to contributors
7. **Refund** (if unfunded) - Contributors reclaim funds after timeout

## ⚙️ Configuration

### Default Settings

- **Minimum Contribution**: 1 STX (1,000,000 micro-STX)
- **Voting Period**: 144 blocks (~24 hours)
- **Approval Threshold**: 51%

### Adjusting Settings (Admin Only)

```clarity
;; Set minimum contribution to 2 STX
(contract-call? .property-pool set-minimum-contribution u2000000)

;; Set voting period to 288 blocks (~48 hours)
(contract-call? .property-pool set-voting-period u288)

;; Set approval threshold to 66%
(contract-call? .property-pool set-approval-threshold u66)
```

## 🔒 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-member` | Address is not a pool member |
| u102 | `err-insufficient-balance` | Insufficient balance for operation |
| u103 | `err-property-exists` | Property already fully funded |
| u104 | `err-property-not-found` | Property ID does not exist |
| u105 | `err-already-member` | Address is already a member |
| u106 | `err-invalid-amount` | Invalid amount specified |
| u107 | `err-voting-closed` | Voting period has ended or not yet ended |
| u108 | `err-already-voted` | Member has already voted on this property |
| u109 | `err-not-property-owner` | Action restricted to property owner |
| u110 | `err-property-not-funded` | Property is not fully funded |
| u111 | `err-refund-failed` | Refund operation failed |
| u112 | `err-property-active` | Property is still active |
| u113 | `err-invalid-threshold` | Invalid threshold value (must be 1-100) |

## 🔐 Security Features

- **Balance Validation** - All operations check sufficient balances
- **Member Verification** - Only members can participate in voting and contributions
- **Ownership Checks** - Restricted actions require property ownership
- **Time-based Controls** - Voting periods and refund windows enforced
- **Safe Token Transfers** - Uses built-in STX transfer functions
- **State Management** - Property lifecycle tracking prevents invalid operations

## 🧪 Testing

### Prerequisites

```bash
npm install
```

### Run Tests

```bash
npm test
```

### Manual Testing with Clarinet Console

```bash
clarinet console
```

```clarity
;; In the console, test contract functions
(contract-call? .property-pool join-pool u10000000)
(contract-call? .property-pool get-member-balance tx-sender)
```

## 📝 Development

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Setup

```bash
# Clone the repository
git clone <repository-url>
cd property-pool

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## ⚠️ Disclaimer

This smart contract is provided as-is for educational and development purposes. Always conduct thorough audits and testing before deploying to mainnet. Real estate investments carry risks, and this contract does not provide legal or financial advice.

## 🔗 Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/overview)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/getting-started)
