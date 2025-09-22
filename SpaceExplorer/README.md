# SpaceExplorer Smart Contract

A cosmic discovery and stellar achievement smart contract built on Stacks blockchain featuring nebula-based rewards, cosmic expeditions, and stardust collection mechanics.

## Overview

SpaceExplorer is a gamified smart contract that allows users to participate in cosmic expeditions, earn stellar achievements as NFTs, collect stardust rewards, and explore galaxy sectors with amplified rewards. The contract implements a comprehensive space exploration simulation with tokenized achievements and resource management.

## Features

### 🚀 Cosmic Expeditions
- Launch space missions with customizable parameters
- Join expeditions to earn achievements and stardust
- Sector-based exploration with amplified rewards
- Limited explorer slots per expedition

### 🏆 NFT Achievements
- **Stellar Achievement NFTs**: Earned by joining expeditions
- **Nebula Shard NFTs**: Special collectibles (defined but implementation pending)
- Achievement tracking per explorer

### ⭐ Stardust Economy
- Earn stardust from expeditions
- Sector amplifiers boost stardust rewards
- Harness (spend) stardust for various purposes
- Track total earned vs consumed stardust

### 🌌 Galaxy Sectors
- Each expedition covers multiple galaxy sectors
- Configurable sector amplifiers increase rewards
- Sector resonance tracking for explorers

## Contract Architecture

### Data Structures

#### Maps
- `cosmic-expeditions`: Stores expedition details
- `explorer-achievements`: Tracks NFT achievements per user
- `explorer-stardust`: Manages stardust balances and sector resonance
- `expedition-explorers`: Lists participants per expedition
- `sector-amplifiers`: Configures reward multipliers per sector

#### NFTs
- `stellar-achievement`: Achievement tokens minted when joining expeditions
- `nebula-shard`: Special collectible tokens (future use)

#### Constants
- Error codes (100-107 range)
- Validation limits for security
- Maximum values for various parameters

## Functions

### Administrative Functions

#### `configure-sector-amplifier`
```clarity
(configure-sector-amplifier (sector-name (string-ascii 20)) (power uint))
```
Sets up amplifier power for galaxy sectors (1-5x multiplier).

**Parameters:**
- `sector-name`: Name of the galaxy sector (1-20 characters)
- `power`: Amplifier strength (1-5)

**Permissions:** Mission commander only

#### `launch-cosmic-expedition`
```clarity
(launch-cosmic-expedition 
    (mission-name (string-ascii 50)) 
    (launch-time uint) 
    (max-explorers uint) 
    (stardust-reward uint)
    (galaxy-sectors (list 10 (string-ascii 20))))
```
Creates a new cosmic expedition.

**Parameters:**
- `mission-name`: Name of the mission (1-50 characters)
- `launch-time`: Block height when expedition launches (must be future)
- `max-explorers`: Maximum participants (1-1000)
- `stardust-reward`: Base stardust reward (1-10000)
- `galaxy-sectors`: List of sectors to explore (up to 10)

**Permissions:** Mission commander only

### Public Functions

#### `join-expedition`
```clarity
(join-expedition (expedition-id uint))
```
Join an existing expedition to earn achievements and stardust.

**Effects:**
- Mints a stellar achievement NFT
- Calculates and awards stardust based on sectors
- Updates expedition participant count
- Records achievement in explorer profile

**Requirements:**
- Expedition must not be full
- Explorer must not already be enlisted

#### `harness-stardust`
```clarity
(harness-stardust (points uint))
```
Spend accumulated stardust points.

**Parameters:**
- `points`: Amount of stardust to consume

**Requirements:**
- Must have sufficient available stardust balance

### Read-Only Functions

#### `get-explorer-achievements`
Returns list of achievement NFT IDs for an explorer.

#### `get-explorer-stardust`
Returns stardust balance and sector resonance data.

#### `get-expedition-details`
Returns full expedition information.

#### `get-sector-amplifier`
Returns amplifier power for a specific sector.

## Usage Examples

### 1. Setting up Sector Amplifiers
```clarity
;; Configure high-value sectors
(configure-sector-amplifier "nebula-alpha" u3)
(configure-sector-amplifier "void-omega" u5)
(configure-sector-amplifier "star-cluster-7" u2)
```

### 2. Launching an Expedition
```clarity
(launch-cosmic-expedition 
    "Deep Space Reconnaissance"
    u1000500  ;; Launch at block 1,000,500
    u50       ;; Max 50 explorers
    u1000     ;; 1000 stardust base reward
    (list "nebula-alpha" "void-omega" "star-cluster-7"))
```

### 3. Joining an Expedition
```clarity
;; Join expedition #1
(join-expedition u1)
```

### 4. Using Stardust
```clarity
;; Harness 500 stardust points
(harness-stardust u500)
```

## Reward Calculation

Stardust rewards are calculated using the following formula:

```
Final Stardust = Base Reward × (1 + Sector Bonus)
```

Where Sector Bonus is the sum of all amplifier powers from expedition sectors.

**Example:**
- Base reward: 1000 stardust
- Expedition sectors: `["nebula-alpha", "void-omega"]`
- Sector amplifiers: nebula-alpha = 3, void-omega = 5
- Sector bonus: 3 + 5 = 8
- Final reward: 1000 × (1 + 8) = 9000 stardust

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-ACCESS-DENIED | Unauthorized access attempt |
| 101 | ERR-EXPEDITION-FULL | Expedition has reached max explorers |
| 102 | ERR-ALREADY-ENLISTED | Explorer already joined expedition |
| 103 | ERR-INSUFFICIENT-STARDUST | Not enough stardust balance |
| 104 | ERR-STARDUST-ALLOCATION-FAILED | Failed to allocate stardust |
| 105 | ERR-INVALID-EXPEDITION-PARAMS | Invalid expedition parameters |
| 106 | ERR-SECTOR-NOT-EXISTS | Referenced sector doesn't exist |
| 107 | ERR-INVALID-SECTOR-NAME | Sector name validation failed |

## Security Features

### Input Validation
- Mission names: 1-50 characters
- Sector names: 1-20 characters
- Max explorers: 1-1000
- Amplifier power: 1-5
- Stardust rewards: 1-10000
- Galaxy sectors: Maximum 10 per expedition

### Access Control
- Administrative functions require mission commander privileges
- Prevents double enrollment in expeditions
- Validates sufficient balances before spending

### Data Integrity
- Prevents overflow with maximum limits
- Validates future launch times
- Ensures list length constraints

## Deployment Considerations

1. **Mission Commander**: Ensure the deploying address has proper permissions
2. **Initial Setup**: Configure sector amplifiers before launching expeditions
3. **Block Height**: Launch times must be set to future block heights
4. **Gas Costs**: Consider transaction fees for complex operations
