import axios from 'axios'
import type { 
  CustomerSearchRequest, 
  CustomerSearchResponse, 
  CustomerCreateRequest, 
  CustomerCreateResponse,
  Customer
} from '../types/customer'
import { contractApi } from './contractApi'

const API_BASE_URL = '/customer'

export const customerApi = {
  async searchCustomers(request: CustomerSearchRequest): Promise<CustomerSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/customer/search/name`, request)
    const customers = response.data
    
    // 각 고객에 대해 계약 정보를 가져와서 추가
    const customersWithContracts = await Promise.all(
      customers.map(async (customer: Customer) => {
        try {
          const contracts = await contractApi.getContractsByCustomerId(customer.id)
          return { ...customer, contracts }
        } catch (error) {
          console.warn(`Failed to fetch contracts for customer ${customer.id}:`, error)
          return { ...customer, contracts: [] }
        }
      })
    )
    
    return customersWithContracts
  },

  async createCustomer(request: CustomerCreateRequest): Promise<CustomerCreateResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/customer/create`, request)
    return response.data
  }
}
