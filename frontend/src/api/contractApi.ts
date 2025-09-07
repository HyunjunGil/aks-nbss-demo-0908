import axios from 'axios'
import type { Contract } from '../types/contract'

const API_BASE_URL = '/contract'

export const contractApi = {
  async getContractsByCustomerId(customerId: number): Promise<Contract[]> {
    const response = await axios.post(`${API_BASE_URL}/api/contract/search/by-customer?customerId=${customerId}`)
    return response.data
  },

  async getContractById(contractId: number): Promise<Contract> {
    const response = await axios.post(`${API_BASE_URL}/api/contract/search`, { contractId })
    return response.data
  }
}
