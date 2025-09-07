import { createRouter, createWebHistory } from 'vue-router'
import MobilePage from '../views/MobilePage.vue'

const routes = [
  {
    path: '/',
    name: 'MobilePage',
    component: MobilePage
  }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

export default router
