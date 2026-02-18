# Meal-Prep-Sunday-Reality-Check

A blockchain-based accountability system that tracks the eternal struggle between ambitious meal preparation plans and the inevitable reality of takeout orders.

## Overview

The Meal-Prep-Sunday-Reality-Check project is a Clarity smart contract system designed to quantify and track the gap between our best intentions (buying meal prep containers and fresh vegetables) and the harsh reality of our dietary choices (DoorDash notifications).

This system provides transparency and immutable accountability for meal prep enthusiasts who want to understand their actual behavior patterns versus their aspirational Pinterest-board lifestyles.

## Description

**Compares ambitious meal prep plans with actual takeout receipts.**

This project helps users confront the uncomfortable truth about their meal preparation habits by tracking:

- The ratio of containers purchased versus containers actually used
- The emotional and financial cost of forgotten produce that wilts in the drawer
- The conversion rate from Pinterest meal plans to actual DoorDash orders

## Smart Contracts

### 1. containers-bought-vs-containers-used-ratio

**Tracks the Pinterest-to-DoorDash conversion rate**

This contract maintains a transparent ledger of meal prep container purchases and their actual usage patterns. It calculates the efficiency ratio between aspirational bulk container purchases and the reality of how many actually see food beyond their first use.

Key features:
- Record container purchase transactions
- Track container usage events
- Calculate usage ratios and efficiency metrics
- Generate accountability reports
- Store historical data for trend analysis

### 2. wilted-vegetables-guilt-quantifier

**Calculates emotional cost of forgotten produce drawer contents**

This contract quantifies the often-ignored cost of produce that gets purchased with good intentions but ends up as a science experiment in the crisper drawer. It tracks both the financial waste and the emotional guilt associated with forgotten vegetables.

Key features:
- Log vegetable purchases with purchase date
- Track disposal events for unused produce
- Calculate financial waste metrics
- Quantify "guilt index" based on waste patterns
- Provide insights on most frequently wasted items
- Generate recommendations for future purchases

## Technical Architecture

### Data Structures

Both contracts utilize efficient Clarity data structures including:
- Maps for storing user-specific tracking data
- Principal-based access control
- Integer arithmetic for calculations
- Response types for error handling

### Security Considerations

- All user data is tied to their principal (wallet address)
- Read-only functions for transparency
- Public functions for community accountability
- Immutable record-keeping on the blockchain

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/dytr053-cyber/Meal-Prep-Sunday-Reality-Check.git

# Navigate to project directory
cd Meal-Prep-Sunday-Reality-Check

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Usage

#### Recording Container Purchases

```clarity
(contract-call? .containers-bought-vs-containers-used-ratio 
  record-container-purchase u12 u1500)
```

#### Tracking Container Usage

```clarity
(contract-call? .containers-bought-vs-containers-used-ratio 
  record-container-usage u3)
```

#### Logging Vegetable Purchases

```clarity
(contract-call? .wilted-vegetables-guilt-quantifier 
  record-vegetable-purchase "spinach" u350 u500)
```

#### Recording Vegetable Disposal

```clarity
(contract-call? .wilted-vegetables-guilt-quantifier 
  record-vegetable-disposal "spinach" u500)
```

## Development

### Project Structure

```
Meal-Prep-Sunday-Reality-Check/
├── contracts/
│   ├── containers-bought-vs-containers-used-ratio.clar
│   └── wilted-vegetables-guilt-quantifier.clar
├── tests/
│   ├── containers-bought-vs-containers-used-ratio.test.ts
│   └── wilted-vegetables-guilt-quantifier.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Running Tests

```bash
clarinet test
```

### Contract Verification

```bash
clarinet check
```

## Use Cases

1. **Personal Accountability**: Track your own meal prep reality vs. expectations
2. **Household Challenges**: Compete with roommates or family members for best container usage ratio
3. **Financial Awareness**: Understand the true cost of food waste in your household
4. **Behavioral Insights**: Identify patterns in your shopping and consumption habits
5. **Goal Setting**: Use historical data to set realistic meal prep goals

## Future Enhancements

- Integration with grocery store APIs for automatic purchase tracking
- Mobile app for easy vegetable disposal logging
- NFT badges for achieving low waste percentages
- Community leaderboards for accountability
- Integration with recipe apps for meal planning
- Reminder system for produce expiration dates

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

This project is open source and available under the MIT License.

## Acknowledgments

Built with Clarity for the Stacks blockchain. Special thanks to everyone who has ever bought a 50-pack of meal prep containers only to use three of them.

## Contact

For questions or feedback, please open an issue on GitHub.

---

*Remember: The first step to solving a problem is admitting you have one. This smart contract helps you admit it on the blockchain, forever.*
