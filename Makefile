.PHONY: build test test-v clean snapshot fmt lint deploy-local

# Build all contracts
build:
	forge build

# Run all tests
test:
	forge test

# Run tests with verbose output
test-v:
	forge test -vvvv

# Run a specific test by name (usage: make test-match TEST=test_HighSlippage)
test-match:
	forge test --match-test $(TEST) -vvvv

# Run tests with gas report
gas:
	forge test --gas-report

# Remove build artifacts
clean:
	forge clean

# Create a gas snapshot
snapshot:
	forge snapshot

# Format all Solidity files
fmt:
	forge fmt

# Check formatting without writing changes
fmt-check:
	forge fmt --check

# Start a local Anvil node
anvil:
	anvil

# Deploy to local Anvil node usando a conta 0 pré-financiada do Anvil
deploy-local:
	PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 \
	forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast

# Deploy SimpleAMM com liquidez inicial ao Anvil local
deploy-amm:
	PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 \
	forge script script/DeploySimpleAMM.sol --rpc-url http://localhost:8545 --broadcast

# Show coverage report
coverage:
	forge coverage

# Install / update dependencies
install:
	forge install
