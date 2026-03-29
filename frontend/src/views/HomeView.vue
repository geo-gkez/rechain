<script setup>
import { useWalletStore } from '@/stores/wallet.js'
import { useUserRole, Role } from '@/composables/useUserRole.js'

const wallet = useWalletStore()
const { role, roleLabel, isLoading } = useUserRole()

const ROLE_ROUTES = {
  [Role.ADMIN]: '/admin',
  [Role.USER]: '/register-device',
  [Role.GREEN_POINT]: '/collect',
  [Role.TRANSPORTER]: '/pickup',
  [Role.RECYCLING_UNIT]: '/process',
  [Role.ENV_CONTROLLER]: '/search',
}
</script>

<template>
  <v-row justify="center" class="mt-8">
    <v-col cols="12" sm="8" md="6">
      <v-card elevation="2" rounded="lg">
        <v-card-title class="text-h5 pt-6 px-6">ReChain — E-Waste Tracker</v-card-title>
        <v-card-subtitle class="px-6">Transparent e-waste lifecycle tracking on Ethereum.</v-card-subtitle>

        <v-card-text class="px-6 pb-6">
          <template v-if="!wallet.isConnected">
            <p class="mb-4">Connect your MetaMask wallet to get started.</p>
            <v-btn color="primary" @click="wallet.connect" prepend-icon="mdi-wallet">
              Connect Wallet
            </v-btn>
          </template>

          <template v-else-if="isLoading">
            <v-progress-circular indeterminate color="primary" class="mr-2" />
            Loading your role…
          </template>

          <template v-else-if="role === null">
            <v-alert type="warning" variant="tonal">
              Your address is not registered. Ask the Admin to register your account.
            </v-alert>
          </template>

          <template v-else>
            <p class="mb-4">Logged in as <strong>{{ roleLabel }}</strong>.</p>
            <v-btn color="primary" :to="ROLE_ROUTES[role]" append-icon="mdi-arrow-right">
              Go to my dashboard
            </v-btn>
          </template>
        </v-card-text>
      </v-card>
    </v-col>
  </v-row>
</template>
