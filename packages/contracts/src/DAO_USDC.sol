// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Token.sol";

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address recipient, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
}

contract DAO_USDC {
    address public owner;
    Token public token;
    uint256 public quorum;
    IERC20 public paymentToken;

    struct Proposal {
        uint256 id;
        string name;
        string description;
        uint256 amount;
        address payable recipient;
        int256 votes;
        bool finalized;
    }

    uint256 public proposalCount;
    mapping(uint256 => Proposal) public proposals;

    mapping(address => mapping(uint256 => bool)) public votes;

    event Propose(
        uint256 id,
        uint256 amount,
        address recipient,
        address creator
    );
    event Vote(uint256 id, address investor);
    event Downvote(uint256 id, address investor);
    event Finalize(uint256 id);

    constructor(Token _token, uint256 _quorum, address _paymentToken) {
        owner = msg.sender;
        token = _token;
        quorum = _quorum;
        paymentToken = IERC20(_paymentToken);
    }

    modifier onlyInvestor() {
        require(
            token.balanceOf(msg.sender) > 0,
            "must be token holder"
        );
        _;
    }

    // Create proposal
    function createProposal(
        string memory _name,
        string memory _description,
        uint256 _amount,
        address payable _recipient
    ) external onlyInvestor {
        require(paymentToken.balanceOf(address(this)) >= _amount, "insufficient DAO balance");
        require(bytes(_description).length > 0, "description required");

        proposalCount++;

        proposals[proposalCount] = Proposal(
            proposalCount,
            _name,
            _description,
            _amount,
            _recipient,
            0,
            false
        );

        emit Propose(
            proposalCount,
            _amount,
            _recipient,
            msg.sender
        );
    }

    // Vote on proposal
    function vote(uint256 _id) external onlyInvestor {
        // Fetch proposal from mapping by id
        Proposal storage proposal = proposals[_id];

        // Don't let investors vote twice
        require(!votes[msg.sender][_id], "already voted");

        // update votes
        proposal.votes += int256(token.balanceOf(msg.sender));

        // Track that user has voted
        votes[msg.sender][_id] = true;

        // Emit an event
        emit Vote(_id, msg.sender);
    }

    // Downvote on proposal
    function downvote(uint256 _id) external onlyInvestor {
        // Fetch proposal from mapping by id
        Proposal storage proposal = proposals[_id];

        // Don't let investors vote twice
        require(!votes[msg.sender][_id], "already voted");

        // update votes
        proposal.votes -= int256(token.balanceOf(msg.sender));

        // Track that user has voted
        votes[msg.sender][_id] = true;

        // Emit an event
        emit Downvote(_id, msg.sender);
    }

    // Finalize proposal & transfer funds
    function finalizeProposal(uint256 _id) external onlyInvestor {
        // Fetch proposal from mapping by id
        Proposal storage proposal = proposals[_id];

        // Ensure proposal is not already finalized
        require(proposal.finalized == false, "proposal already finalized");

        // Mark proposal as finalized
        proposal.finalized = true;

        // Check that proposal has enough votes
        require(proposal.votes >= int256(quorum), "must reach quorum to finalize proposal");

        // Check that the contract has enough payment tokens
        require(paymentToken.balanceOf(address(this)) >= proposal.amount, "insufficient contract balance");

        // Transfer the payment tokens to recipient
        bool sent = paymentToken.transfer(proposal.recipient, proposal.amount);
        require(sent, "transfer failed");

        // Emit event
        emit Finalize(_id);
    }

    // Helper function to check if user has voted
    function hasVoted(address _voter, uint256 _proposalId) external view returns (bool) {
        return votes[_voter][_proposalId];
    }

    // Get payment token balance of an account
    function getPaymentTokenBalance(address account) public view returns (uint256) {
        return paymentToken.balanceOf(account);
    }

    // Get DAO's payment token balance
    function getDAOBalance() public view returns (uint256) {
        return paymentToken.balanceOf(address(this));
    }
}
