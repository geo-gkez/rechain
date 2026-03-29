<script setup>
import { ref, onMounted } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'

const wallet = useWalletStore()

const LIFECYCLE = ['Registered', 'Collected', 'In Transit', 'Processed']
const CATEGORIES = ['Mobile', 'Laptop', 'Tablet', 'Monitor', 'Other']

const events = ref([])
const isLoading = ref(false)
const removing = ref(false)
const removeStatus = ref(null)
const removeError = ref(null)

async function loadMyDevices() {
  isLoading.value = true
  try {
    const filter = wallet.contract.filters.DeviceRegistered(null, wallet.account)
    const logs = await wallet.contract.queryFilter(filter)
    const devices = await Promise.all(
      logs.map(async (log) => {
        // Fetch current state for each registered device id
        try {
          const d = await wallet.contract.devices(log.args.deviceId)
          return d
        } catch {
          return null
        }
      }),
    )
    events.value = devices.filter(d => d && d.deviceId !== 0n)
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
  if (wallet.isConnected && wallet.contract) loadMyDevices()
})
</script>

<template>
  <div class="d-flex align-center mb-6">
    <h1 class="text-h5 font-weight-bold">My Devices</h1>
    <v-btn variant="tonal" class="ml-4" prepend-icon="mdi-refresh" @click="loadMyDevices">Refresh</v-btn>
  </div>

  <v-progress-linear v-if="isLoading" indeterminate color="primary" class="mb-4" />

  <v-alert v-if="removeStatus" type="success" variant="tonal" density="compact" class="mb-4" closable>{{ removeStatus }}</v-alert>
  <v-alert v-if="removeError"  type="error"   variant="tonal" density="compact" class="mb-4" closable>{{ removeError }}</v-alert>

  <v-card v-if="!isLoading && events.length === 0" elevation="1" rounded="lg">
    <v-card-text class="text-medium-emphasis text-center pa-8">
      No devices found for this address.
    </v-card-text>
  </v-card>

  <v-table v-else-if="events.length > 0" hover>
    <thead>
      <tr>
        <th>ID</th>
        <th>Serial</th>
        <th>Category</th>
        <th>State</th>
        <th></th>
      </tr>
    </thead>
    <tbody>
      <tr v-for="d in events" :key="d.deviceId">
        <td>{{ d.deviceId }}</td>
        <td>{{ d.serialNumber }}</td>
        <td>{{ CATEGORIES[d.category] }}</td>
        <td>
          <v-chip
            :color="Number(d.lifecycleState) === 0 ? 'primary' : 'default'"
            size="small" variant="tonal"
          >{{ LIFECYCLE[d.lifecycleState] }}</v-chip>
        </td>
        <td>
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
