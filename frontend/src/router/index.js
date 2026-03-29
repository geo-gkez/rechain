import { createRouter, createWebHistory } from 'vue-router'
import { useWalletStore } from '@/stores/wallet.js'
import { Role } from '@/composables/useUserRole.js'
import HomeView from '../views/HomeView.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    { path: '/', name: 'home', component: HomeView },
    {
      path: '/admin',
      name: 'admin',
      component: () => import('../views/AdminView.vue'),
      meta: { requiredRole: Role.ADMIN },
    },
    {
      path: '/register-device',
      name: 'register-device',
      component: () => import('../views/RegisterDeviceView.vue'),
      meta: { requiredRole: Role.USER },
    },
    {
      path: '/my-devices',
      name: 'my-devices',
      component: () => import('../views/MyDevicesView.vue'),
      meta: { requiresAuth: true },
    },
    {
      path: '/collect',
      name: 'collect',
      component: () => import('../views/CollectDeviceView.vue'),
      meta: { requiredRole: Role.GREEN_POINT },
    },
    {
      path: '/pickup',
      name: 'pickup',
      component: () => import('../views/PickupDeviceView.vue'),
      meta: { requiredRole: Role.TRANSPORTER },
    },
    {
      path: '/process',
      name: 'process',
      component: () => import('../views/ProcessDeviceView.vue'),
      meta: { requiredRole: Role.RECYCLING_UNIT },
    },
    {
      path: '/search',
      name: 'search',
      component: () => import('../views/DeviceSearchView.vue'),
    },
  ],
})

// Navigation guard — redirect to home if wallet not connected or wrong role.
router.beforeEach(async (to) => {
  const wallet = useWalletStore()

  // Routes that only need a connected wallet (any role)
  if (to.meta.requiresAuth) {
    return wallet.isConnected && wallet.contract ? true : { name: 'home' }
  }

  // Routes that require a specific role
  if (!to.meta.requiredRole) return true
  if (!wallet.isConnected || !wallet.contract) return { name: 'home' }

  try {
    const user = await wallet.contract.getUser(wallet.account)
    const role = Number(user.role)
    if (role !== to.meta.requiredRole) return { name: 'home' }
  } catch {
    return { name: 'home' }
  }

  return true
})

export default router
