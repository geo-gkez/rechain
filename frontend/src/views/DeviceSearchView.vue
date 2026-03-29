<script setup>
import { ref } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'

const wallet = useWalletStore()
const serialNumber = ref('')
const device = ref(null)
const error = ref(null)

const LIFECYCLE_LABELS = ['Registered', 'Collected', 'In Transit', 'Processed']
const CATEGORY_LABELS  = ['Small Appliance', 'Large Appliance', 'IT Equipment', 'Telecom', 'Lighting', 'Tools', 'Medical', 'Monitoring', 'Other']
const RISK_LABELS      = ['Low', 'Medium', 'High', 'Critical']
const CONDITION_LABELS = ['Working', 'Damaged', 'Non-Functional']
const OUTCOME_LABELS   = ['None', 'Recycled', 'Destroyed']

async function search() {
  device.value = null
  error.value  = null
  try {
    const d = await wallet.contract.getDevice(serialNumber.value)
    device.value = d
  } catch (e) {
    error.value = e.reason ?? e.message
  }
}

function label(arr, index) {
  return arr[Number(index)] ?? `Unknown (${index})`
}

function shorten(addr) {
  return addr ? addr.slice(0, 6) + '…' + addr.slice(-4) : '—'
}

function formatDate(timestamp) {
  if (!timestamp || timestamp === 0n) return '—'
  return new Date(Number(timestamp) * 1000).toLocaleString()
}
</script>

<template>
  <h1 class="text-h5 font-weight-bold mb-2">Device Search</h1>
  <p class="text-medium-emphasis mb-6">Look up any device by its serial number.</p>

  <div class="d-flex gap-3 mb-4" style="max-width:520px">
    <v-text-field
      v-model="serialNumber"
      placeholder="SN123456"
      variant="outlined"
      density="compact"
      hide-details
      @keyup.enter="search"
    />
    <v-btn color="primary" variant="flat" @click="search" prepend-icon="mdi-magnify">Search</v-btn>
  </div>

  <v-alert v-if="error" type="error" variant="tonal" density="compact" class="mb-4" style="max-width:520px">{{ error }}</v-alert>

  <v-card v-if="device" elevation="1" rounded="lg" max-width="600">
    <v-table density="compact">
      <tbody>
        <tr><td class="text-medium-emphasis" style="width:45%">Device ID</td><td>{{ device.deviceId }}</td></tr>
        <tr><td class="text-medium-emphasis">Serial Number</td><td>{{ device.serialNumber }}</td></tr>
        <tr><td class="text-medium-emphasis">Category</td><td>{{ label(CATEGORY_LABELS, device.category) }}</td></tr>
        <tr><td class="text-medium-emphasis">Risk Level</td><td>{{ label(RISK_LABELS, device.riskLevel) }}</td></tr>
        <tr><td class="text-medium-emphasis">Condition</td><td>{{ label(CONDITION_LABELS, device.condition) }}</td></tr>
        <tr><td class="text-medium-emphasis">Lifecycle State</td><td>
          <v-chip size="small" color="primary" variant="tonal">{{ label(LIFECYCLE_LABELS, device.lifecycleState) }}</v-chip>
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
