<template>
  <el-dialog
    v-model="dialogVisible"
    title="부가서비스 선택"
    width="90%"
    :close-on-click-modal="true"
  >
    <div class="addon-selection-dialog">
      <!-- 검색 필터 -->
      <div class="search-filter">
        <el-input
          v-model="searchKeyword"
          placeholder="부가서비스명으로 검색"
          @input="filterAddons"
          class="search-input"
        >
          <template #prefix>
            <el-icon><Search /></el-icon>
          </template>
        </el-input>
      </div>

      <!-- 부가서비스 목록 -->
      <div class="addon-list">
        <div
          v-for="addon in filteredAddons"
          :key="addon.id"
          class="addon-item"
          @click="selectAddon(addon)"
        >
          <div class="addon-info">
            <div class="addon-name">{{ addon.name }}</div>
            <div class="addon-details">
              <span class="code">{{ addon.code }}</span>
            </div>
            <div v-if="addon.description" class="addon-description">
              {{ addon.description }}
            </div>
          </div>
          <div class="addon-price">
            <span class="price">{{ addon.price.toLocaleString() }}원</span>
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
      <div v-else-if="filteredAddons.length === 0" class="no-results">
        <p>검색 결과가 없습니다.</p>
      </div>
    </div>
  </el-dialog>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { Search, Loading } from '@element-plus/icons-vue'
import { productApi } from '../api/productApi'
import type { AddonService } from '../types/product'

interface Props {
  modelValue: boolean
}

interface Emits {
  (e: 'update:modelValue', value: boolean): void
  (e: 'addon-selected', addon: AddonService): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

// Reactive data
const addons = ref<AddonService[]>([])
const filteredAddons = ref<AddonService[]>([])
const searchKeyword = ref('')
const loading = ref(false)

// Computed properties
const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

// Methods
const loadAddons = async () => {
  loading.value = true
  try {
    const response = await productApi.searchAddonServices({ type: 'ADDON' })
    addons.value = response as AddonService[]
    filteredAddons.value = [...addons.value]
  } catch (error) {
    console.error('Failed to load addon services:', error)
    // Mock data for development
    addons.value = [
      {
        id: 1,
        code: 'ADDON001',
        name: 'KT 5G 데이터 추가',
        description: '5GB 데이터 추가 제공',
        price: 11000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:50'
      },
      {
        id: 2,
        code: 'ADDON002',
        name: 'KT 5G 데이터 추가 플러스',
        description: '10GB 데이터 추가 제공',
        price: 22000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:50'
      },
      {
        id: 3,
        code: 'ADDON003',
        name: 'KT 5G 데이터 추가 프로',
        description: '20GB 데이터 추가 제공',
        price: 33000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:50'
      },
      {
        id: 4,
        code: 'ADDON004',
        name: 'KT 5G 데이터 추가 맥스',
        description: '50GB 데이터 추가 제공',
        price: 55000,
        status: 'ACTIVE',
        createdAt: '2025-08-30T04:25:50'
      }
    ]
    filteredAddons.value = [...addons.value]
  } finally {
    loading.value = false
  }
}

const filterAddons = () => {
  if (!searchKeyword.value.trim()) {
    filteredAddons.value = [...addons.value]
    return
  }

  const keyword = searchKeyword.value.toLowerCase()
  filteredAddons.value = addons.value.filter(addon => 
    addon.name.toLowerCase().includes(keyword) ||
    addon.description?.toLowerCase().includes(keyword) ||
    addon.code.toLowerCase().includes(keyword)
  )
}

const selectAddon = (addon: AddonService) => {
  emit('addon-selected', addon)
  dialogVisible.value = false
}

// Lifecycle
onMounted(() => {
  loadAddons()
})
</script>

<style scoped>
.addon-selection-dialog {
  padding: 20px 0;
}

.search-filter {
  margin-bottom: 20px;
}

.search-input {
  width: 100%;
}

.addon-list {
  display: flex;
  flex-direction: column;
  gap: 15px;
  max-height: 400px;
  overflow-y: auto;
}

.addon-item {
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

.addon-item:hover {
  background-color: #e8f4fd;
  border-color: #409eff;
  transform: translateY(-2px);
  box-shadow: 0 4px 8px rgba(0,0,0,0.1);
}

.addon-info {
  flex: 1;
}

.addon-name {
  font-size: 18px;
  font-weight: bold;
  color: #333;
  margin-bottom: 10px;
}

.addon-details {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-bottom: 8px;
}

.code {
  font-size: 12px;
  color: #666;
  background-color: #f0f0f0;
  padding: 4px 8px;
  border-radius: 4px;
}

.addon-description {
  font-size: 12px;
  color: #999;
  line-height: 1.4;
}

.addon-price {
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
