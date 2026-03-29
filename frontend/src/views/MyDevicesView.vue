<script setup>
import { ref, onMounted } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'
import { useUserRole, Role, ROLE_LABELS } from '@/composables/useUserRole.js'

const wallet = useWalletStore()
const { role } = useUserRole()

const LIFECYCLE = ['Registered', 'Collected', 'In Transit', 'Processed']
const LIFECYCLE_COLORS = ['primary', 'blue', 'orange', 'success']
const CATEGORIES = ['Mobile', 'Laptop', 'Tablet', 'Monitor', 'Other']

const devices = ref([])
const isLoading = ref(false)
const removing = ref(false)
const removeStatus = ref(null)
const removeError = ref(null)

const ZERO_ADDRESS = '0x0000000000000000000000000000000000000000'

function shorten(addr) {
  if (!addr || addr === ZERO_ADDRESS) return '—'
  return addr.slice(0, 6) + '...' + addr.slice(-4)
}

async function loadMyDevices() {
  isLoading.value = true
  devices.value = []
  try {
    let logs = []
    const c = wallet.contract
    const me = wallet.account

    if (role.value === Role.USER) {
      // Devices I registered as owner
      const filter = c.filters.DeviceRegistered(null, me)
      logs = await c.queryFilter(filter)
    } else if (role.value === Role.GREEN_POINT) {
      // Devices I collected
      const filter = c.filters.DeviceCollected(null, me)
      logs = await c.queryFilter(filter)
    } else if (role.value === Role.TRANSPORTER) {
      // Devices I picked up
      const filter = c.filters.DevicePickedUp(null, me)
      logs = await c.queryFilter(filter)
    } else if (role.value === Role.RECYCLING_UNIT) {
      // Devices I processed
      const filter = c.filters.DeviceProcessed(null, me)
      logs = await c.queryFilter(filter)
    }

    const results = await Promise.all(
      logs.map(async (log) => {
        try {
          return await c.devices(log.args.deviceId)
        } catch {
          return null
        }
      })
    )

    // USER sees all their devices (any state). Other roles only see
    // devices currently in their custody (i.e. currentCustodian == me).
    devices.value = results.filter(d => {
      if (!d || d.deviceId === 0n) return false
      if (role.value === Role.USER) return true
      return d.currentCustodian.toLowerCase() === me.toLowerCase()
    })
  } finally {
    isLoading.value = false
  }
}

async function removeDevice(serial) {
  removeStatus.value = null
  removeError.value = null
  removing.value = true
  try {
    const tx = await wallet.contract.removeDevice(serial)
    await tx.wait()
    removeStatus.value = `Device "${serial}" removed.`
    await loadMyDevices()
  } catch (e) {
    removeError.value = e.reason ?? e.message
  } finally {
    removing.value = false
  }
}

onMounted(() => {
  if (wallet.isConnected && wallet.contract && role.value !== null) loadMyDevices()
})
</script>

<template>
  <div class="d-flex align-center mb-6">
    <h1 class="text-h5 font-weight-bold">My Devices</h1>
    <v-chip v-if="role !== null" variant="tonal" class="ml-3" size="small">{{ ROLE_LABELS[role] }}</v-chip>
    <v-btn variant="tonal" class="ml-4" prepend-icon="mdi-refresh" @click="loadMyDevices">Refresh</v-btn>
  </div>

  <v-progress-linear v-if="isLoading" indeterminate color="primary" class="mb-4" />

  <v-alert v-if="removeStatus" type="success" variant="tonal" density="compact" class="mb-4" closable>{{ removeStatus }}</v-alert>
  <v-alert v-if="removeError"  type="error"   variant="tonal" density="compact" class="mb-4" closable>{{ removeError }}</v-alert>

  <v-card v-if="!isLoading && devices.length === 0" elevation="1" rounded="lg">
    <v-card-text class="text-medium-emphasis text-center pa-8">
      No devices found for this address.
    </v-card-text>
  </v-card>

  <v-table v-else-if="devices.length > 0" hover>
    <thead>
      <tr>
        <th>ID</th>
        <th>Serial</th>
        <th>Category</th>
        <th>State</th>
        <th>Owner</th>
        <th>Custodian</th>
        <th v-if="role === Role.USER"></th>
      </tr>
    </thead>
    <tbody>
      <tr v-for="d in devices" :key="d.deviceId">
        <td>{{ d.deviceId }}</td>
        <td>{{ d.serialNumber }}</td>
        <td>{{ CATEGORIES[d.category] }}</td>
        <td>
          <v-chip
            :color="LIFECYCLE_COLORS[Number(d.lifecycleState)]"
            size="small" variant="tonal"
          >{{ LIFECYCLE[d.lifecycleState] }}</v-chip>
        </td>
        <td class="text-caption">{{ shorten(d.originalOwner) }}</td>
        <td class="text-caption">{{ shorten(d.currentCustodian) }}</td>
        <td v-if="role === Role.USER">
          <v-btn
            v-if="Number(d.lifecycleState) === 0"
            color="error" variant="tonal" size="small"
            :loading="removing"
            @click="removeDevice(d.serialNumber)"
          >Remove</v-btn>
        </td>
      </tr>
    </tbody>
  </v-table>
</template>
