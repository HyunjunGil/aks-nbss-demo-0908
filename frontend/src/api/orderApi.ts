import axios from 'axios'
import type { 
  OrderCreateRequest, 
  OrderCreateResponse, 
  OrderSearchRequest, 
  OrderSearchResponse 
} from '../types/order'

const API_BASE_URL = '/order'

export const orderApi = {
  async createOrder(request: OrderCreateRequest): Promise<OrderCreateResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/order/create`, request)
    return response.data
  },

  async searchOrders(request: OrderSearchRequest): Promise<OrderSearchResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/order/search`, request)
    return response.data
  },

  async getOrderById(orderId: number): Promise<OrderCreateResponse> {
    const response = await axios.post(`${API_BASE_URL}/api/order/search`, { orderId })
    return response.data
  }
}
