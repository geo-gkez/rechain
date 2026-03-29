<script setup>
import { ref } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'
import { Role, ROLE_LABELS } from '@/composables/useUserRole.js'

const wallet = useWalletStore()

// Register user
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

// Deactivate user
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

const roleOptions = Object.entries(ROLE_LABELS).filter(([r]) => Number(r) !== Role.ADMIN)
</script>

<template>
  <h1 class="text-h5 font-weight-bold mb-6">Admin Panel</h1>

  <v-row>
    <v-col cols="12" md="6">
      <v-card elevation="1" rounded="lg">
        <v-card-title class="px-5 pt-5">Register User</v-card-title>
        <v-card-text class="px-5">
          <v-text-field v-model="newAddress" label="Address" placeholder="0x…" variant="outlined" density="compact" class="mb-2" />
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

    <v-col cols="12" md="6">
      <v-card elevation="1" rounded="lg">
        <v-card-title class="px-5 pt-5">Deactivate User</v-card-title>
        <v-card-text class="px-5">
          <v-text-field v-model="deactivateAddress" label="Address" placeholder="0x…" variant="outlined" density="compact" class="mb-2" />
          <v-alert v-if="deactivateStatus" type="success" variant="tonal" density="compact" class="mb-2">{{ deactivateStatus }}</v-alert>
          <v-alert v-if="deactivateError"  type="error"   variant="tonal" density="compact" class="mb-2">{{ deactivateError }}</v-alert>
        </v-card-text>
        <v-card-actions class="px-5 pb-5">
          <v-btn color="error" variant="flat" @click="deactivateUser" prepend-icon="mdi-account-remove" :loading="deactivateLoading">Deactivate</v-btn>
        </v-card-actions>
      </v-card>
    </v-col>
  </v-row>
</template>
