<script setup>
import { computed } from 'vue'
import { useWalletStore } from '@/stores/wallet.js'
import { useUserRole, Role } from '@/composables/useUserRole.js'

const wallet = useWalletStore()
const { role, roleLabel } = useUserRole()

const navItems = [
  { to: '/',                label: 'Home',            icon: 'mdi-home',              role: null },
  { to: '/admin',           label: 'Admin',           icon: 'mdi-shield-account',    role: Role.ADMIN },
  { to: '/register-device', label: 'Register Device', icon: 'mdi-plus-box',          role: Role.USER },
  { to: '/my-devices',      label: 'My Devices',      icon: 'mdi-devices',           role: [Role.USER, Role.GREEN_POINT, Role.TRANSPORTER, Role.RECYCLING_UNIT] },
  { to: '/collect',         label: 'Collect',         icon: 'mdi-recycle',           role: Role.GREEN_POINT },
  { to: '/pickup',          label: 'Pickup',          icon: 'mdi-truck',             role: Role.TRANSPORTER },
  { to: '/process',         label: 'Process',         icon: 'mdi-cog',               role: Role.RECYCLING_UNIT },
  { to: '/search',          label: 'Audit Search',    icon: 'mdi-magnify',           role: [Role.ENV_CONTROLLER, Role.ADMIN] },
]

const visibleNav = computed(() =>
  navItems.filter(item => {
    if (item.role === null) return true
    if (Array.isArray(item.role)) return item.role.includes(role.value)
    return item.role === role.value
  })
)

function shortAddr(addr) {
  return addr.slice(0, 6) + '…' + addr.slice(-4)
}
</script>

<template>
  <v-app>
    <v-app-bar color="primary" elevation="2">
      <v-app-bar-title>
        <v-icon icon="mdi-recycle" class="mr-1" />
        ReChain
      </v-app-bar-title>

      <template v-for="item in visibleNav" :key="item.to">
        <v-btn
          :prepend-icon="item.icon"
          :to="item.to"
          variant="text"
          class="text-white"
        >{{ item.label }}</v-btn>
      </template>

      <v-spacer />

      <template v-if="wallet.isConnected">
        <v-chip color="white" variant="tonal" class="mr-2">{{ roleLabel }}</v-chip>
        <v-chip color="white" variant="outlined" class="mr-2" prepend-icon="mdi-ethereum">
          {{ shortAddr(wallet.account) }}
        </v-chip>
        <v-btn variant="outlined" color="white" @click="wallet.disconnect">Disconnect</v-btn>
      </template>
      <v-btn v-else color="white" variant="flat" @click="wallet.connect">Connect Wallet</v-btn>
    </v-app-bar>

    <v-main>
      <v-alert
        v-if="wallet.error"
        type="error"
        closable
        class="ma-4"
      >{{ wallet.error }}</v-alert>

      <v-container style="max-width: 900px;">
        <RouterView />
      </v-container>
    </v-main>
  </v-app>
</template>

