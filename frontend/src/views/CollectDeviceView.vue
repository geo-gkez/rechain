<script setup>
import { ref } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'

const wallet = useWalletStore()
const serialNumber = ref('')
const status = ref(null)
const error = ref(null)
const loading = ref(false)

async function collect() {
  status.value = null
  error.value = null
  loading.value = true
  try {
    const tx = await wallet.contract.collectDevice(serialNumber.value)
    await tx.wait()
    status.value = `Device "${serialNumber.value}" collected. Custody transferred to you.`
    serialNumber.value = ''
  } catch (e) {
    error.value = e.reason ?? e.message
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <h1 class="text-h5 font-weight-bold mb-2">Collect Device</h1>
  <p class="text-medium-emphasis mb-6">
    Collect a registered device from a citizen. Device must be in <strong>Registered</strong> state.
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
        @keyup.enter="collect"
      />
      <v-alert v-if="status" type="success" variant="tonal" density="compact" class="mb-3">{{ status }}</v-alert>
      <v-alert v-if="error"  type="error"   variant="tonal" density="compact" class="mb-3">{{ error }}</v-alert>
      <v-btn color="primary" variant="flat" @click="collect" prepend-icon="mdi-recycle" :loading="loading">Collect</v-btn>
    </v-card-text>
  </v-card>
</template>
