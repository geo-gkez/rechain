import { ref, computed, markRaw } from 'vue'
import { defineStore } from 'pinia'
import { BrowserProvider, Contract } from 'ethers'
import { ABI } from '@/contracts/abi.js'

// Network configuration — reads from .env so the same code works for
// Anvil (local), Sepolia (testnet), or any other EVM chain.
const NETWORK = {
  chainId: import.meta.env.VITE_CHAIN_ID || '0x7A69',
  chainName: import.meta.env.VITE_CHAIN_NAME || 'Anvil Local',
  rpcUrls: [import.meta.env.VITE_RPC_URL || 'http://localhost:8545'],
  nativeCurrency: { name: 'Ether', symbol: 'ETH', decimals: 18 },
}

export const useWalletStore = defineStore('wallet', () => {
  const account = ref(null)
  const contract = ref(null)
  const error = ref(null)

  const isConnected = computed(() => account.value !== null)

  // Kept outside connect() so listeners can be registered exactly once.
  let listenersRegistered = false

  async function _buildContract(provider, contractAddress) {
    const signer = await provider.getSigner()
    contract.value = markRaw(new Contract(contractAddress, ABI, signer))
  }

  async function connect() {
    error.value = null
    if (!window.ethereum) {
      error.value = 'No Ethereum wallet detected. Install MetaMask or another EIP-1193 compatible wallet.'
      return
    }

    const contractAddress = import.meta.env.VITE_CONTRACT_ADDRESS
    if (!contractAddress) {
      error.value = 'VITE_CONTRACT_ADDRESS is not set in .env. Deploy the contract first.'
      return
    }

    try {
      // 1. Ask MetaMask for the user's accounts.
      const accounts = await window.ethereum.request({ method: 'eth_requestAccounts' })

      // 2. Switch to the target chain. If it's not in MetaMask yet, add it.
      try {
        await window.ethereum.request({
          method: 'wallet_switchEthereumChain',
          params: [{ chainId: NETWORK.chainId }],
        })
      } catch (switchError) {
        if (switchError.code === 4902) {
          // Chain not yet known to this MetaMask — add it.
          await window.ethereum.request({
            method: 'wallet_addEthereumChain',
            params: [NETWORK],
          })
        } else {
          throw switchError
        }
      }

      // 3. Build the ethers provider → signer → contract.
      const provider = new BrowserProvider(window.ethereum)
      await _buildContract(provider, contractAddress)
      account.value = accounts[0]

      // 4. Register MetaMask event listeners exactly once.
      if (!listenersRegistered) {
        listenersRegistered = true

        window.ethereum.on('accountsChanged', async (newAccounts) => {
          if (!newAccounts.length) {
            // User disconnected all accounts in MetaMask.
            disconnect()
            return
          }
          // Rebuild the contract with a fresh signer for the new account
          // so transactions are sent from the correct address.
          const updatedProvider = new BrowserProvider(window.ethereum)
          await _buildContract(updatedProvider, contractAddress)
          account.value = newAccounts[0]
        })

        // Reload on chain switch so the provider state stays consistent.
        window.ethereum.on('chainChanged', () => window.location.reload())
      }
    } catch (err) {
      error.value = err.message
    }
  }

  function disconnect() {
    account.value = null
    contract.value = null
  }

  return { account, isConnected, contract, error, connect, disconnect }
})
