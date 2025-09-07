import axios from 'axios'
import type { 
  ProductSearchRequest, 
  ProductSearchResponse 
} from '../types/product'

const API_BASE_URL = '/product'

export const productApi = {
  async searchPhones(request: ProductSearchRequest): Promise<ProductSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/product/all/phones`, request)
    return response.data
  },

  async searchPlans(request: ProductSearchRequest): Promise<ProductSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/product/all/plans`, request)
    return response.data
  },

  async searchAddonServices(request: ProductSearchRequest): Promise<ProductSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/product/all/services`, request)
    return response.data
  }
}
