'use client';

import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { useAccount, useReadContract, useWriteContract, useWaitForTransactionReceipt, useBalance } from 'wagmi';
import { formatEther } from 'viem';
import deployedContracts from '@bun-eth/contracts/deployedContracts';
import { useEffect, useState } from 'react';

const chainId = 31337;
const daoContract = deployedContracts[chainId].DAO;

interface Proposal {
  id: bigint;
  name: string;
  description: string;
  amount: bigint;
  recipient: `0x${string}`;
  votes: bigint;
  finalized: boolean;
}

export function ProposalsList() {
  const { address } = useAccount();
  const [proposals, setProposals] = useState<Proposal[]>([]);

  const { data: proposalCount } = useReadContract({
    address: daoContract.address as `0x${string}`,
    abi: daoContract.abi,
    functionName: 'proposalCount',
  });

  const { data: quorum } = useReadContract({
    address: daoContract.address as `0x${string}`,
    abi: daoContract.abi,
    functionName: 'quorum',
  });

  const { writeContract, data: hash } = useWriteContract();
  const { isLoading: isConfirming } = useWaitForTransactionReceipt({ hash });

  // Fetch all proposals
  useEffect(() => {
    const fetchProposals = async () => {
      if (!proposalCount) return;

      const proposalsData: Proposal[] = [];
      const count = Number(proposalCount);

      for (let i = 1; i <= count; i++) {
        try {
          const response = await fetch(`http://localhost:3002`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              jsonrpc: '2.0',
              method: 'eth_call',
              params: [
                {
                  to: daoContract.address,
                  data: `0x013cf08b${i.toString(16).padStart(64, '0')}`, // proposals(uint256)
                },
                'latest',
              ],
              id: 1,
            }),
          });

          const result = await response.json();
          if (result.result) {
            const data = result.result.slice(2);
            const id = BigInt('0x' + data.slice(0, 64));
            const nameOffset = BigInt('0x' + data.slice(64, 128)) * 2n;
            const descOffset = BigInt('0x' + data.slice(128, 192)) * 2n;
            const amount = BigInt('0x' + data.slice(192, 256));
            const recipient = ('0x' + data.slice(280, 320)) as `0x${string}`;
            const votes = BigInt.asIntN(256, BigInt('0x' + data.slice(320, 384)));
            const finalized = data.slice(384, 448) !== '0'.repeat(64);

            // Parse name string
            const nameLength = parseInt(data.slice(Number(nameOffset), Number(nameOffset) + 64), 16);
            const nameHex = data.slice(Number(nameOffset) + 64, Number(nameOffset) + 64 + nameLength * 2);
            const name = Buffer.from(nameHex, 'hex').toString('utf8');

            // Parse description string
            const descLength = parseInt(data.slice(Number(descOffset), Number(descOffset) + 64), 16);
            const descHex = data.slice(Number(descOffset) + 64, Number(descOffset) + 64 + descLength * 2);
            const description = Buffer.from(descHex, 'hex').toString('utf8');

            proposalsData.push({
              id,
              name,
              description,
              amount,
              recipient,
              votes,
              finalized,
            });
          }
        } catch (error) {
          console.error(`Error fetching proposal ${i}:`, error);
        }
      }

      setProposals(proposalsData);
    };

    fetchProposals();
  }, [proposalCount, isConfirming]);

  const handleVote = (proposalId: bigint) => {
    writeContract({
      address: daoContract.address as `0x${string}`,
      abi: daoContract.abi,
      functionName: 'vote',
      args: [proposalId],
    });
  };

  const handleDownvote = (proposalId: bigint) => {
    writeContract({
      address: daoContract.address as `0x${string}`,
      abi: daoContract.abi,
      functionName: 'downvote',
      args: [proposalId],
    });
  };

  const handleFinalize = (proposalId: bigint) => {
    writeContract({
      address: daoContract.address as `0x${string}`,
      abi: daoContract.abi,
      functionName: 'finalizeProposal',
      args: [proposalId],
    });
  };

  if (!proposals.length) {
    return (
      <Card className="mt-6">
        <CardContent className="py-12 text-center">
          <p className="text-muted-foreground">No proposals yet. Create the first one!</p>
        </CardContent>
      </Card>
    );
  }

  return (
    <div className="mt-6 space-y-4">
      {proposals.map((proposal) => (
        <ProposalCard
          key={proposal.id.toString()}
          proposal={proposal}
          quorum={quorum as bigint}
          userAddress={address}
          onVote={() => handleVote(proposal.id)}
          onDownvote={() => handleDownvote(proposal.id)}
          onFinalize={() => handleFinalize(proposal.id)}
          isConfirming={isConfirming}
        />
      ))}
    </div>
  );
}

