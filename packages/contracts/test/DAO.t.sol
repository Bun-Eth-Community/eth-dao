// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {Token} from "../src/Token.sol";
import {DAO} from "../src/DAO.sol";

contract DAOTest is Test {
    Token public token;
    DAO public dao;

    address public owner = address(this);
    address public investor1 = address(0x1);
    address public investor2 = address(0x2);
    address public investor3 = address(0x3);
    address public recipient = address(0x4);

    uint256 public constant INITIAL_SUPPLY = 1_000_000;
    uint256 public constant QUORUM = 500_000e18;

    function setUp() public {
        // Deploy Token
        token = new Token("DAO Token", "DAOT", INITIAL_SUPPLY);

        // Deploy DAO
        dao = new DAO(token, QUORUM);

        // Fund DAO with ETH
        vm.deal(address(dao), 100 ether);

        // Distribute tokens to investors
        token.transfer(investor1, 300_000e18);
        token.transfer(investor2, 300_000e18);
        token.transfer(investor3, 200_000e18);
    }

    function test_Deployment() public view {
        assertEq(address(dao.token()), address(token));
        assertEq(dao.quorum(), QUORUM);
        assertEq(address(dao).balance, 100 ether);
    }

    function test_CreateProposal() public {
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description for proposal 1", 10 ether, payable(recipient));

        (uint256 id, string memory name, string memory description, uint256 amount, address payable rec, int256 votes, bool finalized) = dao.proposals(1);

        assertEq(id, 1);
        assertEq(name, "Proposal 1");
        assertEq(description, "Description for proposal 1");
        assertEq(amount, 10 ether);
        assertEq(rec, recipient);
        assertEq(votes, 0);
        assertEq(finalized, false);
    }

    function test_CreateProposalRequiresDescription() public {
        vm.prank(investor1);
        vm.expectRevert("description required");
        dao.createProposal("Proposal 1", "", 10 ether, payable(recipient));
    }

    function test_CreateProposalRequiresTokenHolder() public {
        vm.prank(address(0x5)); // Non-token holder
        vm.expectRevert("must be token holder");
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));
    }

    function test_Vote() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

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
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

        // Downvote on proposal
        vm.prank(investor2);
        dao.downvote(1);

        (, , , , , int256 votes, ) = dao.proposals(1);
        assertEq(votes, -300_000e18);

        // Check hasVoted
        assertTrue(dao.hasVoted(investor2, 1));
    }

    function test_CannotVoteTwice() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

        // Vote
        vm.prank(investor1);
        dao.vote(1);

        // Try to vote again
        vm.prank(investor1);
        vm.expectRevert("already voted");
        dao.vote(1);
    }

    function test_CannotDownvoteAfterVote() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

        // Vote
        vm.prank(investor1);
        dao.vote(1);

        // Try to downvote
        vm.prank(investor1);
        vm.expectRevert("already voted");
        dao.downvote(1);
    }

    function test_FinalizeProposal() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

        // Vote to reach quorum (investor1 + investor2 = 600k tokens > 500k quorum)
        vm.prank(investor1);
        dao.vote(1);

        vm.prank(investor2);
        dao.vote(1);

        // Finalize
        uint256 recipientBalanceBefore = recipient.balance;

        vm.prank(investor1);
        dao.finalizeProposal(1);

        // Check proposal is finalized
        (, , , , , , bool finalized) = dao.proposals(1);
        assertTrue(finalized);

        // Check funds transferred
        assertEq(recipient.balance, recipientBalanceBefore + 10 ether);
    }

    function test_CannotFinalizeWithoutQuorum() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

        // Vote but don't reach quorum (only investor3 = 200k tokens < 500k quorum)
        vm.prank(investor3);
        dao.vote(1);

        // Try to finalize
        vm.prank(investor1);
        vm.expectRevert("must reach quorum to finalize proposal");
        dao.finalizeProposal(1);
    }

    function test_CannotFinalizeTwice() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

        // Vote to reach quorum
        vm.prank(investor1);
        dao.vote(1);

        vm.prank(investor2);
        dao.vote(1);

        // Finalize
        vm.prank(investor1);
        dao.finalizeProposal(1);

        // Try to finalize again
        vm.prank(investor1);
        vm.expectRevert("proposal already finalized");
        dao.finalizeProposal(1);
    }

    function test_VotesCanCancelOut() public {
        // Create proposal
        vm.prank(investor1);
        dao.createProposal("Proposal 1", "Description", 10 ether, payable(recipient));

        // investor1 votes (300k)
        vm.prank(investor1);
        dao.vote(1);

        // investor2 downvotes (-300k)
        vm.prank(investor2);
        dao.downvote(1);

        // investor3 votes (200k)
        vm.prank(investor3);
        dao.vote(1);

        // Net votes should be 200k (not enough for quorum)
        (, , , , , int256 votes, ) = dao.proposals(1);
        assertEq(votes, 200_000e18);

        // Should not be able to finalize
        vm.prank(investor1);
        vm.expectRevert("must reach quorum to finalize proposal");
        dao.finalizeProposal(1);
    }
}
