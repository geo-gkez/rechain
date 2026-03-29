<script setup>
import { ref } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'

const wallet = useWalletStore()
const serialNumber = ref('')
const outcome = ref(1) // 1 = RECYCLED, 2 = DESTROYED
const status = ref(null)
const error = ref(null)
const loading = ref(false)

const OUTCOMES = [
  { value: 1, label: 'Recycled' },
  { value: 2, label: 'Destroyed' },
]

async function process() {
  status.value = null
  error.value = null
  loading.value = true
  try {
    const tx = await wallet.contract.processDevice(serialNumber.value, outcome.value)
    await tx.wait()
    status.value = `Device "${serialNumber.value}" processed as ${OUTCOMES.find(o => o.value === outcome.value)?.label}.`
    serialNumber.value = ''
  } catch (e) {
    error.value = e.reason ?? e.message
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <h1 class="text-h5 font-weight-bold mb-2">Process Device</h1>
  <p class="text-medium-emphasis mb-6">
    Declare the final processing outcome. You must be the designated recycler for this device.
  </p>

  <v-card elevation="1" rounded="lg" max-width="480">
    <v-card-text class="pa-5">
      <v-text-field
        v-model="serialNumber"
        label="Serial Number"
        placeholder="SN123456"
        variant="outlined"
        density="compact"
        class="mb-3"
      />
      <v-select
        v-model.number="outcome"
        label="Processing Outcome"
        :items="OUTCOMES.map(o => ({ value: o.value, title: o.label }))"
        variant="outlined"
        density="compact"
        class="mb-3"
      />
      <v-alert v-if="status" type="success" variant="tonal" density="compact" class="mb-3">{{ status }}</v-alert>
      <v-alert v-if="error"  type="error"   variant="tonal" density="compact" class="mb-3">{{ error }}</v-alert>
      <v-btn color="primary" variant="flat" @click="process" prepend-icon="mdi-cog" :loading="loading">Process</v-btn>
    </v-card-text>
  </v-card>
</template>
