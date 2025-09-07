<template>
  <div class="mobile-page">
    <!-- 최상단 타이틀 -->
    <div class="page-header">
      <h1 class="page-title">Mini-NBSS 모바일 신규/변경</h1>
    </div>

    <!-- 고객 조회 영역 -->
    <div class="customer-section">
      <div class="customer-search">
        <el-input
          v-model="customerName"
          placeholder="고객명을 입력하세요"
          @keyup.enter="searchCustomer"
          class="customer-input"
        />
        <el-button @click="searchCustomer" type="primary">고객조회</el-button>
        <el-button @click="createCustomer" type="success">고객생성</el-button>
        <el-button @click="resetCustomer" type="info">초기화</el-button>
      </div>

      <!-- 선택 고객 영역 -->
      <div v-if="selectedCustomer" class="selected-customer">
        <h3>선택된 고객</h3>
        <div class="customer-info">
          <p><strong>고객명:</strong> {{ selectedCustomer.name }}</p>
          <p><strong>생년월일:</strong> {{ selectedCustomer.birthday }}</p>
          <p><strong>이메일:</strong> {{ selectedCustomer.email }}</p>
        </div>
        <div v-if="latestContract" class="contract-info">
          <h4>최종 계약 정보</h4>
          <p><strong>계약번호:</strong> CNT-{{ latestContract.id }}</p>
          <p><strong>최종계약일:</strong> {{ formatDate(latestContract.createdAt) }}</p>
          
          <!-- 주문 정보 -->
          <div v-if="currentOrder" class="order-items">
            <p v-if="currentOrder.deviceCode" class="order-item-right">
              <strong>핸드폰:</strong> {{ getProductName(currentOrder.deviceCode, 'phone') }}
            </p>
            <p class="order-item-right">
              <strong>요금제:</strong> {{ getProductName(currentOrder.planCode, 'plan') }}
            </p>
            <p v-if="currentOrder.addonServiceCodes && currentOrder.addonServiceCodes.length > 0" class="order-item-right">
              <strong>부가서비스:</strong> {{ getAddonServiceNames(currentOrder.addonServiceCodes) }}
            </p>
          </div>
        </div>
      </div>
    </div>

    <!-- 모드 표시 -->
    <div class="mode-section">
      <div class="mode-display">
        <h3 v-if="latestContract">계약 변경</h3>
        <h3 v-else>신규 가입</h3>
      </div>
    </div>

    <!-- 신규/변경 플로우 컴포넌트 -->
    <div class="flow-section">
      <RegistrationFlow v-if="mode === 'new'" :customer="selectedCustomer" />
      <ModificationFlow v-else-if="mode === 'modify'" :customer="selectedCustomer" :currentOrder="currentOrder" />
    </div>

    <!-- 고객 생성 팝업 -->
    <CustomerCreateDialog
      v-model="showCustomerCreateDialog"
      @customer-created="handleCustomerCreated"
    />

    <!-- 고객 조회 결과 팝업 -->
    <CustomerSearchDialog
      v-model="showCustomerSearchDialog"
      :customers="searchResults"
      @customer-selected="handleCustomerSelected"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useCustomerStore } from '../stores/customerStore'
import RegistrationFlow from '../components/RegistrationFlow.vue'
import ModificationFlow from '../components/ModificationFlow.vue'
import CustomerCreateDialog from '../components/CustomerCreateDialog.vue'
import CustomerSearchDialog from '../components/CustomerSearchDialog.vue'
import { orderApi } from '../api/orderApi'
import { productApi } from '../api/productApi'
import type { Customer, Order, Phone, Plan, AddonService } from '../types'

const customerStore = useCustomerStore()

// Reactive data
const customerName = ref('')
const selectedCustomer = ref<Customer | null>(null)
const showCustomerCreateDialog = ref(false)
const showCustomerSearchDialog = ref(false)
const searchResults = ref<Customer[]>([])
const currentOrder = ref<Order | null>(null)
const phones = ref<Phone[]>([])
const plans = ref<Plan[]>([])
const addonServices = ref<AddonService[]>([])

// Methods
const searchCustomer = async () => {
  if (!customerName.value.trim()) {
    ElMessage.warning('고객명을 입력해주세요')
    return
  }

  try {
    const customers = await customerStore.searchCustomers(customerName.value)
    if (customers.length === 0) {
      ElMessage.info('검색된 고객이 없습니다')
    } else if (customers.length === 1) {
      handleCustomerSelected(customers[0])
    } else {
      searchResults.value = customers
      showCustomerSearchDialog.value = true
    }
  } catch (error) {
    ElMessage.error('고객 조회 중 오류가 발생했습니다')
    console.error(error)
  }
}

