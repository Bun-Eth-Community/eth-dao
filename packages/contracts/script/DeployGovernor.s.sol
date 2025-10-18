// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {GovernanceToken} from "../src/GovernanceToken.sol";
import {DAOGovernor} from "../src/DAOGovernor.sol";
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";

contract DeployGovernorScript is Script {
    function run() external returns (GovernanceToken, TimelockController, DAOGovernor) {
        console.log("");
        console.log("==================================");
        console.log("   DEPLOYING OPENZEPPELIN DAO");
        console.log("==================================");
        console.log("");

        console.log("Configuration:");
        console.log("  Deployer:   %s", msg.sender);
        console.log("  Chain ID:   %s", block.chainid);
        console.log("  Block:      %s", block.number);
        console.log("");

        vm.startBroadcast();

        // Deploy Governance Token
        console.log("Deploying GovernanceToken...");
        GovernanceToken token = new GovernanceToken("Governance Token", "GOV", 1_000_000);
        console.log("  Token deployed at: %s", address(token));
        console.log("  Total Supply: %s", token.totalSupply());

        // Delegate voting power to deployer
        console.log("");
        console.log("Delegating voting power to deployer...");
        token.delegate(msg.sender);
        console.log("  Voting power: %s", token.getVotes(msg.sender));

        // Deploy Timelock
        console.log("");
        console.log("Deploying TimelockController...");
        uint256 minDelay = 2 days; // Minimum delay for execution
        address[] memory proposers = new address[](1);
        address[] memory executors = new address[](1);
        proposers[0] = address(0); // Anyone can propose (will be governed by the Governor)
        executors[0] = address(0); // Anyone can execute (after timelock)

        TimelockController timelock = new TimelockController(
            minDelay,
            proposers,
            executors,
            msg.sender // Admin (should be renounced after setup)
        );
        console.log("  Timelock deployed at: %s", address(timelock));
        console.log("  Min Delay: %s seconds", minDelay);

        // Deploy Governor
        console.log("");
        console.log("Deploying DAOGovernor...");
        uint48 votingDelay = 1; // 1 block
        uint32 votingPeriod = 50400; // 1 week (assuming 12 second blocks)
        uint256 quorumPercentage = 4; // 4% of total supply

        DAOGovernor governor = new DAOGovernor(
            token,
            timelock,
            votingDelay,
            votingPeriod,
            quorumPercentage
        );
        console.log("  Governor deployed at: %s", address(governor));
        console.log("  Voting Delay: %s blocks", votingDelay);
        console.log("  Voting Period: %s blocks", votingPeriod);
        console.log("  Quorum: %s%%", quorumPercentage);

        // Grant timelock roles to governor
        console.log("");
        console.log("Setting up Timelock roles...");
        bytes32 proposerRole = timelock.PROPOSER_ROLE();
        bytes32 executorRole = timelock.EXECUTOR_ROLE();
        bytes32 adminRole = timelock.DEFAULT_ADMIN_ROLE();

        timelock.grantRole(proposerRole, address(governor));
        timelock.grantRole(executorRole, address(0)); // Anyone can execute

        console.log("  Proposer role granted to Governor");
        console.log("  Executor role granted to public");

        // Optionally revoke admin role from deployer (uncomment in production)
        // timelock.revokeRole(adminRole, msg.sender);
        // console.log("  Admin role revoked from deployer");

        vm.stopBroadcast();

        console.log("");
        console.log("==================================");
        console.log("   DEPLOYMENT SUCCESSFUL");
        console.log("==================================");
        console.log("");

        console.log("Contract Addresses:");
        console.log("  GovernanceToken: %s", address(token));
        console.log("  TimelockController: %s", address(timelock));
        console.log("  DAOGovernor: %s", address(governor));
        console.log("");

        console.log("Next Steps:");
        console.log("  1. Delegate voting power to token holders");
        console.log("  2. Create proposals via governor.propose()");
        console.log("  3. Vote on proposals during voting period");
        console.log("  4. Queue successful proposals");
        console.log("  5. Execute after timelock delay");
        console.log("");

        console.log("Governance Parameters:");
        console.log("  Quorum: %s tokens", governor.quorum(block.number));
        console.log("  Voting Delay: %s blocks", governor.votingDelay());
        console.log("  Voting Period: %s blocks", governor.votingPeriod());
        console.log("");

        if (block.chainid != 31_337) {
            console.log("Testnet Deployment - Verify on Etherscan:");
            console.log("  forge verify-contract %s GovernanceToken --chain-id %s", address(token), block.chainid);
            console.log("  forge verify-contract %s TimelockController --chain-id %s", address(timelock), block.chainid);
            console.log("  forge verify-contract %s DAOGovernor --chain-id %s", address(governor), block.chainid);
            console.log("");
        }

        return (token, timelock, governor);
    }
}
