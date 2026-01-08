// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract TimeVesting {
    using SafeERC20 for IERC20;

    IERC20 public immutable token;
    address public immutable beneficiary;
    address public immutable payer;

    uint256 public immutable start;
    uint256 public immutable duration;
    uint256 public released;

    event TokensDeposited(address indexed payer, uint256 amount);
    event TokensReleased(address indexed beneficiary, uint256 amount);

    constructor(
        address _token,
        address _beneficiary,
        address _payer,
        uint256 _durationDays
    ) {
        require(_durationDays > 0, "Duration must be greater than 0");
        require(_beneficiary != address(0), "Invalid beneficiary");
        require(_payer != address(0), "Invalid payer");

        token = IERC20(_token);
        beneficiary = _beneficiary;
        payer = _payer;
        start = block.timestamp;
        duration = _durationDays * 1 days;
    }

    /**
     * @dev View function to see how many tokens are currently claimable.
     */
    function releaseableAmount() public view returns (uint256) {
        return vestedAmount() - released;
    }

    /**
     * @dev Logic: Equal portions each day over the duration.
     */
    function vestedAmount() public view returns (uint256) {
        // This calculation is based on the total amount of tokens ever deposited into the contract.
        // If the payer deposits more tokens after vesting has started, the calculation adjusts,
        // effectively increasing the amount vested for the already passed duration.
        uint256 totalBalance = token.balanceOf(address(this)) + released;
        uint256 totalDays = duration / 1 days;
        uint256 daysPassed = (block.timestamp - start) / 1 days;

        if (daysPassed >= totalDays) {
            return totalBalance;
        } else {
            return (totalBalance * daysPassed) / totalDays;
        }
    }

    /**
     * @dev Beneficiary calls this to pull their unlocked tokens.
     */
    function release() public {
        require(msg.sender == beneficiary, "Only beneficiary can release");
        uint256 unreleased = releaseableAmount();
        require(unreleased > 0, "No tokens available for release yet");

        released += unreleased;
        token.safeTransfer(beneficiary, unreleased);
        emit TokensReleased(beneficiary, unreleased);
    }

    /**
     * @dev Payer deposits ERC20 tokens into the contract.
     */
    function deposit(uint256 amount) public {
        require(msg.sender == payer, "Only payer can deposit");
        token.safeTransferFrom(msg.sender, address(this), amount);
        emit TokensDeposited(payer, amount);
    }
}