<template>
  <div class="modification-flow">
    <h2>계약 변경</h2>
    

    <!-- 변경할 정보 선택 -->
    <div class="modification-section">
      <h3>변경할 정보 선택</h3>
      
      <!-- 요금제 변경 -->
      <div class="form-section">
        <h4>요금제 변경</h4>
        <div class="selection-display">
          <div v-if="selectedPlan" class="selected-item">
            <span>{{ selectedPlan.name }}</span>
            <span class="price">{{ selectedPlan.price.toLocaleString() }}원</span>
            <el-button @click="removePlan" type="danger" size="small" @click.stop>제거</el-button>
          </div>
          <el-button v-else @click="showPlanDialog = true" type="primary">요금제 변경</el-button>
        </div>
      </div>

      <!-- 부가서비스 변경 -->
      <div class="form-section">
        <h4>부가서비스 변경</h4>
        <div class="addon-services">
          <div v-for="service in selectedAddonServices" :key="service.id" class="selected-item">
            <span>{{ service.name }}</span>
            <span class="price">{{ service.price.toLocaleString() }}원</span>
            <el-button @click="removeAddonService(service.id)" type="danger" size="small" @click.stop>제거</el-button>
          </div>
          <el-button @click="showAddonDialog = true" type="primary">부가서비스 추가</el-button>
        </div>
      </div>
    </div>

    <!-- 가격 비교 -->
    <div class="price-comparison">
      <h3>가격 비교</h3>
      <div class="comparison-grid">
        <div class="comparison-column">
          <h4>현재</h4>
          <div class="price-breakdown">
            <div class="price-row">
              <span>요금제:</span>
              <span>{{ existingPlanPrice.toLocaleString() }}원</span>
            </div>
            <div class="price-row">
              <span>부가서비스:</span>
              <span>{{ existingAddonServicesTotal.toLocaleString() }}원</span>
            </div>
            <div class="price-row total">
              <span>월납입금:</span>
              <span>{{ existingMonthlyTotal.toLocaleString() }}원</span>
            </div>
          </div>
        </div>
        
        <div class="comparison-column">
          <h4>변경 후</h4>
          <div class="price-breakdown">
            <div class="price-row">
              <span>요금제:</span>
              <span>{{ (selectedPlan?.price || existingPlanPrice).toLocaleString() }}원</span>
            </div>
            <div class="price-row">
              <span>부가서비스:</span>
              <span>{{ newAddonServicesTotal.toLocaleString() }}원</span>
            </div>
            <div class="price-row total">
              <span>월납입금:</span>
              <span>{{ newMonthlyTotal.toLocaleString() }}원</span>
            </div>
          </div>
        </div>
      </div>
      
      <div class="price-difference">
        <span>월납입금 차이:</span>
        <span :class="priceDifferenceClass">{{ priceDifferenceText }}</span>
      </div>
    </div>

    <!-- 주문 버튼 -->
    <div class="order-section">
      <el-button 
        @click="createOrder" 
        type="success" 
        size="large" 
        :disabled="!canCreateOrder"
        :loading="creatingOrder"
      >
        변경 주문하기
      </el-button>
    </div>

    <!-- 요금제 선택 팝업 -->
    <PlanSelectionDialog
      v-model="showPlanDialog"
      @plan-selected="handlePlanSelected"
    />

    <!-- 부가서비스 선택 팝업 -->
    <AddonSelectionDialog
      v-model="showAddonDialog"
      @addon-selected="handleAddonSelected"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { orderApi } from '../api/orderApi'
import { productApi } from '../api/productApi'
import type { Customer, Plan, AddonService, Contract, Order } from '../types'
import PlanSelectionDialog from './PlanSelectionDialog.vue'
import AddonSelectionDialog from './AddonSelectionDialog.vue'

interface Props {
  customer: Customer | null
  currentOrder: Order | null
}

const props = defineProps<Props>()

// Reactive data
const selectedPlan = ref<Plan | null>(null)
const selectedAddonServices = ref<AddonService[]>([])
const showPlanDialog = ref(false)
const showAddonDialog = ref(false)
const creatingOrder = ref(false)
const plans = ref<Plan[]>([])
const addonServices = ref<AddonService[]>([])

// Computed properties
const existingPlanPrice = computed(() => {
  if (!props.currentOrder) return 0
  // planCode로 실제 요금제 가격을 찾아야 함
  const plan = plans.value.find(p => p.code === props.currentOrder!.planCode)
  return plan ? plan.price : 0
})

const existingAddonServicesTotal = computed(() => {
  if (!props.currentOrder?.addonServiceCodes) return 0
  return props.currentOrder.addonServiceCodes.reduce((total, code) => {
    const addon = addonServices.value.find(a => a.code === code)
    return total + (addon ? addon.price : 0)
  }, 0)
})

const existingMonthlyTotal = computed(() => {
  return existingPlanPrice.value + existingAddonServicesTotal.value
})

const newAddonServicesTotal = computed(() => {
  return selectedAddonServices.value.reduce((total, service) => total + service.price, 0)
})

const newMonthlyTotal = computed(() => {
  const planPrice = selectedPlan.value?.price || existingPlanPrice.value
  return planPrice + newAddonServicesTotal.value
})