function ProposalCard({
  proposal,
  quorum,
  userAddress,
  onVote,
  onDownvote,
  onFinalize,
  isConfirming,
}: {
  proposal: Proposal;
  quorum: bigint;
  userAddress?: `0x${string}`;
  onVote: () => void;
  onDownvote: () => void;
  onFinalize: () => void;
  isConfirming: boolean;
}) {
  const { data: hasVoted } = useReadContract({
    address: daoContract.address as `0x${string}`,
    abi: daoContract.abi,
    functionName: 'hasVoted',
    args: userAddress ? [userAddress, proposal.id] : undefined,
  });

  const { data: recipientBalance } = useBalance({
    address: proposal.recipient,
  });

  const votesNum = Number(proposal.votes);
  const quorumNum = Number(quorum);
  const hasReachedQuorum = votesNum >= quorumNum;

  return (
    <Card>
      <CardHeader>
        <div className="flex justify-between items-start">
          <div className="flex-1">
            <div className="flex items-center gap-3">
              <CardTitle>{proposal.name}</CardTitle>
              <span
                className={`px-2 py-1 text-xs rounded-full ${
                  proposal.finalized
                    ? 'bg-green-100 text-green-800 dark:bg-green-900 dark:text-green-200'
                    : hasReachedQuorum
                      ? 'bg-blue-100 text-blue-800 dark:bg-blue-900 dark:text-blue-200'
                      : 'bg-yellow-100 text-yellow-800 dark:bg-yellow-900 dark:text-yellow-200'
                }`}
              >
                {proposal.finalized ? 'Approved' : hasReachedQuorum ? 'Ready to Finalize' : 'In Progress'}
              </span>
            </div>
            <p className="text-sm text-muted-foreground mt-2">{proposal.description}</p>
          </div>
        </div>
      </CardHeader>
      <CardContent>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-4">
          <div>
            <p className="text-xs text-muted-foreground">Amount</p>
            <p className="font-bold">{formatEther(proposal.amount)} ETH</p>
          </div>
          <div>
            <p className="text-xs text-muted-foreground">Recipient</p>
            <p className="font-mono text-sm">
              {proposal.recipient.slice(0, 6)}...{proposal.recipient.slice(-4)}
            </p>
          </div>
          <div>
            <p className="text-xs text-muted-foreground">Recipient Balance</p>
            <p className="font-bold">
              {recipientBalance ? `${Number(formatEther(recipientBalance.value)).toFixed(4)} ETH` : '0 ETH'}
            </p>
          </div>
          <div>
            <p className="text-xs text-muted-foreground">Votes</p>
            <p className="font-bold">
              {formatEther(proposal.votes)} / {formatEther(quorum)}
            </p>
            <div className="w-full bg-gray-200 dark:bg-gray-700 rounded-full h-2 mt-1">
              <div
                className={`h-2 rounded-full ${
                  hasReachedQuorum ? 'bg-green-600' : 'bg-blue-600'
                }`}
                style={{
                  width: `${Math.min((votesNum / quorumNum) * 100, 100)}%`,
                }}
              />
            </div>
          </div>
        </div>

        <div className="flex gap-2">
          {!proposal.finalized && !hasVoted && (
            <>
              <Button
                onClick={onVote}
                disabled={isConfirming}
                variant="default"
                size="sm"
              >
                Vote
              </Button>
              <Button
                onClick={onDownvote}
                disabled={isConfirming}
                variant="destructive"
                size="sm"
              >
                Downvote
              </Button>
            </>
          )}
          {!proposal.finalized && hasVoted && (
            <p className="text-sm text-muted-foreground">You have already voted on this proposal</p>
          )}
          {!proposal.finalized && hasReachedQuorum && (
            <Button
              onClick={onFinalize}
              disabled={isConfirming}
              variant="default"
              size="sm"
              className="ml-auto"
            >
              Finalize Proposal
            </Button>
          )}
        </div>
      </CardContent>
    </Card>
  );
}
