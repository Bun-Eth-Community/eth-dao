'use client';

import { Card, CardContent, CardHeader, CardTitle, CardDescription } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { useState } from 'react';
import { useWriteContract, useWaitForTransactionReceipt } from 'wagmi';
import { parseEther } from 'viem';
import deployedContracts from '@bun-eth/contracts/deployedContracts';

const chainId = 31337;
const daoContract = deployedContracts[chainId].DAO;

export function CreateProposal() {
  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [amount, setAmount] = useState('');
  const [recipient, setRecipient] = useState('');

  const { writeContract, data: hash, isPending } = useWriteContract();
  const { isLoading: isConfirming } = useWaitForTransactionReceipt({ hash });

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    if (!name || !description || !amount || !recipient) {
      alert('Please fill in all fields');
      return;
    }

    try {
      writeContract({
        address: daoContract.address as `0x${string}`,
        abi: daoContract.abi,
        functionName: 'createProposal',
        args: [name, description, parseEther(amount), recipient as `0x${string}`],
      });
    } catch (error) {
      console.error('Error creating proposal:', error);
      alert('Failed to create proposal');
    }
  };

  const resetForm = () => {
    setName('');
    setDescription('');
    setAmount('');
    setRecipient('');
  };

  if (isConfirming) {
    resetForm();
  }

  return (
    <Card className="mt-6">
      <CardHeader>
        <CardTitle>Create New Proposal</CardTitle>
        <CardDescription>
          Submit a proposal to the DAO for funding. You must hold DAO tokens to create proposals.
        </CardDescription>
      </CardHeader>
      <CardContent>
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-sm font-medium mb-2">Proposal Name</label>
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Enter proposal name"
              className="w-full px-3 py-2 border rounded-md dark:bg-gray-800 dark:border-gray-700"
              required
            />
          </div>

          <div>
            <label className="block text-sm font-medium mb-2">Description *</label>
            <textarea
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Enter proposal description (required)"
              className="w-full px-3 py-2 border rounded-md dark:bg-gray-800 dark:border-gray-700 min-h-[100px]"
              required
            />
            <p className="text-xs text-muted-foreground mt-1">
              Description is required for all proposals
            </p>
          </div>

          <div>
            <label className="block text-sm font-medium mb-2">Amount (ETH)</label>
            <input
              type="number"
              step="0.01"
              value={amount}
              onChange={(e) => setAmount(e.target.value)}
              placeholder="0.0"
              className="w-full px-3 py-2 border rounded-md dark:bg-gray-800 dark:border-gray-700"
              required
            />
          </div>

          <div>
            <label className="block text-sm font-medium mb-2">Recipient Address</label>
            <input
              type="text"
              value={recipient}
              onChange={(e) => setRecipient(e.target.value)}
              placeholder="0x..."
              className="w-full px-3 py-2 border rounded-md dark:bg-gray-800 dark:border-gray-700"
              required
            />
          </div>

          <Button
            type="submit"
            disabled={isPending || isConfirming}
            className="w-full"
          >
            {isPending || isConfirming ? 'Creating Proposal...' : 'Create Proposal'}
          </Button>

          {hash && (
            <div className="mt-4 p-3 bg-green-100 dark:bg-green-900 rounded-md">
              <p className="text-sm text-green-800 dark:text-green-200">
                Proposal created! Transaction: {hash.slice(0, 10)}...{hash.slice(-8)}
              </p>
            </div>
          )}
        </form>
      </CardContent>
    </Card>
  );
}
