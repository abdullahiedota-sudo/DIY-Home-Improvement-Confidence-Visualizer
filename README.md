# DIY Home Improvement Confidence Visualizer

A blockchain-based confidence tracking system for DIY home improvement projects, built on the Stacks blockchain using Clarity smart contracts.

## Overview

The DIY Home Improvement Confidence Visualizer captures the emotional journey of home improvement enthusiasts by tracking confidence levels throughout their projects. This system uses smart contracts to permanently record those pivotal moments - from the initial surge of confidence watching a tutorial, through the inevitable reality checks, to the final (hopefully successful) completion.

## Purpose

Every DIY enthusiast knows the pattern:
1. **Tutorial Phase**: Peak confidence after watching a 5-minute YouTube video
2. **Reality Phase**: Confidence plummets when attempting step 2
3. **Hardware Store Trips**: Multiple unplanned visits for "just one more thing"
4. **Final Outcome**: Shelf mounted (possibly) or wall patched (probably)

This project immortalizes these experiences on the blockchain, creating an immutable record of DIY adventures and misadventures.

## Smart Contracts

### 1. Stud Finder Failure Mapper
Maps and records all the exploratory holes drilled in search of that elusive stud. Creates a heatmap of confidence vs. reality, documenting where a shelf "almost" lived before finding its true home (or being abandoned entirely).

**Key Features:**
- Records drill attempt locations
- Tracks confidence levels at each attempt
- Generates failure heatmaps
- Maintains historical data of all drilling expeditions

### 2. Return to Hardware Store Forecaster
Predicts and tracks the inevitable multiple trips back to the hardware store. Statistical models based on past DIY behavior help forecast when you'll realize you bought the wrong screws, forgot the anchors, or need a completely different tool.

**Key Features:**
- Trip counter and timestamp logging
- Item purchase tracking
- Prediction algorithms for future trips
- Returns and exchanges documentation

## Architecture

```
┌─────────────────────────────────────────────────────┐
│          Stacks Blockchain Layer                    │
├─────────────────────────────────────────────────────┤
│                                                     │
│  ┌──────────────────┐    ┌──────────────────────┐ │
│  │  Stud Finder     │    │  Hardware Store      │ │
│  │  Failure Mapper  │    │  Forecaster          │ │
│  └──────────────────┘    └──────────────────────┘ │
│                                                     │
└─────────────────────────────────────────────────────┘
```

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Test Suite
- **Version Control**: Git/GitHub

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Git
- Node.js and npm (for testing utilities)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/abdullahiedota-sudo/DIY-Home-Improvement-Confidence-Visualizer.git
cd DIY-Home-Improvement-Confidence-Visualizer
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Development

The project follows a standard git workflow:
- `main` branch: Production-ready code with initialization files and documentation
- `development` branch: Active development and contract implementations

## Contract Specifications

### Data Structures

Both contracts utilize Clarity's built-in data types:
- `uint` for numerical tracking (confidence levels, trip counts, coordinates)
- `principal` for user identification
- `string-ascii` for descriptions and notes
- Maps for storing user-specific data
- Lists for sequential event tracking

### Security Features

- Read-only functions for data queries
- Private functions for internal logic
- Public functions with proper authorization checks
- Input validation on all user-provided data

## Use Cases

1. **DIY Enthusiasts**: Track your improvement journey and learn from past mistakes
2. **Content Creators**: Document projects with blockchain-verified progress
3. **Research**: Analyze DIY behavior patterns and success factors
4. **Community**: Share experiences and build confidence through collective data

## Project Status

🚧 **In Active Development**

Current phase: Contract implementation and testing

## Contributing

1. Fork the repository
2. Create a feature branch from `development`
3. Make your changes
4. Run `clarinet check` to ensure code validity
5. Submit a pull request to the `development` branch

## Testing

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Console testing
clarinet console
```

## Deployment

Contracts are designed for deployment on:
- Stacks Testnet (for testing)
- Stacks Mainnet (for production)

Deployment instructions will be added as the project approaches production readiness.

## License

MIT License - Feel free to use this project as a foundation for your own DIY tracking adventures.

## Acknowledgments

- Inspired by every DIYer who's ever said "How hard could it be?"
- Built for the community of optimistic home improvers
- Dedicated to all the shelves that never quite made it to the wall

## Contact

- GitHub: [@abdullahiedota-sudo](https://github.com/abdullahiedota-sudo)
- Project Issues: Use GitHub Issues for bug reports and feature requests

## Disclaimer

This smart contract system will not actually improve your DIY skills, help you find studs, or reduce hardware store trips. It will, however, provide an immutable record of your valiant efforts.

---

**Remember**: Measure twice, commit once, and always know where your studs are (both the wall kind and the finder kind).
