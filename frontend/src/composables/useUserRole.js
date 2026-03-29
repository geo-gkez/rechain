import { ref, watch } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'

// Mirrors the Role enum order from DataTypes.sol
export const Role = {
  USER: 0,
  GREEN_POINT: 1,
  TRANSPORTER: 2,
  RECYCLING_UNIT: 3,
  ENV_CONTROLLER: 4,
  ADMIN: 5,
}

export const ROLE_LABELS = {
  [Role.USER]: 'User',
  [Role.GREEN_POINT]: 'Green Point',
  [Role.TRANSPORTER]: 'Transporter',
  [Role.RECYCLING_UNIT]: 'Recycling Unit',
  [Role.ENV_CONTROLLER]: 'Env. Controller',
  [Role.ADMIN]: 'Admin',
}

export function useUserRole() {
  const wallet = useWalletStore()
  const role = ref(null)
  const roleLabel = ref(null)
  const isLoading = ref(false)

  async function fetchRole() {
    if (!wallet.isConnected || !wallet.contract) {
      role.value = null
      roleLabel.value = null
      return
    }
    isLoading.value = true
    try {
        console.log('Fetching role for account:', wallet.account)
      const user = await wallet.contract.getUser(wallet.account)
      console.log('User data from contract:', user)
      // ethAddress == address(0) means not registered
      if (user.ethAddress === '0x0000000000000000000000000000000000000000') {
        role.value = null
        roleLabel.value = 'Not registered'
      } else {
        role.value = Number(user.role)
        roleLabel.value = ROLE_LABELS[role.value] ?? 'Unknown'
      }
    } catch {
      role.value = null
      roleLabel.value = null
    } finally {
      isLoading.value = false
    }
  }

  // Re-fetch whenever the connected account changes.
  watch(() => wallet.account, fetchRole, { immediate: true })

  return { role, roleLabel, isLoading, fetchRole }
}
