'use client';

import { Card } from '@/components/ui/card';
import { WalletConnect } from '@/components/wallet-connect';
import { NetworksDropdown } from '@bun-eth/components';
import { useAccount } from 'wagmi';
import { CreateProposal } from '@/components/dao/create-proposal';
import { ProposalsList } from '@/components/dao/proposals-list';
import { DAOInfo } from '@/components/dao/dao-info';
import { useState } from 'react';

export default function DAOPage() {
  const { isConnected } = useAccount();
  const [activeTab, setActiveTab] = useState<'proposals' | 'create'>('proposals');

  return (
    <main className="min-h-screen p-8 bg-gradient-to-b from-gray-50 to-white dark:from-gray-900 dark:to-gray-800">
      <div className="max-w-7xl mx-auto space-y-8">
        {/* Header */}
        <div className="flex justify-between items-center">
          <div>
            <h1 className="text-5xl font-bold bg-gradient-to-r from-blue-600 to-purple-600 bg-clip-text text-transparent">
              DAO Governance
            </h1>
            <p className="text-gray-600 dark:text-gray-400 mt-2">
              Create and vote on proposals with your DAO tokens
            </p>
          </div>
          <div className="flex items-center gap-3">
            <NetworksDropdown />
            <WalletConnect />
          </div>
        </div>

        {!isConnected ? (
          <Card className="p-12 text-center">
            <p className="text-lg text-muted-foreground mb-4">
              Connect your wallet to participate in the DAO
            </p>
            <div className="flex justify-center">
              <WalletConnect />
            </div>
          </Card>
        ) : (
          <>
            {/* DAO Info */}
            <DAOInfo />

            {/* Navigation Tabs */}
            <div className="flex border-b border-gray-200 dark:border-gray-700">
              <button
                onClick={() => setActiveTab('proposals')}
                className={`px-6 py-3 font-medium transition-colors ${
                  activeTab === 'proposals'
                    ? 'border-b-2 border-blue-600 text-blue-600'
                    : 'text-gray-600 dark:text-gray-400 hover:text-gray-900 dark:hover:text-gray-100'
                }`}
              >
                Proposals
              </button>
              <button
                onClick={() => setActiveTab('create')}
                className={`px-6 py-3 font-medium transition-colors ${
                  activeTab === 'create'
                    ? 'border-b-2 border-blue-600 text-blue-600'
                    : 'text-gray-600 dark:text-gray-400 hover:text-gray-900 dark:hover:text-gray-100'
                }`}
              >
                Create Proposal
              </button>
            </div>

            {/* Content */}
            {activeTab === 'proposals' ? <ProposalsList /> : <CreateProposal />}
          </>
        )}
      </div>
    </main>
  );
}
