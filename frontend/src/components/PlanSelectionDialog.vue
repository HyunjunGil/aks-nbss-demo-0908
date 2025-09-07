<template>
  <el-dialog
    v-model="dialogVisible"
    title="요금제 선택"
    width="90%"
    :close-on-click-modal="true"
  >
    <div class="plan-selection-dialog">
      <!-- 검색 필터 -->
      <div class="search-filter">
        <el-input
          v-model="searchKeyword"
          placeholder="요금제명으로 검색"
          @input="filterPlans"
          class="search-input"
        >
          <template #prefix>
            <el-icon><Search /></el-icon>
          </template>
        </el-input>
      </div>

      <!-- 요금제 목록 -->
      <div class="plan-list">
        <div
          v-for="plan in filteredPlans"
          :key="plan.id"
          class="plan-item"
          @click="selectPlan(plan)"
        >
          <div class="plan-info">
            <div class="plan-name">{{ plan.name }}</div>
            <div class="plan-details">
              <div class="plan-description">
                {{ plan.description }}
              </div>
            </div>
            <div v-if="plan.description" class="plan-description">
              {{ plan.description }}
            </div>
          </div>
          <div class="plan-price">
            <span class="price">{{ plan.price.toLocaleString() }}원</span>
            <el-button type="primary" size="small">선택</el-button>
          </div>
        </div>
      </div>

      <!-- 로딩 상태 -->
      <div v-if="loading" class="loading">
        <el-icon class="is-loading"><Loading /></el-icon>
        <span>로딩 중...</span>
      </div>

      <!-- 검색 결과 없음 -->
      <div v-else-if="filteredPlans.length === 0" class="no-results">
        <p>검색 결과가 없습니다.</p>
      </div>
    </div>
  </el-dialog>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { Search, Loading } from '@element-plus/icons-vue'
import { productApi } from '../api/productApi'
import type { Plan } from '../types/product'

interface Props {
  modelValue: boolean
}

interface Emits {
  (e: 'update:modelValue', value: boolean): void
  (e: 'plan-selected', plan: Plan): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

// Reactive data
const plans = ref<Plan[]>([])
const filteredPlans = ref<Plan[]>([])
const searchKeyword = ref('')
const loading = ref(false)

// Computed properties
const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

// Methods
const loadPlans = async () => {
  loading.value = true
  try {
    const response = await productApi.searchPlans({ type: 'PLAN' })
    plans.value = response as Plan[]
    filteredPlans.value = [...plans.value]
  } catch (error) {
    console.error('Failed to load plans:', error)
    // Mock data for development
    plans.value = [
      {
        id: 1,
        code: 'PLAN001',
        name: 'KT 5G 슬림',
        description: '기본 5G 요금제로 데이터 1GB 제공',
        price: 22000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:45'
      },
      {
        id: 2,
        code: 'PLAN002',
        name: 'KT 5G 라이트',
        description: '경제적인 5G 요금제로 데이터 3GB 제공',
        price: 27500,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:45'
      },
      {
        id: 3,
        code: 'PLAN003',
        name: 'KT 5G 스탠다드',
        description: '표준 5G 요금제로 데이터 5GB 제공',
        price: 33000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:45'
      }
    ]
    filteredPlans.value = [...plans.value]
  } finally {
    loading.value = false
  }
}

const filterPlans = () => {
  if (!searchKeyword.value.trim()) {
    filteredPlans.value = [...plans.value]
    return
  }

  const keyword = searchKeyword.value.toLowerCase()
  filteredPlans.value = plans.value.filter(plan => 
    plan.name.toLowerCase().includes(keyword) ||
    plan.description?.toLowerCase().includes(keyword)
  )
}

const selectPlan = (plan: Plan) => {
  emit('plan-selected', plan)
  dialogVisible.value = false
}

// Lifecycle
onMounted(() => {
  loadPlans()
})
</script>

<style scoped>
.plan-selection-dialog {
  padding: 20px 0;
}

.search-filter {
  margin-bottom: 20px;
}

.search-input {
  width: 100%;
}

.plan-list {
  display: flex;
  flex-direction: column;
  gap: 15px;
  max-height: 400px;
  overflow-y: auto;
}

.plan-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 20px;
  background-color: #f8f9fa;
  border: 1px solid #e1e5e9;
  border-radius: 8px;
  cursor: pointer;
  transition: all 0.2s ease;
}

.plan-item:hover {
  background-color: #e8f4fd;
  border-color: #409eff;
  transform: translateY(-2px);
  box-shadow: 0 4px 8px rgba(0,0,0,0.1);
}

.plan-info {
  flex: 1;
}

.plan-name {
  font-size: 18px;
  font-weight: bold;
  color: #333;
  margin-bottom: 10px;
}

.plan-details {
  margin-bottom: 10px;
}

.plan-features {
  display: flex;
  gap: 15px;
  margin-bottom: 8px;
}

.feature {
  font-size: 12px;
  padding: 4px 8px;
  border-radius: 4px;
  font-weight: 500;
}

.feature.data {
  background-color: #e1f3d8;
  color: #67c23a;
}

.feature.voice {
  background-color: #fdf6ec;
  color: #e6a23c;
}

.feature.sms {
  background-color: #fef0f0;
  color: #f56c6c;
}

.plan-contract {
  margin-top: 8px;
}

.contract-period {
  font-size: 12px;
  color: #909399;
  background-color: #f4f4f5;
  padding: 4px 8px;
  border-radius: 4px;
}

.plan-description {
  font-size: 12px;
  color: #999;
  line-height: 1.4;
}

.plan-price {
  display: flex;
  flex-direction: column;
  align-items: flex-end;
  gap: 10px;
}

.price {
  font-size: 18px;
  font-weight: bold;
  color: #f56c6c;
}

.loading, .no-results {
  text-align: center;
  padding: 40px;
  color: #909399;
}

.loading {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 10px;
}

.is-loading {
  animation: rotating 2s linear infinite;
}

@keyframes rotating {
  0% {
    transform: rotate(0deg);
  }
  100% {
    transform: rotate(360deg);
  }
}

:deep(.el-button) {
  border-radius: 6px;
}
</style>
