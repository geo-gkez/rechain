<script setup>
import { ref, onMounted } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'

const wallet = useWalletStore()
const tab = ref('all')

const ZERO_ADDRESS = '0x0000000000000000000000000000000000000000'
const LIFECYCLE_LABELS = ['Registered', 'Collected', 'In Transit', 'Processed']
const CATEGORY_LABELS  = ['Mobile', 'Laptop', 'Tablet', 'Monitor', 'Other']
const RISK_LABELS      = ['Low', 'Medium', 'High']
const CONDITION_LABELS = ['Functional', 'Damaged', 'Hazardous']
const OUTCOME_LABELS   = ['None', 'Recycled', 'Destroyed']

// ── Serial search ──────────────────────────────────────────────
const serialNumber = ref('')
const device = ref(null)
const searchError = ref(null)
const searchLoading = ref(false)

async function search() {
  if (!wallet.isConnected || !wallet.contract) {
    searchError.value = 'Connect your wallet first.'
    return
  }
  device.value = null
  searchError.value = null
  searchLoading.value = true
  try {
    const d = await wallet.contract.getDevice(serialNumber.value)
    device.value = d
  } catch (e) {
    searchError.value = e.reason ?? e.message
  } finally {
    searchLoading.value = false
  }
}

// ── All devices list ───────────────────────────────────────────
const allDevices = ref([])
const listLoading = ref(false)
const listError = ref(null)

async function loadAll() {
  if (!wallet.isConnected || !wallet.contract) {
    listError.value = 'Connect your wallet first.'
    return
  }
  listLoading.value = true
  listError.value = null
  allDevices.value = []
  try {
    const filter = wallet.contract.filters.DeviceRegistered()
    const logs = await wallet.contract.queryFilter(filter)
    const devices = await Promise.all(
      logs.map(async (log) => {
        try {
          return await wallet.contract.devices(log.args.deviceId)
        } catch {
          return null
        }
      })
    )
    allDevices.value = devices.filter(d => d && d.deviceId !== 0n)
  } catch (e) {
    listError.value = e.reason ?? e.message
  } finally {
    listLoading.value = false
  }
}

// ── Helpers ────────────────────────────────────────────────────
function label(arr, index) {
  return arr[Number(index)] ?? `Unknown (${index})`
}

function shorten(addr) {
  if (!addr || addr === ZERO_ADDRESS) return '—'
  return addr.slice(0, 6) + '…' + addr.slice(-4)
}

function formatDate(timestamp) {
  if (!timestamp || timestamp === 0n) return '—'
  return new Date(Number(timestamp) * 1000).toLocaleString()
}

const LIFECYCLE_COLORS = ['primary', 'blue', 'orange', 'success']

onMounted(() => {
  if (wallet.isConnected && wallet.contract) loadAll()
})
</script>

