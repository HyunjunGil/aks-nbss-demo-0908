<template>
  <div class="registration-flow">
    <h2>신규 가입</h2>
    
    <!-- 전화번호 입력 -->
    <div class="form-section">
      <h3>전화번호</h3>
      <el-input
        v-model="phoneNumber"
        placeholder="전화번호를 입력하세요 (예: 010-1234-5678)"
        class="phone-input"
        @input="validatePhoneNumber"
      />
      <div v-if="phoneError" class="error-message">{{ phoneError }}</div>
    </div>

    <!-- 핸드폰 선택 -->
    <div class="form-section">
      <h3>핸드폰 선택 <span class="required">*</span></h3>
      <div class="selection-display">
        <div v-if="selectedPhone" class="selected-item">
          <span>{{ selectedPhone.manufacturer }} {{ selectedPhone.name }}</span>
          <span class="price">{{ selectedPhone.price.toLocaleString() }}원</span>
          <el-button @click="removePhone" type="danger" size="small" @click.stop>제거</el-button>
        </div>
        <el-button v-else @click="showPhoneDialog = true" type="primary">핸드폰 선택</el-button>
      </div>
    </div>

    <!-- 요금제 선택 -->
    <div class="form-section">
      <h3>요금제 선택 <span class="required">*</span></h3>
      <div class="selection-display">
        <div v-if="selectedPlan" class="selected-item">
          <span>{{ selectedPlan.name }}</span>
          <span class="price">{{ selectedPlan.price.toLocaleString() }}원</span>
          <el-button @click="removePlan" type="danger" size="small" @click.stop>제거</el-button>
        </div>
        <el-button v-else @click="showPlanDialog = true" type="primary">요금제 선택</el-button>
      </div>
    </div>

    <!-- 부가서비스 선택 -->
    <div class="form-section">
      <h3>부가서비스 선택</h3>
      <div class="addon-services">
        <div v-for="service in selectedAddonServices" :key="service.id" class="selected-item">
          <span>{{ service.name }}</span>
          <span class="price">{{ service.price.toLocaleString() }}원</span>
          <el-button @click="removeAddonService(service.id)" type="danger" size="small" @click.stop>제거</el-button>
        </div>
        <el-button @click="showAddonDialog = true" type="primary">부가서비스 추가</el-button>
      </div>
    </div>

    <!-- 가격 요약 -->
    <div class="price-summary">
      <h3>가격 요약</h3>
      <div class="price-breakdown">
        <div class="price-row">
          <span>핸드폰:</span>
          <span>{{ selectedPhone ? selectedPhone.price.toLocaleString() : 0 }}원</span>
        </div>
        <div class="price-row">
          <span>요금제:</span>
          <span>{{ selectedPlan ? selectedPlan.price.toLocaleString() : 0 }}원</span>
        </div>
        <div class="price-row">
          <span>부가서비스:</span>
          <span>{{ addonServicesTotal.toLocaleString() }}원</span>
        </div>
        <div class="price-row total">
          <span>총 금액:</span>
          <span>{{ totalPrice.toLocaleString() }}원</span>
        </div>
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
        주문하기
      </el-button>
    </div>

    <!-- 핸드폰 선택 팝업 -->
    <PhoneSelectionDialog
      v-model="showPhoneDialog"
      @phone-selected="handlePhoneSelected"
    />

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
import { ref, computed } from 'vue'
import { ElMessage } from 'element-plus'
import { orderApi } from '../api/orderApi'
import type { Customer, Phone, Plan, AddonService } from '../types'
import PhoneSelectionDialog from './PhoneSelectionDialog.vue'
import PlanSelectionDialog from './PlanSelectionDialog.vue'
import AddonSelectionDialog from './AddonSelectionDialog.vue'

interface Props {
  customer: Customer | null
}

const props = defineProps<Props>()

// Reactive data
const phoneNumber = ref('')
const phoneError = ref('')
const selectedPhone = ref<Phone | null>(null)
const selectedPlan = ref<Plan | null>(null)
const selectedAddonServices = ref<AddonService[]>([])
const showPhoneDialog = ref(false)
const showPlanDialog = ref(false)
const showAddonDialog = ref(false)
const creatingOrder = ref(false)

// Computed properties
const addonServicesTotal = computed(() => {
  return selectedAddonServices.value.reduce((total, service) => total + service.price, 0)
})

const totalPrice = computed(() => {
  const phonePrice = selectedPhone.value?.price || 0
  const planPrice = selectedPlan.value?.price || 0
  return phonePrice + planPrice + addonServicesTotal.value
})

const canCreateOrder = computed(() => {
  return phoneNumber.value && 
         selectedPhone.value && 
         selectedPlan.value && 
         !phoneError.value &&
         props.customer
})

// Methods
const validatePhoneNumber = () => {
  const phoneRegex = /^010-\d{4}-\d{4}$/
  if (!phoneNumber.value) {
    phoneError.value = ''
  } else if (!phoneRegex.test(phoneNumber.value)) {
    phoneError.value = '올바른 전화번호 형식을 입력해주세요 (010-XXXX-XXXX)'
  } else {
    phoneError.value = ''
  }
}

const handlePhoneSelected = (phone: Phone) => {
  selectedPhone.value = phone
  showPhoneDialog.value = false
}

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

const removePhone = () => {
  selectedPhone.value = null
}

const removePlan = () => {
  selectedPlan.value = null
}

const removeAddonService = (id: string) => {
  selectedAddonServices.value = selectedAddonServices.value.filter(s => s.id !== id)
}

const createOrder = async () => {
  if (!props.customer || !canCreateOrder.value) {
    ElMessage.warning('필수 정보를 모두 입력해주세요')
    return
  }

  creatingOrder.value = true
  
  try {
    const orderData = {
      customerId: props.customer.id,
      phoneNumber: phoneNumber.value,
      planCode: selectedPlan.value!.code,
      deviceCode: selectedPhone.value!.code,
      addonServiceCodes: selectedAddonServices.value.map(s => s.code),
      quantity: 1
    }

    console.log('Order data being sent:', orderData)
    const response = await orderApi.createOrder(orderData)
    
    ElMessage.success('주문이 성공적으로 생성되었습니다!')
    
    // 주문 완료 후 정보 표시
    const order = response
    ElMessage.info(`주문번호: ${order.orderNo}, 전화번호: ${order.phoneNumber}, 요금제: ${order.planCode}`)
    
  } catch (error) {
    ElMessage.error('주문 생성 중 오류가 발생했습니다')
    console.error('Order creation error:', error)
  } finally {
    creatingOrder.value = false
  }
}
</script>

<style scoped>
.registration-flow {
  padding: 20px;
}

.form-section {
  margin-bottom: 25px;
  padding: 15px;
  background-color: #f8f9fa;
  border-radius: 8px;
}

.form-section h3 {
  margin-bottom: 15px;
  color: #333;
  font-size: 18px;
}

.required {
  color: #f56c6c;
}

.phone-input {
  width: 100%;
}

.error-message {
  color: #f56c6c;
  font-size: 12px;
  margin-top: 5px;
}

.selection-display {
  min-height: 50px;
}

.selected-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px;
  background-color: white;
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

.price-summary {
  margin: 25px 0;
  padding: 20px;
  background-color: #f0f9ff;
  border-radius: 8px;
  border: 1px solid #b3d8ff;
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
  font-size: 18px;
  color: #409eff;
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
