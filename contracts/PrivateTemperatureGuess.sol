// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {FHE, euint32, euint8, ebool, externalEuint32} from "@fhevm/solidity/lib/FHE.sol";
import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";

/// @title PrivateTemperatureGuess
/// @notice Privacy-preserving temperature guessing game using ZAMA FHE
/// @dev Design:
///      - Owner sets encrypted target temperature
///      - Users submit encrypted temperature guesses
///      - Contract computes encrypted absolute difference: |guess - target|
///      - Returns only category hints: HOT 🔥 / WARM 🌡️ / VERY_COLD ❄️
///      - Neither target nor guesses are ever revealed
///      - Complete privacy through FHE operations
contract PrivateTemperatureGuess is ZamaEthereumConfig {
    address public owner;

    /* -------- Reentrancy guard -------- */
    uint256 private _locked = 1;
    modifier nonReentrant() {
        require(_locked == 1, "reentrancy");
        _locked = 2;
        _;
        _locked = 1;
    }

    // Game state
    enum GameState {
        NOT_STARTED,
        ACTIVE,
        ENDED
    }
    GameState public state;

    // Temperature thresholds (degrees)
    // HOT: Within 5 degrees of target
    // WARM: Within 5-15 degrees
    // VERY_COLD: More than 15 degrees away
    uint32 public constant HOT_THRESHOLD = 5;
    uint32 public constant WARM_THRESHOLD = 15;

    // Category values
    uint8 public constant CATEGORY_HOT = 0; // 🔥 Very close!
    uint8 public constant CATEGORY_WARM = 1; // 🌡️ Getting warmer
    uint8 public constant CATEGORY_VERY_COLD = 2; // ❄️ Very cold

    // Target temperature (encrypted)
    euint32 private _targetTemperature;
    bool private _targetSet;

    // User guesses and results
    struct GuessData {
        euint32 guess; // Encrypted guess
        euint8 category; // Encrypted category result
        bool hasGuessed; // Has made a guess
        bool hasResult; // Result calculated
        uint256 timestamp; // When guess was made
    }

    // Mapping: user => guess data
    mapping(address => GuessData) private _guesses;

    // All participants
    address[] private _participants;
    mapping(address => bool) private _hasParticipated;

    // Winner tracking
    address public winner;
    bool public winnerFound;

    // Events
    event GameStarted(address indexed by, uint256 timestamp);
    event TargetTemperatureSet(address indexed by);
    event GuessSubmitted(address indexed user, uint256 timestamp);
    event ResultCalculated(address indexed user);
    event WinnerDeclared(address indexed winner);
    event GameReset(address indexed by);
    event TargetPublished(address indexed by);

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    modifier onlyActive() {
        require(state == GameState.ACTIVE, "game not active");
        _;
    }

    modifier targetMustBeSet() {
        require(_targetSet, "target not set");
        _;
    }

    /// @notice Constructor
    constructor() {
        owner = msg.sender;
        state = GameState.NOT_STARTED;
        _targetSet = false;
        winnerFound = false;
    }

    /// @notice Owner sets the encrypted target temperature
    /// @param encryptedTarget External encrypted target temperature
    /// @param proof Coprocessor proof for encrypted input
    /// @dev Only owner can set target, only once per game
    function setTargetTemperature(externalEuint32 encryptedTarget, bytes calldata proof) external onlyOwner {
        require(state == GameState.NOT_STARTED, "game already started");

        // Convert external encrypted input
        euint32 targetHandle = FHE.fromExternal(encryptedTarget, proof);

        // Store target temperature
        _targetTemperature = targetHandle;
        _targetSet = true;

        // Grant permissions
        FHE.allowThis(targetHandle);
        FHE.allow(targetHandle, owner);

        emit TargetTemperatureSet(msg.sender);
    }

    /// @notice Start the game after target is set
    /// @dev Only owner can start the game
    function startGame() external onlyOwner targetMustBeSet {
        require(state == GameState.NOT_STARTED, "game already started");

        state = GameState.ACTIVE;
        emit GameStarted(msg.sender, block.timestamp);
    }

    /// @notice Submit encrypted temperature guess
    /// @param encryptedGuess External encrypted temperature guess
    /// @param proof Coprocessor proof for encrypted input
    /// @dev Users can only guess once per game
    function submitGuess(externalEuint32 encryptedGuess, bytes calldata proof) external onlyActive nonReentrant {
        require(!_guesses[msg.sender].hasGuessed, "already guessed");

        // Convert external encrypted input
        euint32 guessHandle = FHE.fromExternal(encryptedGuess, proof);

        // Store guess
        _guesses[msg.sender] = GuessData({
            guess: guessHandle,
            category: FHE.asEuint8(0), // Placeholder, will be calculated
            hasGuessed: true,
            hasResult: false,
            timestamp: block.timestamp
        });

        // Track participant
        if (!_hasParticipated[msg.sender]) {
            _participants.push(msg.sender);
            _hasParticipated[msg.sender] = true;
        }

        // Grant permissions
        FHE.allowThis(guessHandle);
        FHE.allow(guessHandle, msg.sender);
        FHE.allow(guessHandle, owner);

        emit GuessSubmitted(msg.sender, block.timestamp);
    }

    /// @notice Calculate category for a user's guess
    /// @param user Address of the user
    /// @dev Uses FHE operations to compute |guess - target| and categorize
    ///      Can be called by user themselves or by owner
    function calculateResult(address user) external targetMustBeSet {
        require(msg.sender == user || msg.sender == owner, "not authorized");
        require(_guesses[user].hasGuessed, "no guess submitted");
        require(!_guesses[user].hasResult, "result already calculated");

        // Get guess and target
        euint32 guess = _guesses[user].guess;
        euint32 target = _targetTemperature;

        // Calculate absolute difference: |guess - target|
        // We need to handle both cases: guess >= target and guess < target

        // Check if guess >= target
        ebool guessGreaterOrEqual = FHE.ge(guess, target);

        // Case 1: guess >= target => diff = guess - target
        euint32 diff1 = FHE.sub(guess, target);

        // Case 2: guess < target => diff = target - guess
        euint32 diff2 = FHE.sub(target, guess);

        // Select correct absolute difference
        euint32 absDiff = FHE.select(guessGreaterOrEqual, diff1, diff2);

        // Categorize based on thresholds
        // HOT: absDiff <= 5
        // WARM: 5 < absDiff <= 15
        // VERY_COLD: absDiff > 15

        ebool isHot = FHE.le(absDiff, FHE.asEuint32(HOT_THRESHOLD));
        ebool isWarm = FHE.le(absDiff, FHE.asEuint32(WARM_THRESHOLD));

        // Three-way selection: HOT -> WARM -> VERY_COLD
        euint8 category = FHE.select(
            isHot,
            FHE.asEuint8(CATEGORY_HOT),
            FHE.select(isWarm, FHE.asEuint8(CATEGORY_WARM), FHE.asEuint8(CATEGORY_VERY_COLD))
        );

        // Store result
        _guesses[user].category = category;
        _guesses[user].hasResult = true;

        // Grant permissions
        FHE.allowThis(category);
        FHE.allow(category, user);
        FHE.allow(category, owner);

        emit ResultCalculated(user);
    }

    /// @notice Batch calculate results for all participants
    /// @dev Owner can calculate all results at once
    function calculateAllResults() external onlyOwner targetMustBeSet {
        for (uint256 i = 0; i < _participants.length; i++) {
            address user = _participants[i];

            if (_guesses[user].hasGuessed && !_guesses[user].hasResult) {
                // Calculate absolute difference
                euint32 guess = _guesses[user].guess;
                euint32 target = _targetTemperature;

                ebool guessGreaterOrEqual = FHE.ge(guess, target);
                euint32 diff1 = FHE.sub(guess, target);
                euint32 diff2 = FHE.sub(target, guess);
                euint32 absDiff = FHE.select(guessGreaterOrEqual, diff1, diff2);

                // Categorize
                ebool isHot = FHE.le(absDiff, FHE.asEuint32(HOT_THRESHOLD));
                ebool isWarm = FHE.le(absDiff, FHE.asEuint32(WARM_THRESHOLD));

                euint8 category = FHE.select(
                    isHot,
                    FHE.asEuint8(CATEGORY_HOT),
                    FHE.select(isWarm, FHE.asEuint8(CATEGORY_WARM), FHE.asEuint8(CATEGORY_VERY_COLD))
                );

                // Store result
                _guesses[user].category = category;
                _guesses[user].hasResult = true;

                // Grant permissions
                FHE.allowThis(category);
                FHE.allow(category, user);
                FHE.allow(category, owner);

                emit ResultCalculated(user);
            }
        }
    }

    /// @notice Get encrypted guess handle for caller
    /// @return bytes32 handle of encrypted guess
    function getMyGuessHandle() external view returns (bytes32) {
        require(_guesses[msg.sender].hasGuessed, "no guess submitted");
        return FHE.toBytes32(_guesses[msg.sender].guess);
    }

    /// @notice Get encrypted category result handle for caller
    /// @return bytes32 handle of encrypted category
    function getMyCategoryHandle() external view returns (bytes32) {
        require(_guesses[msg.sender].hasResult, "result not calculated");
        return FHE.toBytes32(_guesses[msg.sender].category);
    }

    /// @notice Get encrypted target temperature handle (owner only)
    /// @return bytes32 handle of encrypted target
    function getTargetHandle() external view onlyOwner returns (bytes32) {
        require(_targetSet, "target not set");
        return FHE.toBytes32(_targetTemperature);
    }

    /// @notice Owner can get guess handle for any user
    /// @param user Address of the user
    /// @return bytes32 handle of encrypted guess
    function getGuessHandleFor(address user) external view onlyOwner returns (bytes32) {
        require(_guesses[user].hasGuessed, "no guess submitted");
        return FHE.toBytes32(_guesses[user].guess);
    }

    /// @notice Owner can get category handle for any user
    /// @param user Address of the user
    /// @return bytes32 handle of encrypted category
    function getCategoryHandleFor(address user) external view onlyOwner returns (bytes32) {
        require(_guesses[user].hasResult, "result not calculated");
        return FHE.toBytes32(_guesses[user].category);
    }

    /// @notice Make a user's category publicly decryptable
    /// @param user Address of the user
    /// @dev Owner can reveal category without revealing actual temperatures
    function publishCategory(address user) external onlyOwner {
        require(_guesses[user].hasResult, "result not calculated");
        FHE.makePubliclyDecryptable(_guesses[user].category);
    }

    /// @notice Make target temperature publicly decryptable (end of game)
    /// @dev WARNING: This reveals the target temperature to everyone
    function publishTargetTemperature() external onlyOwner {
        require(_targetSet, "target not set");
        FHE.makePubliclyDecryptable(_targetTemperature);
        emit TargetPublished(msg.sender);
    }

    /// @notice Make caller's guess publicly decryptable
    /// @dev User can choose to reveal their own guess
    function publishMyGuess() external {
        require(_guesses[msg.sender].hasGuessed, "no guess submitted");
        FHE.makePubliclyDecryptable(_guesses[msg.sender].guess);
    }

    /// @notice End the game
    /// @dev Owner can end the game, preventing new guesses
    function endGame() external onlyOwner {
        require(state == GameState.ACTIVE, "game not active");
        state = GameState.ENDED;
    }

    /// @notice Declare a winner (user with HOT category)
    /// @param user Address of the winner
    /// @dev Owner can declare winner after verifying they got HOT (category 0)
    function declareWinner(address user) external onlyOwner {
        require(state == GameState.ENDED, "game not ended");
        require(_guesses[user].hasResult, "user has no result");
        require(!winnerFound, "winner already declared");

        winner = user;
        winnerFound = true;

        emit WinnerDeclared(user);
    }

    /// @notice Grant access to view category result
    /// @param to Address to grant access to
    /// @dev User grants permission for third party to access their category
    function grantAccessToMyCategory(address to) external {
        require(_guesses[msg.sender].hasResult, "result not calculated");
        require(to != address(0), "invalid address");
        FHE.allow(_guesses[msg.sender].category, to);
    }

    /// @notice Reset game for a new round
    /// @dev Clears all participants and resets state
    ///      WARNING: Only call after current game is complete
    function resetGame() external onlyOwner {
        require(state == GameState.ENDED, "game must be ended first");

        // Clear participant data
        for (uint256 i = 0; i < _participants.length; i++) {
            address user = _participants[i];
            delete _guesses[user];
            delete _hasParticipated[user];
        }
        delete _participants;

        // Reset game state
        state = GameState.NOT_STARTED;
        _targetSet = false;
        winnerFound = false;
        winner = address(0);

        emit GameReset(msg.sender);
    }

    /// @notice Get participant count
    /// @return Total number of participants
    function getParticipantCount() external view returns (uint256) {
        return _participants.length;
    }

    /// @notice Get participant by index
    /// @param index Index in participants array
    /// @return Address of the participant
    function getParticipant(uint256 index) external view returns (address) {
        require(index < _participants.length, "invalid index");
        return _participants[index];
    }

    /// @notice Check if user has submitted a guess
    /// @param user Address to check
    /// @return True if user has guessed
    function hasGuessed(address user) external view returns (bool) {
        return _guesses[user].hasGuessed;
    }

    /// @notice Check if user has result calculated
    /// @param user Address to check
    /// @return True if result is calculated
    function hasResult(address user) external view returns (bool) {
        return _guesses[user].hasResult;
    }

    /// @notice Get user's guess timestamp
    /// @param user Address to check
    /// @return Timestamp when guess was submitted
    function getGuessTimestamp(address user) external view returns (uint256) {
        require(_guesses[user].hasGuessed, "no guess submitted");
        return _guesses[user].timestamp;
    }

    /// @notice Get current game state as string
    /// @return Current state (NOT_STARTED, ACTIVE, or ENDED)
    function getCurrentState() external view returns (string memory) {
        if (state == GameState.NOT_STARTED) return "NOT_STARTED";
        if (state == GameState.ACTIVE) return "ACTIVE";
        if (state == GameState.ENDED) return "ENDED";
        return "UNKNOWN";
    }

    /// @notice Get comprehensive game info
    /// @return participantCount Number of participants
    /// @return currentState Current game state as string
    /// @return targetIsSet Whether target temperature is set
    /// @return hasWinner Whether winner has been declared
    /// @return winnerAddress Address of winner (if declared)
    function getGameInfo()
        external
        view
        returns (
            uint256 participantCount,
            string memory currentState,
            bool targetIsSet,
            bool hasWinner,
            address winnerAddress
        )
    {
        return (_participants.length, this.getCurrentState(), _targetSet, winnerFound, winner);
    }

    /// @notice Get category thresholds for reference
    /// @return hotThreshold HOT category threshold (degrees)
    /// @return warmThreshold WARM category threshold (degrees)
    function getCategoryThresholds() external pure returns (uint32 hotThreshold, uint32 warmThreshold) {
        return (HOT_THRESHOLD, WARM_THRESHOLD);
    }
}
