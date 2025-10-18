// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {Token} from "../src/Token.sol";
import {DAO_USDC} from "../src/DAO_USDC.sol";
import {MockUSDC} from "../src/MockUSDC.sol";

contract DAO_USDCTest is Test {
    Token public token;
    DAO_USDC public dao;
    MockUSDC public usdc;

    address public owner = address(this);
    address public investor1 = address(0x1);
    address public investor2 = address(0x2);
    address public investor3 = address(0x3);
    address public recipient = address(0x4);

    uint256 public constant INITIAL_SUPPLY = 1_000_000;
    uint256 public constant QUORUM = 500_000e18;
    uint256 public constant USDC_SUPPLY = 10_000_000;

    function setUp() public {
        // Deploy Token
        token = new Token("DAO Token", "DAOT", INITIAL_SUPPLY);

        // Deploy Mock USDC
        usdc = new MockUSDC(USDC_SUPPLY);

        // Deploy DAO_USDC
        dao = new DAO_USDC(token, QUORUM, address(usdc));

        // Fund DAO with USDC
        usdc.transfer(address(dao), 1_000_000e6); // 1 million USDC

        // Distribute tokens to investors
        token.transfer(investor1, 300_000e18);
        token.transfer(investor2, 300_000e18);
        token.transfer(investor3, 200_000e18);
    }

    function test_Deployment() public view {
        assertEq(address(dao.token()), address(token));
        assertEq(dao.quorum(), QUORUM);
        assertEq(dao.getDAOBalance(), 1_000_000e6);
    }

    function test_CreateProposal() public {
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description for proposal 1", 10_000e6, payable(recipient));

        (uint256 id, string memory name, string memory description, uint256 amount, address payable rec, int256 votes, bool finalized) = dao.proposals(1);

        assertEq(id, 1);
        assertEq(name, "Proposal 1");
        assertEq(description, "Description for proposal 1");
        assertEq(amount, 10_000e6);
        assertEq(rec, recipient);
        assertEq(votes, 0);
        assertEq(finalized, false);
    }

    function test_CreateProposalRequiresDescription() public {
        vm.prank(investor1);
        vm.expectRevert("description required");
        dao.createProposal("Proposal 1", "", 10_000e6, payable(recipient));
    }

    function test_Vote() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10_000e6, payable(recipient));

        // Vote on proposal
        vm.prank(investor1);
        dao.vote(1);

        (, , , , , int256 votes, ) = dao.proposals(1);
        assertEq(votes, 300_000e18);

        // Check hasVoted
        assertTrue(dao.hasVoted(investor1, 1));
    }

    function test_Downvote() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10_000e6, payable(recipient));

        // Downvote on proposal
        vm.prank(investor2);
        dao.downvote(1);

        (, , , , , int256 votes, ) = dao.proposals(1);
        assertEq(votes, -300_000e18);

        // Check hasVoted
        assertTrue(dao.hasVoted(investor2, 1));
    }

    function test_FinalizeProposal() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10_000e6, payable(recipient));

        // Vote to reach quorum
        vm.prank(investor1);
        dao.vote(1);

        vm.prank(investor2);
        dao.vote(1);

        // Finalize
        uint256 recipientBalanceBefore = dao.getPaymentTokenBalance(recipient);
        uint256 daoBalanceBefore = dao.getDAOBalance();

        vm.prank(investor1);
        dao.finalizeProposal(1);

        // Check proposal is finalized
        (, , , , , , bool finalized) = dao.proposals(1);
        assertTrue(finalized);

        // Check USDC transferred
        assertEq(dao.getPaymentTokenBalance(recipient), recipientBalanceBefore + 10_000e6);
        assertEq(dao.getDAOBalance(), daoBalanceBefore - 10_000e6);
    }

    function test_CannotFinalizeWithoutQuorum() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10_000e6, payable(recipient));

        // Vote but don't reach quorum
        vm.prank(investor3);
        dao.vote(1);

        // Try to finalize
        vm.prank(investor1);
        vm.expectRevert("must reach quorum to finalize proposal");
        dao.finalizeProposal(1);
    }

    function test_GetPaymentTokenBalance() public view {
        uint256 balance = dao.getPaymentTokenBalance(owner);
        // Owner should have initial USDC supply minus what was sent to DAO
        assertEq(balance, (USDC_SUPPLY * 1e6) - 1_000_000e6);
    }

    function test_VotesWithDownvotes() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10_000e6, payable(recipient));

        // Mixed voting
        vm.prank(investor1);
        dao.vote(1); // +300k

        vm.prank(investor2);
        dao.vote(1); // +300k

        vm.prank(investor3);
        dao.downvote(1); // -200k

        // Net votes should be 400k (still below quorum of 500k)
        (, , , , , int256 votes, ) = dao.proposals(1);
        assertEq(votes, 400_000e18);

        // Should not be able to finalize (400k < 500k quorum)
        vm.prank(investor1);
        vm.expectRevert("must reach quorum to finalize proposal");
        dao.finalizeProposal(1);
    }
}
