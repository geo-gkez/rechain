<script setup>
import { ref } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'

const wallet = useWalletStore()

const serialNumber = ref('')
const category = ref(0)
const riskLevel = ref(0)
const condition = ref(0)
const status = ref(null)
const error = ref(null)
const loading = ref(false)

const CATEGORIES  = ['Mobile', 'Laptop', 'Tablet', 'Monitor', 'Other']
const RISK_LEVELS = ['Low', 'Medium', 'High']
const CONDITIONS  = ['Functional', 'Damaged', 'Hazardous']

async function registerDevice() {
  status.value = null
  error.value = null
  loading.value = true
  try {
    const tx = await wallet.contract.registerDevice(
      serialNumber.value,
      category.value,
      riskLevel.value,
      condition.value,
    )
    await tx.wait()
    status.value = `Device "${serialNumber.value}" registered successfully.`
    serialNumber.value = ''
  } catch (e) {
    error.value = e.reason ?? e.message
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <h1 class="text-h5 font-weight-bold mb-2">Register Device</h1>
  <p class="text-medium-emphasis mb-6">Register your e-waste device for disposal.</p>

  <v-card elevation="1" rounded="lg" max-width="520">
    <v-card-text class="pa-5">
      <v-text-field v-model="serialNumber" label="Serial Number" placeholder="SN123456" variant="outlined" density="compact" class="mb-3" />
      <v-select
        v-model.number="category"
        label="Category"
        :items="CATEGORIES.map((c, i) => ({ value: i, title: c }))"
        variant="outlined" density="compact" class="mb-3"
      />
      <v-select
        v-model.number="riskLevel"
        label="Risk Level"
        :items="RISK_LEVELS.map((r, i) => ({ value: i, title: r }))"
        variant="outlined" density="compact" class="mb-3"
      />
      <v-select
        v-model.number="condition"
        label="Condition"
        :items="CONDITIONS.map((c, i) => ({ value: i, title: c }))"
        variant="outlined" density="compact" class="mb-3"
      />
      <v-alert v-if="status" type="success" variant="tonal" density="compact" class="mb-3">{{ status }}</v-alert>
      <v-alert v-if="error"  type="error"   variant="tonal" density="compact" class="mb-3">{{ error }}</v-alert>
      <v-btn color="primary" variant="flat" @click="registerDevice" prepend-icon="mdi-plus-box" :loading="loading">Register</v-btn>
    </v-card-text>
  </v-card>
</template>
