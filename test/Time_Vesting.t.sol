// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "forge-std/Test.sol";
import "src/Time_Vesting.sol";
import "openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";

// Mock ERC20 token for testing purposes
contract MockERC20 is ERC20 {
    constructor() ERC20("Mock Token", "MTK") {}

    function mint(address to, uint256 amount) public {
        _mint(to, amount);
    }
}

contract TimeVestingTest is Test {
    MockERC20 public token;
    TimeVesting public vestingContract;

    address public beneficiary = address(1);
    address public payer = address(2);
    uint256 public constant VESTING_DURATION_DAYS = 30;
    uint256 public constant DEPOSIT_AMOUNT = 1000 * 1e18;

    function setUp() public {
        // Deploy the mock token
        token = new MockERC20();

        // Deploy the vesting contract
        vm.startPrank(payer);
        vestingContract = new TimeVesting(
            address(token),
            beneficiary,
            payer,
            VESTING_DURATION_DAYS
        );
        vm.stopPrank();

        // Mint tokens to the payer
        token.mint(payer, DEPOSIT_AMOUNT);

        // Payer approves the vesting contract to spend tokens
        vm.startPrank(payer);
        token.approve(address(vestingContract), DEPOSIT_AMOUNT);
        vm.stopPrank();
    }

    function test_constructor_sets_values_correctly() public {
        assertEq(address(vestingContract.token()), address(token));
        assertEq(vestingContract.beneficiary(), beneficiary);
        assertEq(vestingContract.payer(), payer);
        assertEq(vestingContract.duration(), VESTING_DURATION_DAYS * 1 days);
        assertTrue(vestingContract.start() > 0);
    }

    function test_deposit() public {
        vm.startPrank(payer);
        vestingContract.deposit(DEPOSIT_AMOUNT);
        vm.stopPrank();

        assertEq(token.balanceOf(address(vestingContract)), DEPOSIT_AMOUNT);
    }

    function test_deposit_from_non_payer_fails() public {
        vm.startPrank(address(3)); // Not the payer
        vm.expectRevert("Only payer can deposit");
        vestingContract.deposit(DEPOSIT_AMOUNT);
        vm.stopPrank();
    }

    function test_vesting_schedule() public {
        vm.startPrank(payer);
        vestingContract.deposit(DEPOSIT_AMOUNT);
        vm.stopPrank();

        // 1. At the beginning, no tokens are vested
        assertEq(vestingContract.releaseableAmount(), 0);

        // 2. Halfway through the vesting period
        uint256 halfwayDays = VESTING_DURATION_DAYS / 2;
        vm.warp(vestingContract.start() + (halfwayDays * 1 days));
        uint256 expectedVestedHalfway = (DEPOSIT_AMOUNT * halfwayDays) / VESTING_DURATION_DAYS;
        assertEq(vestingContract.releaseableAmount(), expectedVestedHalfway);

        // 3. At the end of the vesting period
        vm.warp(vestingContract.start() + vestingContract.duration());
        assertEq(vestingContract.releaseableAmount(), DEPOSIT_AMOUNT);

        // 4. After the vesting period
        vm.warp(vestingContract.start() + vestingContract.duration() + 1 days);
        assertEq(vestingContract.releaseableAmount(), DEPOSIT_AMOUNT);
    }

    function test_release_by_beneficiary() public {
        vm.startPrank(payer);
        vestingContract.deposit(DEPOSIT_AMOUNT);
        vm.stopPrank();

        // Warp to halfway
        uint256 halfwayDays = VESTING_DURATION_DAYS / 2;
        vm.warp(vestingContract.start() + (halfwayDays * 1 days));

        uint256 vestedAmount = vestingContract.releaseableAmount();
        uint256 expectedVested = (DEPOSIT_AMOUNT * halfwayDays) / VESTING_DURATION_DAYS;
        assertEq(vestedAmount, expectedVested);

        // Beneficiary releases tokens
        vm.startPrank(beneficiary);
        vestingContract.release();
        vm.stopPrank();

        // Check balances
        assertEq(token.balanceOf(beneficiary), vestedAmount);
        assertEq(vestingContract.released(), vestedAmount);
        assertEq(vestingContract.releaseableAmount(), 0);
    }

    function test_release_with_no_vested_tokens_fails() public {
        vm.startPrank(payer);
        vestingContract.deposit(DEPOSIT_AMOUNT);
        vm.stopPrank();

        vm.startPrank(beneficiary);
        vm.expectRevert("No tokens available for release yet");
        vestingContract.release();
        vm.stopPrank();
    }

    function test_full_vesting_and_release() public {
        vm.startPrank(payer);
        vestingContract.deposit(DEPOSIT_AMOUNT);
        vm.stopPrank();

        // Warp to after the end of the period
        vm.warp(vestingContract.start() + vestingContract.duration() + 1 days);

        // Release
        vm.startPrank(beneficiary);
        vestingContract.release();
        vm.stopPrank();

        // Check final balances
        assertEq(token.balanceOf(beneficiary), DEPOSIT_AMOUNT);
        assertEq(token.balanceOf(address(vestingContract)), 0);
        assertEq(vestingContract.released(), DEPOSIT_AMOUNT);
    }
    
    function test_multiple_deposits_behavior() public {
        uint256 initialDeposit = 400 * 1e18;
        uint256 secondDeposit = 600 * 1e18;

        // Payer approves the total amount
        vm.startPrank(payer);
        token.approve(address(vestingContract), initialDeposit + secondDeposit);
        vm.stopPrank();
        
        // 1. Initial deposit
        vm.startPrank(payer);
        vestingContract.deposit(initialDeposit);
        vm.stopPrank();

        // 2. Warp forward a number of days
        uint256 daysToPass = VESTING_DURATION_DAYS / 4; // This will be 7
        vm.warp(vestingContract.start() + (daysToPass * 1 days));

        // Vested amount should be calculated based on days passed
        uint256 expectedVestedBefore = (initialDeposit * daysToPass) / VESTING_DURATION_DAYS;
        assertEq(vestingContract.vestedAmount(), expectedVestedBefore);

        // 3. Payer makes a second deposit
        vm.startPrank(payer);
        vestingContract.deposit(secondDeposit);
        vm.stopPrank();
        
        // 4. Check vested amount immediately after second deposit
        uint256 totalDeposited = initialDeposit + secondDeposit;
        uint256 expectedVestedAfter = (totalDeposited * daysToPass) / VESTING_DURATION_DAYS;
        assertEq(vestingContract.vestedAmount(), expectedVestedAfter);
    }
}