const priceDifference = computed(() => {
  return newMonthlyTotal.value - existingMonthlyTotal.value
})

const priceDifferenceText = computed(() => {
  const diff = priceDifference.value
  if (diff === 0) return '변동 없음'
  const sign = diff > 0 ? '+' : ''
  return `${sign}${diff.toLocaleString()}원`
})

const priceDifferenceClass = computed(() => {
  const diff = priceDifference.value
  if (diff === 0) return 'no-change'
  return diff > 0 ? 'increase' : 'decrease'
})

const canCreateOrder = computed(() => {
  return props.customer && props.currentOrder && 
         (selectedPlan.value || selectedAddonServices.value.length > 0)
})

// Methods
const handlePlanSelected = (plan: Plan) => {
  selectedPlan.value = plan
  showPlanDialog.value = false
}

const handleAddonSelected = (addon: AddonService) => {
  if (!selectedAddonServices.value.find(s => s.id === addon.id)) {
    selectedAddonServices.value.push(addon)
  }
  showAddonDialog.value = false
}

const removePlan = () => {
  selectedPlan.value = null
}

const removeAddonService = (id: string) => {
  selectedAddonServices.value = selectedAddonServices.value.filter(s => s.id !== id)
}

const createOrder = async () => {
  if (!props.customer || !props.currentOrder || !canCreateOrder.value) {
    ElMessage.warning('필수 정보를 모두 입력해주세요')
    return
  }

  creatingOrder.value = true
  
  try {
    const orderData = {
      customerId: props.customer.id,
      phoneNumber: props.currentOrder.phoneNumber,
      planCode: selectedPlan.value?.code || props.currentOrder.planCode,
      deviceCode: props.currentOrder.deviceCode,
      addonServiceCodes: selectedAddonServices.value.map(s => s.code),
      quantity: 1
    }

    const response = await orderApi.createOrder(orderData)
    
    ElMessage.success('변경 주문이 성공적으로 생성되었습니다!')
    
    // 주문 완료 후 정보 표시
    const order = response
    ElMessage.info(`변경 완료: 주문번호 ${order.orderNo}, 월납입금: ${existingMonthlyTotal.value.toLocaleString()}원`)
    
  } catch (error) {
    ElMessage.error('변경 주문 생성 중 오류가 발생했습니다')
    console.error('Modification order creation error:', error)
  } finally {
    creatingOrder.value = false
  }
}

// Load products
const loadProducts = async () => {
  try {
    const [plansResponse, addonResponse] = await Promise.all([
      productApi.searchPlans({ type: 'PLAN' }),
      productApi.searchAddonServices({ type: 'ADDON' })
    ])
    
    plans.value = plansResponse as Plan[]
    addonServices.value = addonResponse as AddonService[]
  } catch (error) {
    console.error('Failed to load products:', error)
  }
}

// Initialize with existing addon services if no new selection
onMounted(() => {
  loadProducts()
})
</script>

<style scoped>
.modification-flow {
  padding: 20px;
}

.modification-section, .price-comparison {
  margin-bottom: 25px;
  padding: 20px;
  background-color: #f8f9fa;
  border-radius: 8px;
}

.modification-section h3, .price-comparison h3 {
  margin-bottom: 20px;
  color: #333;
  font-size: 18px;
}

.form-section {
  margin-bottom: 20px;
  padding: 15px;
  background-color: white;
  border-radius: 6px;
  border: 1px solid #e1e5e9;
}

.form-section h4 {
  margin-bottom: 15px;
  color: #555;
  font-size: 16px;
}

.selection-display {
  min-height: 50px;
}

.selected-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px;
  background-color: #f8f9fa;
  border: 1px solid #dcdfe6;
  border-radius: 6px;
  margin-bottom: 10px;
}

.price {
  font-weight: bold;
  color: #409eff;
}

.addon-services {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.price-comparison {
  background-color: #f0f9ff;
  border: 1px solid #b3d8ff;
}

.comparison-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 20px;
  margin-bottom: 20px;
}

.comparison-column {
  padding: 15px;
  background-color: white;
  border-radius: 6px;
  border: 1px solid #e1e5e9;
}

.comparison-column h4 {
  text-align: center;
  margin-bottom: 15px;
  color: #409eff;
  font-size: 16px;
}

.price-breakdown {
  margin-top: 15px;
}

.price-row {
  display: flex;
  justify-content: space-between;
  padding: 8px 0;
  border-bottom: 1px solid #e1e5e9;
}

.price-row.total {
  border-top: 2px solid #409eff;
  border-bottom: none;
  font-weight: bold;
  font-size: 16px;
  color: #409eff;
}

.price-difference {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 15px;
  background-color: white;
  border-radius: 6px;
  border: 1px solid #e1e5e9;
  font-weight: bold;
  font-size: 18px;
}

.price-difference .increase {
  color: #f56c6c;
}

.price-difference .decrease {
  color: #67c23a;
}

.price-difference .no-change {
  color: #909399;
}

.order-section {
  text-align: center;
  margin-top: 30px;
}

.order-section .el-button {
  width: 200px;
  height: 50px;
  font-size: 18px;
}
</style>
