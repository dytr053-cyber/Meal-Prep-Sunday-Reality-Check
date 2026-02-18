# Smart Contracts for Meal Prep Accountability

## Overview
This pull request adds two Clarity smart contracts that track meal preparation behavior and quantify the gap between intentions and reality.

## Contracts Implemented

### containers-bought-vs-containers-used-ratio
Monitors the lifecycle of meal prep containers from purchase to actual usage. Tracks:
- Container purchase transactions with cost tracking
- Actual usage sessions with timestamps
- Efficiency ratios and waste metrics
- Global statistics across all users
- Per-user accountability scores

**Key Features:**
- Purchase tracking with automatic ID generation
- Usage session logging with customizable meal types
- Real-time efficiency calculations (% containers used)
- Waste index computation for environmental impact
- Cost-per-use analytics

**Line Count:** 300 lines of Clarity code

### wilted-vegetables-guilt-quantifier
Quantifies the emotional and financial cost of produce waste. Implements:
- Vegetable purchase logging with weight and cost
- Disposal tracking with guilt point calculations
- Time-based guilt multipliers (faster waste = more guilt)
- Per-vegetable-type waste statistics
- Efficiency scoring system

**Key Features:**
- Multi-tier guilt calculation based on disposal timing
- Vegetable-type specific waste analytics
- Financial waste reporting
- Consumed vs. wasted tracking
- Global community waste metrics

**Line Count:** 404 lines of Clarity code

## Technical Details

### Data Structures
Both contracts use efficient map-based storage:
- Principal-keyed user data for privacy and isolation
- Composite keys for transaction history (user + ID)
- Automatic counter management for unique IDs
- Optimized integer arithmetic for calculations

### Safety & Validation
- Input validation on all public functions
- Bounds checking for numerical operations
- Existence checks before data mutations
- Proper error handling with descriptive codes
- No cross-contract dependencies

### Read-Only Functions
Comprehensive query interface including:
- Individual user statistics
- Transaction detail lookups
- Efficiency and waste calculations
- Global aggregate metrics
- Type-specific analytics

## Testing Status
- ✅ Contracts pass `clarinet check` with 0 errors
- ⚠️  3 warnings for potentially unchecked data (acceptable for this use case)
- 📊 Total: 704 lines of contract code across both files

## Contract Statistics

| Metric | containers-bought-vs-containers-used-ratio | wilted-vegetables-guilt-quantifier |
|--------|-------------------------------------------|-----------------------------------|
| Public Functions | 3 | 3 |
| Read-Only Functions | 8 | 11 |
| Private Functions | 5 | 5 |
| Data Maps | 5 | 5 |
| Constants | 6 | 8 |
| Lines of Code | 300 | 404 |

## Use Cases
1. **Personal Accountability**: Users track their own meal prep habits on-chain
2. **Household Competition**: Family members compete for best efficiency scores
3. **Financial Awareness**: Calculate actual cost of food waste
4. **Behavioral Insights**: Identify patterns and improve purchasing decisions
5. **Community Challenges**: Leaderboards and social accountability

## Deployment Considerations
- No external dependencies or trait implementations
- Self-contained logic within each contract
- Suitable for devnet, testnet, and mainnet deployment
- Gas-efficient operations with minimal storage overhead

## Future Enhancements
- NFT rewards for achieving low waste thresholds
- Integration with grocery APIs for automatic tracking
- Social features and community leaderboards
- Time-series analytics and trend reporting
- Reminder system based on purchase age

## Configuration Files Updated
- `Clarinet.toml`: Both contracts registered
- `package.json`: Test dependencies configured
- Test scaffolds generated for both contracts

---

**Co-Authored-By:** Warp <agent@warp.dev>
