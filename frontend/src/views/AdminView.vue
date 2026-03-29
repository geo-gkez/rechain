<script setup>
import { ref } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'
import { Role, ROLE_LABELS } from '@/composables/useUserRole.js'

const wallet = useWalletStore()

// ── Register user ─────────────────────────────────────────────
const newAddress = ref('')
const newRole = ref(Role.USER)
const registerStatus = ref(null)
const registerError = ref(null)
const registerLoading = ref(false)

async function registerUser() {
  registerStatus.value = null
  registerError.value = null
  registerLoading.value = true
  try {
    const tx = await wallet.contract.registerUser(newAddress.value, newRole.value)
    await tx.wait()
    registerStatus.value = `Registered ${newAddress.value} as ${ROLE_LABELS[newRole.value]}.`
    newAddress.value = ''
  } catch (e) {
    registerError.value = e.reason ?? e.message
  } finally {
    registerLoading.value = false
  }
}

// ── Deactivate user ───────────────────────────────────────────
const deactivateAddress = ref('')
const deactivateStatus = ref(null)
const deactivateError = ref(null)
const deactivateLoading = ref(false)

async function deactivateUser() {
  deactivateStatus.value = null
  deactivateError.value = null
  deactivateLoading.value = true
  try {
    const tx = await wallet.contract.deactivateUser(deactivateAddress.value)
    await tx.wait()
    deactivateStatus.value = `Deactivated ${deactivateAddress.value}.`
    deactivateAddress.value = ''
  } catch (e) {
    deactivateError.value = e.reason ?? e.message
  } finally {
    deactivateLoading.value = false
  }
}

// ── Activate user ─────────────────────────────────────────────
const activateAddress = ref('')
const activateStatus = ref(null)
const activateError = ref(null)
const activateLoading = ref(false)

async function activateUser() {
  activateStatus.value = null
  activateError.value = null
  activateLoading.value = true
  try {
    const tx = await wallet.contract.activateUser(activateAddress.value)
    await tx.wait()
    activateStatus.value = `Activated ${activateAddress.value}.`
    activateAddress.value = ''
  } catch (e) {
    activateError.value = e.reason ?? e.message
  } finally {
    activateLoading.value = false
  }
}

// ── Lookup user ───────────────────────────────────────────────
const lookupAddress = ref('')
const lookupResult = ref(null)
const lookupError = ref(null)
const lookupLoading = ref(false)

async function lookupUser() {
  lookupResult.value = null
  lookupError.value = null
  lookupLoading.value = true
  try {
    const user = await wallet.contract.getUser(lookupAddress.value)
    if (user.ethAddress === '0x0000000000000000000000000000000000000000') {
      lookupError.value = 'Address is not registered.'
    } else {
      lookupResult.value = {
        address: user.ethAddress,
        role: ROLE_LABELS[Number(user.role)] ?? 'Unknown',
        registeredAt: new Date(Number(user.registeredAt) * 1000).toLocaleString(),
        isActive: user.isActive,
      }
    }
  } catch (e) {
    lookupError.value = e.reason ?? e.message
  } finally {
    lookupLoading.value = false
  }
}

// ── Registered users list (from events) ───────────────────────
const registeredUsers = ref([])
const listLoading = ref(false)

async function loadRegisteredUsers() {
  listLoading.value = true
  try {
    const filter = wallet.contract.filters.UserRegistered()
    const logs = await wallet.contract.queryFilter(filter)
    const users = await Promise.all(
      logs.map(async (log) => {
        try {
          const user = await wallet.contract.getUser(log.args.userAddress)
          return {
            address: log.args.userAddress,
            role: ROLE_LABELS[Number(user.role)] ?? 'Unknown',
            isActive: user.isActive,
          }
        } catch {
          return null
        }
      })
    )
    registeredUsers.value = users.filter(Boolean)
  } finally {
    listLoading.value = false
  }
}

const roleOptions = Object.entries(ROLE_LABELS).filter(([r]) => Number(r) !== Role.ADMIN)

function shorten(addr) {
  if (!addr) return ''
  return addr.slice(0, 6) + '...' + addr.slice(-4)
}
</script>

