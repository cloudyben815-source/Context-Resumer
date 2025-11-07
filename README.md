# Context-Resumer

A smart contract system that rebuilds working state after long breaks, helping developers seamlessly resume their work.

## Overview

Context-Resumer is a Clarity-based smart contract project designed to solve the common problem of losing context when returning to work after breaks. The system provides two core functionalities:

1. **State Reconstruction**: Automatically restores your working environment including tabs, files, and active branches
2. **Quick Recap Generation**: Creates concise summaries of what you were working on, why, and what's next

## Architecture

The project consists of two complementary smart contracts:

### last-state-reconstructor

This contract manages the persistence and retrieval of developer workspace state. It stores:
- Open file tabs and their positions
- Active Git branches and uncommitted changes
- Workspace configuration and layout
- Timestamp and context metadata

Key features:
- Store complete workspace snapshots
- Retrieve state by session ID or timestamp
- Update existing states incrementally
- Query historical states for audit trails

### 2-minute-recap

This contract generates and manages brief work summaries following the what/why/next framework:
- **What**: What task or feature were you working on?
- **Why**: Why is this work important or necessary?
- **Next**: What are the immediate next steps?

Key features:
- Create structured recap entries
- Link recaps to workspace states
- Retrieve recaps by date or project
- Generate AI-friendly context summaries

## Use Cases

- **Post-Meeting Resume**: Quickly restore your workspace after meetings or interruptions
- **Daily Standup Context**: Generate recap summaries for team updates
- **Context Switching**: Seamlessly switch between multiple projects
- **Onboarding**: Help new team members understand work-in-progress
- **Documentation**: Automatic capture of development decisions and progress

## Smart Contract Benefits

By implementing this as blockchain smart contracts, we gain:
- **Immutability**: Historical context is permanently preserved
- **Decentralization**: No single point of failure for stored state
- **Transparency**: Audit trail of all context snapshots
- **Programmability**: Automated triggers and integrations
- **Ownership**: Developers maintain control of their data

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing**: Clarinet test suite

## Getting Started

### Prerequisites

- Clarinet installed ([installation guide](https://docs.hiro.so/clarinet/getting-started))
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Context-Resumer

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Launch console for interactive testing
clarinet console

# Deploy to devnet
clarinet deploy --devnet
```

## Contract Interfaces

### last-state-reconstructor

```clarity
;; Store workspace state
(save-state (workspace-data <data>) (session-id uint))

;; Retrieve state
(get-state (session-id uint))

;; Update existing state
(update-state (session-id uint) (new-data <data>))

;; Query states by timestamp range
(query-states (start-time uint) (end-time uint))
```

### 2-minute-recap

```clarity
;; Create new recap
(create-recap (what (string-utf8 500)) (why (string-utf8 500)) (next (string-utf8 500)))

;; Retrieve recap
(get-recap (recap-id uint))

;; Link recap to state
(link-to-state (recap-id uint) (session-id uint))

;; Get latest recap
(get-latest-recap)
```

## Testing

The project includes comprehensive test coverage:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/last-state-reconstructor_test.ts
```

## Deployment

### Testnet Deployment

```bash
clarinet deploy --testnet
```

### Mainnet Deployment

```bash
clarinet deploy --mainnet
```

## Security Considerations

- State data is stored on-chain and is publicly visible
- Consider encryption for sensitive workspace information
- Implement access control for multi-user scenarios
- Rate limiting for state updates to prevent spam

## Future Enhancements

- Integration with popular IDEs (VSCode, IntelliJ)
- AI-powered context analysis and suggestions
- Team collaboration features
- Cross-chain state synchronization
- Mobile app for quick recaps on-the-go

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

MIT License - see LICENSE file for details

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Check the documentation at [project-docs-url]

## Acknowledgments

Built with Clarity on the Stacks blockchain. Special thanks to the Hiro team for the excellent Clarinet development tools.

---

**Happy coding! May your context always be restored.** 🚀
