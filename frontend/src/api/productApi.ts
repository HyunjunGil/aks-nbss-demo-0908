import axios from 'axios'
import type { 
  ProductSearchRequest, 
  ProductSearchResponse 
} from '../types/product'

const API_BASE_URL = '/api/product'

export const productApi = {
  async searchPhones(request: ProductSearchRequest): Promise<ProductSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/all/phones`, request)
    return response.data
  },

  async searchPlans(request: ProductSearchRequest): Promise<ProductSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/all/plans`, request)
    return response.data
  },

  async searchAddonServices(request: ProductSearchRequest): Promise<ProductSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/all/services`, request)
    return response.data
  }
}
