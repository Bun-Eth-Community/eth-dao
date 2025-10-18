/**
 * Deployed contracts registry
 * This file contains the deployed DAO contracts for local development
 *
 * Structure:
 * {
 *   [chainId]: {
 *     [contractName]: {
 *       address: "0x...",
 *       abi: [...]
 *     }
 *   }
 * }
 */

import TokenAbi from "./out/Token.sol/Token.json";
import DaoAbi from "./out/DAO.sol/DAO.json";
import DaoUsdcAbi from "./out/DAO_USDC.sol/DAO_USDC.json";
import MockUsdcAbi from "./out/MockUSDC.sol/MockUSDC.json";

export default {
  31337: {
    Token: {
      address: "0x610178dA211FEF7D417bC0e6FeD39F05609AD788",
      abi: TokenAbi.abi,
    },
    DAO: {
      address: "0xB7f8BC63BbcaD18155201308C8f3540b07f84F5e",
      abi: DaoAbi.abi,
    },
    DAO_USDC: {
      address: "0x9A676e781A523b5d0C0e43731313A708CB607508",
      abi: DaoUsdcAbi.abi,
    },
    MockUSDC: {
      address: "0x0DCd1Bf9A1b36cE34237eEaFef220932846BCD82",
      abi: MockUsdcAbi.abi,
    },
  },
} as const;