<template>
  <h1 class="text-h5 font-weight-bold mb-6">Admin Panel</h1>

  <v-row>
    <!-- Register User -->
    <v-col cols="12" md="6">
      <v-card elevation="1" rounded="lg">
        <v-card-title class="px-5 pt-5">Register User</v-card-title>
        <v-card-text class="px-5">
          <v-text-field v-model="newAddress" label="Address" placeholder="0x..." variant="outlined" density="compact" class="mb-2" />
          <v-select
            v-model.number="newRole"
            label="Role"
            :items="roleOptions.map(([r, l]) => ({ value: Number(r), title: l }))"
            variant="outlined"
            density="compact"
            class="mb-2"
          />
          <v-alert v-if="registerStatus" type="success" variant="tonal" density="compact" class="mb-2">{{ registerStatus }}</v-alert>
          <v-alert v-if="registerError"  type="error"   variant="tonal" density="compact" class="mb-2">{{ registerError }}</v-alert>
        </v-card-text>
        <v-card-actions class="px-5 pb-5">
          <v-btn color="primary" variant="flat" @click="registerUser" prepend-icon="mdi-account-plus" :loading="registerLoading">Register</v-btn>
        </v-card-actions>
      </v-card>
    </v-col>

    <!-- Deactivate User -->
    <v-col cols="12" md="6">
      <v-card elevation="1" rounded="lg">
        <v-card-title class="px-5 pt-5">Deactivate User</v-card-title>
        <v-card-text class="px-5">
          <v-text-field v-model="deactivateAddress" label="Address" placeholder="0x..." variant="outlined" density="compact" class="mb-2" />
          <v-alert v-if="deactivateStatus" type="success" variant="tonal" density="compact" class="mb-2">{{ deactivateStatus }}</v-alert>
          <v-alert v-if="deactivateError"  type="error"   variant="tonal" density="compact" class="mb-2">{{ deactivateError }}</v-alert>
        </v-card-text>
        <v-card-actions class="px-5 pb-5">
          <v-btn color="error" variant="flat" @click="deactivateUser" prepend-icon="mdi-account-remove" :loading="deactivateLoading">Deactivate</v-btn>
        </v-card-actions>
      </v-card>
    </v-col>

    <!-- Activate User -->
    <v-col cols="12" md="6">
      <v-card elevation="1" rounded="lg">
        <v-card-title class="px-5 pt-5">Activate User</v-card-title>
        <v-card-text class="px-5">
          <v-text-field v-model="activateAddress" label="Address" placeholder="0x..." variant="outlined" density="compact" class="mb-2" />
          <v-alert v-if="activateStatus" type="success" variant="tonal" density="compact" class="mb-2">{{ activateStatus }}</v-alert>
          <v-alert v-if="activateError"  type="error"   variant="tonal" density="compact" class="mb-2">{{ activateError }}</v-alert>
        </v-card-text>
        <v-card-actions class="px-5 pb-5">
          <v-btn color="success" variant="flat" @click="activateUser" prepend-icon="mdi-account-check" :loading="activateLoading">Activate</v-btn>
        </v-card-actions>
      </v-card>
    </v-col>

    <!-- Lookup User -->
    <v-col cols="12" md="6">
      <v-card elevation="1" rounded="lg">
        <v-card-title class="px-5 pt-5">Lookup User</v-card-title>
        <v-card-text class="px-5">
          <v-text-field
            v-model="lookupAddress"
            label="Address"
            placeholder="0x..."
            variant="outlined"
            density="compact"
            class="mb-2"
            @keyup.enter="lookupUser"
          />
          <v-alert v-if="lookupError" type="error" variant="tonal" density="compact" class="mb-2">{{ lookupError }}</v-alert>
          <v-card v-if="lookupResult" variant="tonal" class="mb-2">
            <v-table density="compact">
              <tbody>
                <tr><td class="text-medium-emphasis">Address</td><td class="font-weight-medium">{{ lookupResult.address }}</td></tr>
                <tr><td class="text-medium-emphasis">Role</td><td>{{ lookupResult.role }}</td></tr>
                <tr><td class="text-medium-emphasis">Registered</td><td>{{ lookupResult.registeredAt }}</td></tr>
                <tr>
                  <td class="text-medium-emphasis">Status</td>
                  <td>
                    <v-chip :color="lookupResult.isActive ? 'success' : 'error'" size="small" variant="tonal">
                      {{ lookupResult.isActive ? 'Active' : 'Inactive' }}
                    </v-chip>
                  </td>
                </tr>
              </tbody>
            </v-table>
          </v-card>
        </v-card-text>
        <v-card-actions class="px-5 pb-5">
          <v-btn color="primary" variant="flat" @click="lookupUser" prepend-icon="mdi-magnify" :loading="lookupLoading">Lookup</v-btn>
        </v-card-actions>
      </v-card>
    </v-col>
  </v-row>

  <!-- Registered Users List -->
  <h2 class="text-h6 font-weight-bold mt-8 mb-4">All Registered Users</h2>
  <div class="d-flex align-center mb-4">
    <v-btn variant="tonal" prepend-icon="mdi-refresh" @click="loadRegisteredUsers" :loading="listLoading">Load Users</v-btn>
    <span v-if="registeredUsers.length" class="ml-4 text-medium-emphasis">{{ registeredUsers.length }} user(s)</span>
  </div>

  <v-progress-linear v-if="listLoading" indeterminate color="primary" class="mb-4" />

  <v-table v-if="registeredUsers.length > 0" hover>
    <thead>
      <tr>
        <th>Address</th>
        <th>Role</th>
        <th>Status</th>
      </tr>
    </thead>
    <tbody>
      <tr v-for="u in registeredUsers" :key="u.address">
        <td class="font-weight-medium">{{ shorten(u.address) }}</td>
        <td>{{ u.role }}</td>
        <td>
          <v-chip :color="u.isActive ? 'success' : 'error'" size="small" variant="tonal">
            {{ u.isActive ? 'Active' : 'Inactive' }}
          </v-chip>
        </td>
      </tr>
    </tbody>
  </v-table>
</template>
