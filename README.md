# 🏁 Ghost Race

> **Where Speed Meets Secrecy: The First Privacy-Preserving Racing Competition on Blockchain**

Ever dreamed of competing in a race where your lap times remain invisible, yet the leaderboard somehow *knows* who won? Ghost Race makes this possible using **Fully Homomorphic Encryption (FHE)** from ZAMA. Submit your encrypted lap time, let the smart contract crunch the numbers *while everything stays encrypted*, and discover your performance category—all without revealing your actual time to anyone. Welcome to racing's quantum leap into cryptographic privacy. 🏎️💨🔐

---

## 🎯 The Concept

**Ghost Race** isn't just another blockchain dApp—it's a cryptographic racing arena where **privacy meets competition**.

Imagine you're racing against invisible competitors. You submit your lap time, encrypted and locked away. The smart contract—using ZAMA's groundbreaking FHE technology—compares all encrypted times, finds the fastest ghost, calculates the gaps, and tells you exactly one thing: *how close you were to the winner*. Were you breathing down their neck? (`VERY_CLOSE` 🟢) Somewhere in the middle pack? (`CLOSE` 🟡) Or left in the dust? (`FAR` 🔴)

The magic? **Nobody—not even the contract owner—ever sees your actual lap time.** All computations happen on encrypted data. The winner is determined, categories are calculated, but the absolute times? Those remain locked in the cryptographic vault forever (unless you choose to reveal them).

This is racing reimagined. This is **Ghost Race**.

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     🏁 GHOST RACE 🏁                        │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  Frontend (Racing Dashboard)                                 │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  • Speedometer UI                                     │   │
│  │  • Encrypt lap times (FHE SDK)                        │   │
│  │  • Submit to contract                                 │   │
│  │  • Decrypt results (EIP-712)                          │   │
│  └─────────────────────────────────────────────────────┘   │
│                           ↕                                   │
│  Smart Contract (Sepolia)                                    │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  GhostRace.sol                                        │   │
│  │  • Store encrypted lap times (euint32)               │   │
│  │  • Find winner: FHE.lt() + FHE.select()              │   │
│  │  • Calculate gaps: FHE.sub()                          │   │
│  │  • Categorize: FHE.le() + nested FHE.select()        │   │
│  │  • Never decrypt absolute times                       │   │
│  └─────────────────────────────────────────────────────┘   │
│                           ↕                                   │
│  ZAMA FHE Infrastructure                                     │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  • Relayer: Encrypt inputs                           │   │
│  │  • Gateway: Decrypt outputs (with permission)        │   │
│  │  • Coprocessor: Execute FHE operations               │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

---

## 🚀 Quick Start

### Prerequisites

Before you hit the gas pedal:

