import { defineStore } from 'pinia'
import { customerApi } from '../api/customerApi'
import type { Customer, CustomerSearchRequest, CustomerCreateRequest } from '../types/customer'

export const useCustomerStore = defineStore('customer', {
  state: () => ({
    customers: [] as Customer[],
    selectedCustomer: null as Customer | null,
    loading: false,
    error: null as string | null
  }),

  getters: {
    getCustomerById: (state) => (id: string) => {
      return state.customers.find(customer => customer.id === id)
    }
  },

  actions: {
    async searchCustomers(name: string) {
      this.loading = true
      this.error = null
      
      try {
        const request: CustomerSearchRequest = { keyword: name }
        const response = await customerApi.searchCustomers(request)
        this.customers = response
        return response
      } catch (error) {
        this.error = '고객 조회 중 오류가 발생했습니다'
        console.error('Customer search error:', error)
        throw error
      } finally {
        this.loading = false
      }
    },

    async createCustomer(customerData: CustomerCreateRequest) {
      this.loading = true
      this.error = null
      
      try {
        const response = await customerApi.createCustomer(customerData)
        const newCustomer = response
        this.customers.push(newCustomer)
        this.selectedCustomer = newCustomer
        return newCustomer
      } catch (error) {
        this.error = '고객 생성 중 오류가 발생했습니다'
        console.error('Customer creation error:', error)
        throw error
      } finally {
        this.loading = false
      }
    },

    setSelectedCustomer(customer: Customer | null) {
      this.selectedCustomer = customer
    },

    clearError() {
      this.error = null
    }
  }
})
