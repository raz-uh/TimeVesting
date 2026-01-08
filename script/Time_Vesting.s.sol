// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "src/Time_Vesting.sol";
import "openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";

// Mock ERC20 token for testing
contract MockERC20 is ERC20 {
    constructor() ERC20("Mock Token", "MTK") {}

    function mint(address to, uint256 amount) public {
        _mint(to, amount);
    }
}

contract TimeVestingScript is Script {
    function run() external {
        vm.startBroadcast();

        // Use environment variables if set, otherwise use defaults for testing
        address tokenAddress;
        address beneficiary;
        address payer;
        uint256 durationDays;

        // Try to get from env, fallback to defaults
        try vm.envAddress("TOKEN_ADDRESS") returns (address addr) {
            tokenAddress = addr;
        } catch {
            // Deploy mock token for testing
            MockERC20 mockToken = new MockERC20();
            tokenAddress = address(mockToken);
        }

        try vm.envAddress("BENEFICIARY") returns (address addr) {
            beneficiary = addr;
        } catch {
            beneficiary = address(0x123); // Default beneficiary
        }

        try vm.envAddress("PAYER") returns (address addr) {
            payer = addr;
        } catch {
            payer = msg.sender; // Default to deployer
        }

        try vm.envUint("DURATION_DAYS") returns (uint256 val) {
            durationDays = val;
        } catch {
            durationDays = 30; // Default 30 days
        }

        TimeVesting vesting = new TimeVesting(
            tokenAddress,
            beneficiary,
            payer,
            durationDays
        );

        console.log("TimeVesting deployed at:", address(vesting));
        console.log("Token:", tokenAddress);
        console.log("Beneficiary:", beneficiary);
        console.log("Payer:", payer);
        console.log("Duration:", durationDays, "days");

        vm.stopBroadcast();
    }
}