- **Node.js** v18+ (your engine)
- **MetaMask** (your steering wheel)
- **Sepolia ETH** (your fuel) - Get some from [Sepolia Faucet](https://sepoliafaucet.com)
- **Git** (obviously)

### 🏎️ Start Your Engines

**1. Clone the Repo**
```bash
git clone ....
cd ....
```

**2. Install Dependencies**
```bash
npm install
# or
yarn install
```

**3. Configure Your Pit Crew**

Set up environment variables:
```bash
npx hardhat vars set MNEMONIC
npx hardhat vars set INFURA_API_KEY
npx hardhat vars set ETHERSCAN_API_KEY
```

---

## 🏁 Deploy the Contract

### Option 1: Deploy Fresh Contract (Race Organizer)

```bash
# Compile the contract
npx hardhat compile

# Deploy to Sepolia with default settings (free race, 0 ETH entry)
npx hardhat deploy --network sepolia

# Output:
# 🔍 Auto-detected contract: GhostRace
# 📋 Deploying: GhostRace
# 🔧 Using default constructor args for GhostRace: [ 0 ]
# ✅ Deployed GhostRace to: 0xYourContractAddress
```

### Option 2: Deploy with Entry Fee

```bash
# Deploy with 0.001 ETH entry fee
CONSTRUCTOR_ARGS='["1000000000000000"]' npx hardhat deploy --network sepolia
```

### Option 3: Use Existing Contract (Racer)

Skip deployment and race on our deployed instance:
```
Contract Address: 0xd0207d8D16788FF57eB03DfFcD33d35b960028d7
Network: Sepolia Testnet
Entry Fee: 0 ETH (Free!)
```

---

## 🖥️ Launch the Frontend

### Development Server

```bash
# From the GhostRace directory
cd /frontend

# Start simple HTTP server
python -m http.server 8080

# Or use Node.js
npx http-server -p 8080
```

**Open in browser:**
```
https://localhost:8080/public/index.html
```

### Production Server

For production (required for EIP-712 signed decrypt):
```bash
# Install serve globally
npm install -g serve

# Serve with HTTPS
serve -s . -p 8080 --ssl
```

**Open:**
```
https://localhost:8080/public/index.html
```

---

## 🎮 How to Race

### **Phase 1: Join the Race** 🏁

1. **Connect Your Wallet**
   - Click `Connect Wallet`
   - Approve MetaMask connection
   - Ensure you're on Sepolia testnet

2. **Submit Your Lap Time**
   - Navigate to `RACE` tab
   - Enter your lap time in milliseconds
     ```
     Example: 65200 ms = 65.2 seconds
              120000 ms = 2 minutes
     ```
   - Click `🔐 ENCRYPT & SUBMIT LAP TIME`
   - Watch the magic happen:
     - **Stage 1 (Encrypt)**: Your time is encrypted using FHE
     - **Stage 2 (Send TX)**: Encrypted time goes on-chain
   - Your encrypted handle appears (looks like gibberish—that's good!)

### **Phase 2: Race Closes** 🔒

*Owner closes registration when enough racers have joined*

Owner actions:
```javascript
// In OWNER tab
1. Click "🔒 CLOSE REGISTRATION"
2. Click "🏁 CALCULATE RESULTS"
   // Winner is found using FHE operations—still encrypted!
3. Click "✅ CALCULATE ALL CATEGORIES"
   // All racers get their categories computed
```

### **Phase 3: Check Your Result** 🏆

1. **Calculate Your Category**
   - Navigate to `RESULTS` tab
   - Click `⚙️ CALCULATE MY CATEGORY`
   - Smart contract computes your distance from winner
   - You receive an encrypted category handle

2. **Decrypt Your Result**
   - Click `🔓 DECRYPT CATEGORY`
   - Sign EIP-712 message (proves you're allowed to decrypt)
   - **Stage 3 (Decrypt)** light turns green
   - Your category is revealed:
     - 🟢 **VERY CLOSE** - Within 5 seconds of winner
     - 🟡 **CLOSE** - Within 5-20 seconds
     - 🔴 **FAR** - More than 20 seconds behind

**The Twist:** You never learn anyone's actual lap time—not even your own! You only know your *relative* performance.

---

## 🧪 Example Racing Session

### Complete Flow Demo

```bash
# Terminal 1: Start frontend
cd frontend/
python -m http.server 8080

# Terminal 2: Watch contract events (optional)
npx hardhat console --network sepolia
```

**In Browser Console (F12):**

```javascript
// ===== RACER 1 =====
// 1. Connect wallet
// 2. Submit lap time: 65200 ms

[ENCRYPT] Creating encrypted input...
[ENCRYPT] Encrypted lap time: 0x7a8f3c...
[TX] Transaction hash: 0xabc123...
✅ Lap time submitted successfully!

// ===== RACER 2 =====
// Submit lap time: 63800 ms (faster—this will be the winner)

// ===== RACER 3 =====
// Submit lap time: 70500 ms (slower)

// ===== OWNER =====
// Close race → Calculate results → Calculate all categories

[OWNER] Calculating race results...
✅ Results calculated! Winner determined (encrypted).

// ===== BACK TO RACER 1 =====
// Calculate category → Decrypt

[CATEGORY] Calculating category...
[DECRYPT] Starting decrypt process...
[DECRYPT] Decrypted value: 0
✅ Decrypted category: VERY_CLOSE

// Result: VERY CLOSE (65.2s is 1.4s from winner's 63.8s)
```

---

## 📊 Smart Contract Functions

### For Racers

| Function | Description | Gas Cost* |
|----------|-------------|-----------|
| `submitLapTime()` | Submit encrypted lap time | ~200k gas |
| `calculateCategoryFor()` | Calculate your category | ~150k gas |
| `getMyLapTimeHandle()` | Get encrypted lap time handle | View only |
| `getMyCategoryHandle()` | Get encrypted category handle | View only |

### For Race Owner

| Function | Description | Gas Cost* |
|----------|-------------|-----------|
| `closeRace()` | Close registration | ~50k gas |
| `calculateResults()` | Find winner (FHE computation) | ~300k+ gas** |
| `calculateAllCategories()` | Batch calculate all categories | ~150k × N gas |
| `resetRace()` | Start new round | ~100k gas |

*Gas costs are approximate and vary with network conditions
**Scales with number of participants

---

## 🔐 FHE Operations Under the Hood

Ghost Race uses **5 core FHE operations** to maintain privacy:

### 1. Finding the Winner
```solidity
// Find minimum lap time without decrypting
euint32 currentMin = _lapTimes[_participants[0]];

for (uint256 i = 1; i < _participants.length; i++) {
    ebool isLess = FHE.lt(currentTime, currentMin);  // ← Encrypted comparison
    currentMin = FHE.select(isLess, currentTime, currentMin);  // ← Encrypted selection
}

_winningTime = currentMin;  // Winner found, still encrypted!
```

### 2. Calculating Distances
```solidity
// Compute gap from winner
euint32 diff = FHE.sub(_lapTimes[participant], _winningTime);  // ← Encrypted subtraction
```

### 3. Categorizing Performance
```solidity
// Classify into categories
ebool isVeryClose = FHE.le(diff, FHE.asEuint32(5000));  // ← Encrypted comparison
ebool isClose = FHE.le(diff, FHE.asEuint32(20000));

// Three-way encrypted selection
euint8 category = FHE.select(
    isVeryClose,
    FHE.asEuint8(0),
    FHE.select(
        isClose,
        FHE.asEuint8(1),
        FHE.asEuint8(2)
    )
);
```

**All operations happen on encrypted data. Zero decryption occurs.**

---

## 🎨 Frontend Features

### Racing Dashboard Theme

Our frontend isn't your typical blockchain UI. It's a **racing dashboard** inspired by Formula 1 telemetry:

- 🏎️ **Speedometer Display** - Real-time lap time visualization
- 🚦 **Racing Lights** - Visual progress indicators (Encrypt → Send TX → Decrypt)
- 🏁 **Checkered Flags** - Victory animations and patterns
- 📻 **Pit Radio** - Race log styled as team communications
- ⚡ **Carbon Fiber** textures and racing stripes throughout

**Color Scheme:**
- Red (#DC2626) - Primary actions, active states
- Black (#000000) - Background, contrast
- White (#F8FAFC) - Text, highlights
- Yellow (#FBBF24) - Warnings, owner controls
- Green (#22C55E) - Success states, winner

### Three-Tab Interface

1. **🏁 RACE** - Submit your encrypted lap time
2. **📊 RESULTS** - Calculate and decrypt your category
3. **👑 OWNER** - Race control (owner only)

---

## 🛠️ Tech Stack

### Smart Contract
- **Solidity** ^0.8.24
- **ZAMA FHE** @fhevm/solidity
- **Hardhat** Development environment
- **Ethers.js** v6 for deployment

### Frontend
- **Pure HTML/CSS/JS** - No build step required!
- **Ethers.js** v6.15.0 (Web3 interactions)
- **ZAMA Relayer SDK** v0.3.0-5 (FHE encryption/decryption)
- **Google Fonts** - Rajdhani, Orbitron, Roboto Mono

### Infrastructure
- **Sepolia Testnet** - Ethereum L2
- **ZAMA Relayer** - Encryption service
- **ZAMA Gateway** - Decryption service
- **ZAMA Coprocessor** - FHE computation

---

## 📝 Configuration

### Contract Configuration

Edit `GhostRace.sol` thresholds:
```solidity
// Category thresholds (milliseconds)
uint32 public constant VERY_CLOSE_THRESHOLD = 5000;  // 5 seconds
uint32 public constant CLOSE_THRESHOLD = 20000;      // 20 seconds
```

### Frontend Configuration

Edit `index.html` (line ~1750):
```javascript
const CONFIG = {
  CONTRACT_ADDRESS: "0xd0207d8D16788FF57eB03DfFcD33d35b960028d7",
  RELAYER_URL: "https://relayer.testnet.zama.org",
  GATEWAY_URL: "https://gateway.testnet.zama.org",
  CHAIN_ID_HEX: "0xaa36a7",  // Sepolia
  NETWORK_NAME: "Sepolia",
};
```

---

## 🧪 Testing

### Manual Testing Flow

```bash
# 1. Deploy contract
npx hardhat deploy --network sepolia

# 2. Get contract address from output
export CONTRACT_ADDR="0xYourNewContractAddress"

# 3. Update frontend config with new address

# 4. Start frontend
python -m http.server 8080

# 5. Test full flow:
#    - Connect wallet
#    - Submit lap time (as multiple accounts)
#    - Close race (as owner)
#    - Calculate results
#    - Decrypt categories
```

### Unit Tests (Coming Soon)

```bash
npx hardhat test
```

---

## 🐛 Troubleshooting

### "Transaction Failed: Out of Gas"

**Solution:** Increase gas limit in Hardhat config:
```typescript
sepolia: {
  gas: "auto",
  gasMultiplier: 1.5,  // Increase this
}
```

### "MetaMask: User Rejected Transaction"

**Cause:** Declined signature or transaction
**Solution:** Approve the transaction in MetaMask popup

### "Failed to Decrypt: Invalid Signature"

**Cause:** EIP-712 signature expired or invalid
**Solution:**
- Ensure you're using HTTPS (required for signed decrypt)
- Try again with fresh signature

### "Error: Contract Not Deployed"

**Solution:** Verify contract address in frontend config:
```javascript
CONTRACT_ADDRESS: "0xd0207d8D16788FF57eB03DfFcD33d35b960028d7"
```

Check on [Sepolia Etherscan](https://sepolia.etherscan.io/address/0xd0207d8D16788FF57eB03DfFcD33d35b960028d7)

### "Relayer SDK Initialization Failed"

**Cause:** Network issues or incorrect URLs
**Solution:** Check ZAMA service status:
- Relayer: https://relayer.testnet.zama.org
- Gateway: https://gateway.testnet.zama.org

---

## 📜 Smart Contract Details

### Deployed Contract

```
Network:    Sepolia Testnet
Address:    0xd0207d8D16788FF57eB03DfFcD33d35b960028d7
Compiler:   Solidity 0.8.24
Optimizer:  Enabled (800 runs)
License:    MIT
```

**Verify on Etherscan:**
```bash
npx hardhat verify --network sepolia 0xd0207d8D16788FF57eB03DfFcD33d35b960028d7 "0"
```

## 🏆 Key Features

### Privacy-First Design
- ✅ **Lap times never revealed** - Encrypted on submission, stay encrypted forever
- ✅ **Winner determined blindly** - FHE operations find minimum without decryption
- ✅ **Relative performance only** - Categories show your standing, not absolute times

### Cryptographic Innovation
- ✅ **FHE.lt()** - Encrypted less-than comparison
- ✅ **FHE.select()** - Encrypted conditional selection
- ✅ **FHE.sub()** - Encrypted subtraction
- ✅ **Nested operations** - Complex logic on encrypted data

### User Experience
- ✅ **Racing dashboard UI** - Unique speedometer-based design
- ✅ **Stage indicators** - Visual feedback (racing lights)
- ✅ **Real-time updates** - Live race info and participant count
- ✅ **Detailed logging** - Console logs for every step

### Smart Contract Features
- ✅ **Free to race** - 0 ETH entry fee (configurable)
- ✅ **Batch operations** - Calculate all categories at once
- ✅ **Access control** - Grant/revoke category access
- ✅ **Resettable** - Start new races without redeployment

---

## 🔮 Future Enhancements

### Phase 2: Multi-Lap Races
- Track multiple laps per racer
- Calculate average lap times
- Determine consistency metrics

### Phase 3: Team Racing
- Form encrypted teams
- Team-based leaderboards
- Collaborative strategy

### Phase 4: Racing Leagues
- Seasonal competitions
- ELO-style rating system
- Tournament brackets

### Phase 5: NFT Trophies
- Mint achievement NFTs
- Encrypted performance stats
- Collectible racing moments

---

## 📚 Learn More

### About ZAMA FHE

- 📖 [ZAMA Documentation](https://docs.zama.ai/)
- 🎓 [FHE Basics](https://docs.zama.ai/fhevm)
- 💻 [Solidity FHE Guide](https://docs.zama.ai/fhevm/guides/build-with-solidity)

## 📄 License

This project is licensed under the **MIT License**.

```
MIT License

Copyright (c) 2024 Ghost Race

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software...
```

See [LICENSE](LICENSE) for full text.

---

## 🎯 Final Lap

Ghost Race proves that **privacy and competition aren't mutually exclusive**. Using ZAMA's revolutionary FHE technology, we've built a racing platform where:

- 🔐 Your performance stays private
- 🏁 Competition remains fierce
- 🧮 Calculations happen on encrypted data
- 🏆 Winners are determined fairly

## 👤 Credits

**Developed by:** [Your Name]
**Powered by:** [ZAMA](https://zama.ai)
**Built with:** ❤️ and Fully Homomorphic Encryption

---

<div align="center">

**🏁 Ghost Race - Where Speed Meets Secrecy 🏁**

[![Ethereum](https://img.shields.io/badge/Ethereum-Sepolia-blue.svg)](https://sepolia.etherscan.io)
[![ZAMA](https://img.shields.io/badge/ZAMA-FHE-green.svg)](https://zama.ai)
[![License](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.24-orange.svg)](https://soliditylang.org)

</div>