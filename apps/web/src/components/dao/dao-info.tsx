'use client';

import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { useAccount, useReadContract } from 'wagmi';
import { formatEther } from 'viem';
import deployedContracts from '@bun-eth/contracts/deployedContracts';

const chainId = 31337;
const daoContract = deployedContracts[chainId].DAO;
const tokenContract = deployedContracts[chainId].Token;

export function DAOInfo() {
  const { address } = useAccount();

  const { data: quorum } = useReadContract({
    address: daoContract.address as `0x${string}`,
    abi: daoContract.abi,
    functionName: 'quorum',
  });

  const { data: daoBalance } = useReadContract({
    address: daoContract.address as `0x${string}`,
    abi: [],
    functionName: 'balance',
  });

  const { data: tokenBalance } = useReadContract({
    address: tokenContract.address as `0x${string}`,
    abi: tokenContract.abi,
    functionName: 'balanceOf',
    args: address ? [address] : undefined,
  });

  const { data: proposalCount } = useReadContract({
    address: daoContract.address as `0x${string}`,
    abi: daoContract.abi,
    functionName: 'proposalCount',
  });

  return (
    <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="text-sm font-medium text-muted-foreground">
            Your Tokens
          </CardTitle>
        </CardHeader>
        <CardContent>
          <p className="text-2xl font-bold">
            {tokenBalance ? formatEther(tokenBalance as bigint) : '0'}
          </p>
          <p className="text-xs text-muted-foreground mt-1">DAOT</p>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="text-sm font-medium text-muted-foreground">
            Quorum
          </CardTitle>
        </CardHeader>
        <CardContent>
          <p className="text-2xl font-bold">
            {quorum ? formatEther(quorum as bigint) : '0'}
          </p>
          <p className="text-xs text-muted-foreground mt-1">DAOT Required</p>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="text-sm font-medium text-muted-foreground">
            DAO Treasury
          </CardTitle>
        </CardHeader>
        <CardContent>
          <p className="text-2xl font-bold">{daoBalance ? formatEther(daoBalance as bigint) : '0'}</p>
          <p className="text-xs text-muted-foreground mt-1">ETH</p>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="text-sm font-medium text-muted-foreground">
            Total Proposals
          </CardTitle>
        </CardHeader>
        <CardContent>
          <p className="text-2xl font-bold">{proposalCount?.toString() || '0'}</p>
          <p className="text-xs text-muted-foreground mt-1">Active</p>
        </CardContent>
      </Card>
    </div>
  );
}
