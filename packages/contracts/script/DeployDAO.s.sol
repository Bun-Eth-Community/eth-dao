// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {Token} from "../src/Token.sol";
import {DAO} from "../src/DAO.sol";
import {DAO_USDC} from "../src/DAO_USDC.sol";
import {MockUSDC} from "../src/MockUSDC.sol";

contract DeployDAOScript is Script {
    function run() external returns (Token, DAO, DAO_USDC, MockUSDC) {
        console.log("");
        console.log("==================================");
        console.log("   STARTING DAO DEPLOYMENT");
        console.log("==================================");
        console.log("");

        console.log("Configuration:");
        console.log("  Deployer:   %s", msg.sender);
        console.log("  Chain ID:   %s", block.chainid);
        console.log("  Block:      %s", block.number);
        console.log("");

        vm.startBroadcast();

        // Deploy Token
        console.log("Deploying Token contract...");
        Token token = new Token("DAO Token", "DAOT", 1_000_000);
        console.log("  Token deployed at: %s", address(token));
        console.log("  Total Supply: %s", token.totalSupply());

        // Deploy DAO with 50% quorum (500,000 tokens)
        console.log("");
        console.log("Deploying DAO contract...");
        uint256 quorum = 500_000e18;
        DAO dao = new DAO(token, quorum);
        console.log("  DAO deployed at: %s", address(dao));
        console.log("  Quorum: %s", quorum);

        // Fund DAO with some ETH
        console.log("");
        console.log("Funding DAO with ETH...");
        (bool sent,) = payable(address(dao)).call{value: 100 ether}("");
        require(sent, "Failed to fund DAO");
        console.log("  DAO balance: %s ETH", address(dao).balance);

        // Deploy Mock USDC
        console.log("");
        console.log("Deploying MockUSDC contract...");
        MockUSDC usdc = new MockUSDC(10_000_000); // 10 million USDC
        console.log("  MockUSDC deployed at: %s", address(usdc));
        console.log("  Total Supply: %s", usdc.totalSupply());

        // Deploy DAO_USDC
        console.log("");
        console.log("Deploying DAO_USDC contract...");
        DAO_USDC daoUsdc = new DAO_USDC(token, quorum, address(usdc));
        console.log("  DAO_USDC deployed at: %s", address(daoUsdc));
        console.log("  Quorum: %s", quorum);

        // Fund DAO_USDC with USDC
        console.log("");
        console.log("Funding DAO_USDC with USDC...");
        usdc.transfer(address(daoUsdc), 1_000_000e6); // 1 million USDC
        console.log("  DAO_USDC balance: %s USDC", daoUsdc.getDAOBalance());

        vm.stopBroadcast();

        console.log("");
        console.log("==================================");
        console.log("   DEPLOYMENT SUCCESSFUL");
        console.log("==================================");
        console.log("");

        console.log("Contract Addresses:");
        console.log("  Token:       %s", address(token));
        console.log("  DAO:         %s", address(dao));
        console.log("  DAO_USDC:    %s", address(daoUsdc));
        console.log("  MockUSDC:    %s", address(usdc));
        console.log("");

        console.log("Token Distribution:");
        console.log("  Deployer: %s DAOT", token.balanceOf(msg.sender));
        console.log("");

        console.log("DAO Balances:");
        console.log("  DAO ETH:         %s", address(dao).balance);
        console.log("  DAO_USDC USDC:   %s", daoUsdc.getDAOBalance());
        console.log("");

        console.log("Next Steps:");
        console.log("  1. Distribute DAO tokens to investors");
        console.log("  2. Create proposals via createProposal()");
        console.log("  3. Vote on proposals via vote() or downvote()");
        console.log("  4. Finalize proposals that reach quorum");
        console.log("");

        if (block.chainid != 31_337) {
            console.log("Testnet Deployment - Verify on Etherscan:");
            console.log("  forge verify-contract %s Token --chain-id %s", address(token), block.chainid);
            console.log("  forge verify-contract %s DAO --chain-id %s", address(dao), block.chainid);
            console.log("  forge verify-contract %s DAO_USDC --chain-id %s", address(daoUsdc), block.chainid);
            console.log("  forge verify-contract %s MockUSDC --chain-id %s", address(usdc), block.chainid);
            console.log("");
        }

        return (token, dao, daoUsdc, usdc);
    }
}
