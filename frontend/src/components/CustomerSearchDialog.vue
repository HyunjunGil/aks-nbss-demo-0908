<template>
  <el-dialog
    v-model="dialogVisible"
    title="고객 검색 결과"
    width="90%"
    :close-on-click-modal="true"
  >
    <div class="customer-search-dialog">
      <div v-if="customers.length === 0" class="no-results">
        <p>검색된 고객이 없습니다.</p>
      </div>
      
      <div v-else class="customer-list">
        <div
          v-for="customer in customers"
          :key="customer.id"
          class="customer-item"
          @click="selectCustomer(customer)"
        >
          <div class="customer-info">
            <div class="customer-name">{{ customer.name }}</div>
            <div class="customer-details">
              <span class="birth-date">생년월일: {{ formatDate(customer.birthday) }}</span>
              <span class="email">이메일: {{ customer.email }}</span>
            </div>
            <div v-if="customer.contracts && customer.contracts.length > 0" class="contract-info">
              <span class="contract-status">계약 상태: {{ customer.contracts[0].status }}</span>
            </div>
          </div>
          <div class="select-button">
            <el-button type="primary" size="small">선택</el-button>
          </div>
        </div>
      </div>
    </div>
  </el-dialog>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import type { Customer } from '../types/customer'

interface Props {
  modelValue: boolean
  customers: Customer[]
}

interface Emits {
  (e: 'update:modelValue', value: boolean): void
  (e: 'customer-selected', customer: Customer): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

// Computed properties
const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

// Methods
const formatDate = (dateString: string) => {
  const date = new Date(dateString)
  return date.toLocaleDateString('ko-KR')
}

const selectCustomer = (customer: Customer) => {
  emit('customer-selected', customer)
  dialogVisible.value = false
}
</script>

<style scoped>
.customer-search-dialog {
  padding: 20px 0;
}

.no-results {
  text-align: center;
  padding: 40px;
  color: #909399;
}

.customer-list {
  display: flex;
  flex-direction: column;
  gap: 15px;
}

.customer-item {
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

.customer-item:hover {
  background-color: #e8f4fd;
  border-color: #409eff;
  transform: translateY(-2px);
  box-shadow: 0 4px 8px rgba(0,0,0,0.1);
}

.customer-info {
  flex: 1;
}

.customer-name {
  font-size: 18px;
  font-weight: bold;
  color: #333;
  margin-bottom: 8px;
}

.customer-details {
  display: flex;
  flex-direction: column;
  gap: 5px;
  margin-bottom: 8px;
}

.customer-details span {
  font-size: 14px;
  color: #666;
}

.contract-info {
  margin-top: 8px;
}

.contract-status {
  font-size: 12px;
  color: #409eff;
  background-color: #e8f4fd;
  padding: 4px 8px;
  border-radius: 4px;
}

.select-button {
  margin-left: 20px;
}

:deep(.el-button) {
  border-radius: 6px;
}
</style>
