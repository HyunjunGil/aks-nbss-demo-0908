<template>
  <el-dialog
    v-model="dialogVisible"
    title="고객 생성"
    width="90%"
    :close-on-click-modal="false"
    :close-on-press-escape="false"
  >
    <div class="customer-create-dialog">
      <!-- 개인정보 동의 -->
      <div v-if="!privacyConsent" class="privacy-consent">
        <h3>개인정보 수집·이용 동의</h3>
        <div class="consent-content">
          <p>고객 서비스 제공을 위해 다음과 같이 개인정보를 수집·이용합니다.</p>
          <div class="consent-details">
            <h4>수집·이용 목적</h4>
            <ul>
              <li>통신서비스 가입 및 이용</li>
              <li>고객 상담 및 문의 응대</li>
              <li>서비스 개선 및 신규 서비스 개발</li>
            </ul>
            
            <h4>수집·이용 항목</h4>
            <ul>
              <li>필수: 성명, 생년월일, 이메일</li>
              <li>선택: 전화번호</li>
            </ul>
            
            <h4>보유·이용 기간</h4>
            <p>서비스 이용 종료 후 3년</p>
          </div>
        </div>
        <div class="consent-actions">
          <el-button @click="rejectConsent" type="danger">동의하지 않음</el-button>
          <el-button @click="acceptConsent" type="primary">동의함</el-button>
        </div>
      </div>

      <!-- 고객 정보 입력 -->
      <div v-else class="customer-form">
        <h3>고객 정보 입력</h3>
        <el-form
          ref="formRef"
          :model="customerForm"
          :rules="formRules"
          label-width="100px"
          class="customer-form-content"
        >
          <el-form-item label="성명" prop="name">
            <el-input
              v-model="customerForm.name"
              placeholder="성명을 입력하세요"
              maxlength="20"
            />
          </el-form-item>

          <el-form-item label="생년월일" prop="birthDate">
            <el-date-picker
              v-model="customerForm.birthDate"
              type="date"
              placeholder="생년월일을 선택하세요"
              format="YYYY-MM-DD"
              value-format="YYYYMMDD"
              style="width: 100%"
            />
          </el-form-item>

          <el-form-item label="이메일" prop="email">
            <el-input
              v-model="customerForm.email"
              placeholder="이메일을 입력하세요"
              type="email"
            />
          </el-form-item>
        </el-form>

        <div class="form-actions">
          <el-button @click="cancelCreate">취소</el-button>
          <el-button @click="submitForm" type="primary" :loading="creating">고객 등록</el-button>
        </div>
      </div>
    </div>
  </el-dialog>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { ElMessage, type FormInstance, type FormRules } from 'element-plus'
import { useCustomerStore } from '../stores/customerStore'
import type { CustomerCreateRequest } from '../types/customer'

interface Props {
  modelValue: boolean
}

interface Emits {
  (e: 'update:modelValue', value: boolean): void
  (e: 'customer-created', customer: any): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const customerStore = useCustomerStore()

// Reactive data
const privacyConsent = ref(false)
const formRef = ref<FormInstance>()
const creating = ref(false)

const customerForm = ref<CustomerCreateRequest>({
  name: '',
  birthDate: '',
  email: ''
})

// Form validation rules
const formRules: FormRules = {
  name: [
    { required: true, message: '성명을 입력해주세요', trigger: 'blur' },
    { min: 2, max: 20, message: '성명은 2자 이상 20자 이하로 입력해주세요', trigger: 'blur' }
  ],
  birthDate: [
    { required: true, message: '생년월일을 선택해주세요', trigger: 'change' }
  ],
  email: [
    { required: true, message: '이메일을 입력해주세요', trigger: 'blur' },
    { type: 'email', message: '올바른 이메일 형식을 입력해주세요', trigger: 'blur' }
  ]
}

// Computed properties
const dialogVisible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

// Methods
const acceptConsent = () => {
  privacyConsent.value = true
}

const rejectConsent = () => {
  dialogVisible.value = false
  resetForm()
}

const cancelCreate = () => {
  dialogVisible.value = false
  resetForm()
}

const resetForm = () => {
  privacyConsent.value = false
  customerForm.value = {
    name: '',
    birthDate: '',
    email: ''
  }
  if (formRef.value) {
    formRef.value.resetFields()
  }
}

const submitForm = async () => {
  if (!formRef.value) return

  try {
    await formRef.value.validate()
    
    creating.value = true
    
    const customer = await customerStore.createCustomer(customerForm.value)
    
    ElMessage.success('고객이 성공적으로 등록되었습니다!')
    emit('customer-created', customer)
    
    dialogVisible.value = false
    resetForm()
    
  } catch (error) {
    if (error instanceof Error) {
      ElMessage.error(error.message)
    } else {
      ElMessage.error('고객 등록 중 오류가 발생했습니다')
    }
    console.error('Customer creation error:', error)
  } finally {
    creating.value = false
  }
}

// Watch for dialog close to reset form
watch(dialogVisible, (newValue) => {
  if (!newValue) {
    resetForm()
  }
})
</script>

<style scoped>
.customer-create-dialog {
  padding: 20px 0;
}

.privacy-consent, .customer-form {
  text-align: center;
}

.privacy-consent h3, .customer-form h3 {
  margin-bottom: 20px;
  color: #333;
  font-size: 20px;
}

.consent-content {
  text-align: left;
  margin-bottom: 30px;
  padding: 20px;
  background-color: #f8f9fa;
  border-radius: 8px;
  border: 1px solid #e1e5e9;
}

.consent-content p {
  margin-bottom: 15px;
  color: #666;
}

.consent-details h4 {
  margin: 20px 0 10px 0;
  color: #333;
  font-size: 16px;
}

.consent-details ul {
  margin: 10px 0 20px 20px;
  color: #555;
}

.consent-details li {
  margin-bottom: 5px;
}

.consent-actions {
  display: flex;
  justify-content: center;
  gap: 15px;
}

.customer-form-content {
  text-align: left;
  margin-bottom: 30px;
}

.form-actions {
  display: flex;
  justify-content: center;
  gap: 15px;
}

:deep(.el-form-item__label) {
  font-weight: 600;
  color: #333;
}

:deep(.el-input__inner) {
  border-radius: 6px;
}

:deep(.el-button) {
  border-radius: 6px;
  padding: 12px 24px;
}
</style>