const createCustomer = () => {
  showCustomerCreateDialog.value = true
}

const resetCustomer = () => {
  selectedCustomer.value = null
  customerName.value = ''
  currentOrder.value = null
}

const handleCustomerSelected = async (customer: Customer) => {
  selectedCustomer.value = customer
  customerName.value = customer.name
  
  // 계약이 있으면 주문 정보를 가져옴
  if (customer.contracts && customer.contracts.length > 0) {
    await loadCurrentOrder(customer.contracts[0].orderId)
  }
}

const handleCustomerCreated = (customer: Customer) => {
  selectedCustomer.value = customer
  customerName.value = customer.name
  showCustomerCreateDialog.value = false
}

// Computed properties
const latestContract = computed(() => {
  if (!selectedCustomer.value?.contracts || selectedCustomer.value.contracts.length === 0) {
    return null
  }
  // 생성일 기준으로 최신 계약 반환
  return selectedCustomer.value.contracts.reduce((latest, current) => {
    return new Date(current.createdAt) > new Date(latest.createdAt) ? current : latest
  })
})

const mode = computed(() => {
  return latestContract.value ? 'modify' : 'new'
})

const formatDate = (dateString: string) => {
  const date = new Date(dateString)
  return date.toLocaleDateString('ko-KR', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit'
  })
}

// 주문 정보 로드
const loadCurrentOrder = async (orderId: number) => {
  try {
    currentOrder.value = await orderApi.getOrderById(orderId)
  } catch (error) {
    console.error('Failed to load order:', error)
    currentOrder.value = null
  }
}

// 제품 정보 로드
const loadProducts = async () => {
  try {
    const [phonesResponse, plansResponse, addonResponse] = await Promise.all([
      productApi.searchPhones({ type: 'PHONE' }),
      productApi.searchPlans({ type: 'PLAN' }),
      productApi.searchAddonServices({ type: 'ADDON' })
    ])
    
    phones.value = phonesResponse as Phone[]
    plans.value = plansResponse as Plan[]
    addonServices.value = addonResponse as AddonService[]
  } catch (error) {
    console.error('Failed to load products:', error)
  }
}

// 제품명 조회
const getProductName = (code: string, type: 'phone' | 'plan') => {
  if (type === 'phone') {
    const phone = phones.value.find(p => p.code === code)
    return phone ? `${phone.manufacturer} ${phone.name}` : code
  } else {
    const plan = plans.value.find(p => p.code === code)
    return plan ? plan.name : code
  }
}

// 부가서비스명 조회
const getAddonServiceNames = (codes: string[]) => {
  return codes.map(code => {
    const addon = addonServices.value.find(a => a.code === code)
    return addon ? addon.name : code
  }).join(', ')
}

// Import ElMessage for notifications
import { ElMessage } from 'element-plus'

// Lifecycle
onMounted(() => {
  loadProducts()
})
</script>

<style scoped>
.mobile-page {
  height: 100vh;
  width: 100vw;
  display: flex;
  flex-direction: column;
  background-color: #f5f5f5;
}

.page-header {
  background-color: #409eff;
  color: white;
  padding: 20px;
  text-align: center;
  box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.page-title {
  font-size: 24px;
  font-weight: bold;
  margin: 0;
}

.customer-section {
  padding: 20px;
  background-color: white;
  margin: 10px;
  border-radius: 8px;
  box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.customer-search {
  display: flex;
  flex-direction: row;
  gap: 10px;
  align-items: center;
}

.customer-input {
  flex: 1;
}

.customer-search .el-button {
  white-space: nowrap;
}

.selected-customer {
  margin-top: 20px;
  padding: 15px;
  background-color: #f8f9fa;
  border-radius: 6px;
  border-left: 4px solid #409eff;
}

.customer-info p, .contract-info p {
  margin: 5px 0;
  font-size: 14px;
}

.contract-info {
  margin-top: 15px;
  padding-top: 15px;
  border-top: 1px solid #dee2e6;
}

.order-items {
  margin-top: 10px;
}

.order-item-right {
  text-align: left;
  margin: 5px 0;
  font-size: 14px;
}

.mode-section {
  padding: 20px;
  background-color: white;
  margin: 10px;
  border-radius: 8px;
  box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.mode-display {
  text-align: center;
}

.mode-display h3 {
  margin: 0;
  color: #409eff;
  font-size: 20px;
  font-weight: bold;
}

.flow-section {
  flex: 1;
  padding: 20px;
  margin: 10px;
  background-color: white;
  border-radius: 8px;
  box-shadow: 0 2px 4px rgba(0,0,0,0.1);
  overflow-y: auto;
}
</style>