<template>
  <h1 class="text-h5 font-weight-bold mb-6">Audit — Device Registry</h1>

  <v-tabs v-model="tab" color="primary" class="mb-6">
    <v-tab value="all" prepend-icon="mdi-format-list-bulleted">All Devices</v-tab>
    <v-tab value="search" prepend-icon="mdi-magnify">Search by Serial</v-tab>
  </v-tabs>

  <!-- ── All Devices ── -->
  <template v-if="tab === 'all'">
    <div class="d-flex align-center mb-4">
      <span class="text-medium-emphasis text-sm">{{ allDevices.length }} device(s) found</span>
      <v-btn variant="tonal" size="small" prepend-icon="mdi-refresh" class="ml-4" @click="loadAll">Refresh</v-btn>
    </div>

    <v-alert v-if="listError" type="error" variant="tonal" density="compact" class="mb-4">{{ listError }}</v-alert>
    <v-progress-linear v-if="listLoading" indeterminate color="primary" class="mb-4" />

    <v-card v-if="!listLoading && allDevices.length === 0" elevation="1" rounded="lg">
      <v-card-text class="text-medium-emphasis text-center pa-8">No devices registered yet.</v-card-text>
    </v-card>

    <v-table v-else-if="allDevices.length > 0" hover>
      <thead>
        <tr>
          <th>ID</th>
          <th>Serial</th>
          <th>Category</th>
          <th>Risk</th>
          <th>State</th>
          <th>Owner</th>
          <th>Custodian</th>
          <th>Outcome</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="d in allDevices" :key="d.deviceId">
          <td>{{ d.deviceId }}</td>
          <td>{{ d.serialNumber }}</td>
          <td>{{ label(CATEGORY_LABELS, d.category) }}</td>
          <td>{{ label(RISK_LABELS, d.risk) }}</td>
          <td>
            <v-chip size="small" :color="LIFECYCLE_COLORS[Number(d.lifecycleState)]" variant="tonal">
              {{ label(LIFECYCLE_LABELS, d.lifecycleState) }}
            </v-chip>
          </td>
          <td class="font-mono text-caption">{{ shorten(d.originalOwner) }}</td>
          <td class="font-mono text-caption">{{ shorten(d.currentCustodian) }}</td>
          <td>{{ label(OUTCOME_LABELS, d.processing) }}</td>
        </tr>
      </tbody>
    </v-table>
  </template>

  <!-- ── Search by Serial ── -->
  <template v-else-if="tab === 'search'">
    <div class="d-flex gap-3 mb-4" style="max-width:520px">
      <v-text-field
        v-model="serialNumber"
        placeholder="SN123456"
        variant="outlined"
        density="compact"
        hide-details
        @keyup.enter="search"
      />
      <v-btn color="primary" variant="flat" @click="search" prepend-icon="mdi-magnify" :loading="searchLoading">Search</v-btn>
    </div>

    <v-alert v-if="searchError" type="error" variant="tonal" density="compact" class="mb-4" style="max-width:520px">{{ searchError }}</v-alert>

    <v-card v-if="device" elevation="1" rounded="lg" max-width="600">
      <v-table density="compact">
        <tbody>
          <tr><td class="text-medium-emphasis" style="width:45%">Device ID</td><td>{{ device.deviceId }}</td></tr>
          <tr><td class="text-medium-emphasis">Serial Number</td><td>{{ device.serialNumber }}</td></tr>
          <tr><td class="text-medium-emphasis">Category</td><td>{{ label(CATEGORY_LABELS, device.category) }}</td></tr>
          <tr><td class="text-medium-emphasis">Risk Level</td><td>{{ label(RISK_LABELS, device.risk) }}</td></tr>
          <tr><td class="text-medium-emphasis">Condition</td><td>{{ label(CONDITION_LABELS, device.condition) }}</td></tr>
          <tr><td class="text-medium-emphasis">Lifecycle State</td><td>
            <v-chip size="small" :color="LIFECYCLE_COLORS[Number(device.lifecycleState)]" variant="tonal">
              {{ label(LIFECYCLE_LABELS, device.lifecycleState) }}
            </v-chip>
          </td></tr>
          <tr><td class="text-medium-emphasis">Original Owner</td><td class="font-mono">{{ shorten(device.originalOwner) }}</td></tr>
          <tr><td class="text-medium-emphasis">Current Custodian</td><td class="font-mono">{{ shorten(device.currentCustodian) }}</td></tr>
          <tr><td class="text-medium-emphasis">Designated Recycler</td><td class="font-mono">{{ shorten(device.designatedRecycler) }}</td></tr>
          <tr><td class="text-medium-emphasis">Disposal Date</td><td>{{ formatDate(device.disposalAt) }}</td></tr>
          <tr><td class="text-medium-emphasis">Processing Outcome</td><td>{{ label(OUTCOME_LABELS, device.processing) }}</td></tr>
        </tbody>
      </v-table>
    </v-card>
  </template>
</template>

