<template>
  <el-dialog
    v-model="dialogVisible"
    title="핸드폰 선택"
    width="90%"
    :close-on-click-modal="true"
  >
    <div class="phone-selection-dialog">
      <!-- 검색 필터 -->
      <div class="search-filter">
        <el-input
          v-model="searchKeyword"
          placeholder="브랜드, 제품명으로 검색"
          @input="filterPhones"
          class="search-input"
        >
          <template #prefix>
            <el-icon><Search /></el-icon>
          </template>
        </el-input>
      </div>

      <!-- 핸드폰 목록 -->
      <div class="phone-list">
        <div
          v-for="phone in filteredPhones"
          :key="phone.id"
          class="phone-item"
          @click="selectPhone(phone)"
        >
          <div class="phone-info">
            <div class="phone-brand-model">
              <span class="brand">{{ phone.manufacturer }}</span>
              <span class="model">{{ phone.name }}</span>
            </div>
            <div class="phone-details">
              <span class="code">{{ phone.code }}</span>
            </div>
            <div v-if="phone.description" class="phone-description">
              {{ phone.description }}
            </div>
          </div>
          <div class="phone-price">
            <span class="price">{{ phone.price.toLocaleString() }}원</span>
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
      <div v-else-if="filteredPhones.length === 0" class="no-results">
        <p>검색 결과가 없습니다.</p>
      </div>
    </div>
  </el-dialog>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { Search, Loading } from '@element-plus/icons-vue'
import { productApi } from '../api/productApi'
import type { Phone } from '../types/product'

interface Props {
  modelValue: boolean
}

interface Emits {
  (e: 'update:modelValue', value: boolean): void
  (e: 'phone-selected', phone: Phone): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

// Reactive data
const phones = ref<Phone[]>([])
const filteredPhones = ref<Phone[]>([])
const searchKeyword = ref('')
const loading = ref(false)

// Computed properties
const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

// Methods
const loadPhones = async () => {
  loading.value = true
  try {
    const response = await productApi.searchPhones({ type: 'PHONE' })
    phones.value = response as Phone[]
    filteredPhones.value = [...phones.value]
  } catch (error) {
    console.error('Failed to load phones:', error)
    // Mock data for development
    phones.value = [
      {
        id: 1,
        code: 'DEV001',
        name: 'Galaxy S24 Ultra',
        price: 1850000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:41',
        model: 'SM-S928N',
        manufacturer: 'Samsung'
      },
      {
        id: 2,
        code: 'DEV002',
        name: 'Galaxy S24+',
        price: 1350000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:41',
        model: 'SM-S926N',
        manufacturer: 'Samsung'
      },
      {
        id: 3,
        code: 'DEV003',
        name: 'Galaxy S24',
        price: 1150000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:41',
        model: 'SM-S921N',
        manufacturer: 'Samsung'
      }
    ]
    filteredPhones.value = [...phones.value]
  } finally {
    loading.value = false
  }
}

const filterPhones = () => {
  if (!searchKeyword.value.trim()) {
    filteredPhones.value = [...phones.value]
    return
  }

  const keyword = searchKeyword.value.toLowerCase()
  filteredPhones.value = phones.value.filter(phone => 
    phone.manufacturer.toLowerCase().includes(keyword) ||
    phone.model.toLowerCase().includes(keyword) ||
    phone.name.toLowerCase().includes(keyword)
  )
}

const selectPhone = (phone: Phone) => {
  emit('phone-selected', phone)
  dialogVisible.value = false
}

// Lifecycle
onMounted(() => {
  loadPhones()
})
</script>

<style scoped>
.phone-selection-dialog {
  padding: 20px 0;
}

.search-filter {
  margin-bottom: 20px;
}

.search-input {
  width: 100%;
}

.phone-list {
  display: flex;
  flex-direction: column;
  gap: 15px;
  max-height: 400px;
  overflow-y: auto;
}

.phone-item {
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

.phone-item:hover {
  background-color: #e8f4fd;
  border-color: #409eff;
  transform: translateY(-2px);
  box-shadow: 0 4px 8px rgba(0,0,0,0.1);
}

.phone-info {
  flex: 1;
}

.phone-brand-model {
  margin-bottom: 8px;
}

.brand {
  font-size: 16px;
  font-weight: bold;
  color: #409eff;
  margin-right: 10px;
}

.model {
  font-size: 18px;
  font-weight: bold;
  color: #333;
}

.phone-details {
  display: flex;
  gap: 15px;
  margin-bottom: 8px;
}

.phone-details .code {
  font-size: 14px;
  color: #666;
  background-color: #f0f0f0;
  padding: 4px 8px;
  border-radius: 4px;
}

.phone-description {
  font-size: 12px;
  color: #999;
  line-height: 1.4;
}

.phone-price {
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
