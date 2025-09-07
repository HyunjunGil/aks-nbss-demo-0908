export interface Order {
  id: number
  phoneNumber: string
  orderNo: string
  customerId: number
  planCode: string
  deviceCode?: string
  addonServiceCodes?: string[]
  quantity: number
  submitterSub?: string
  requestedAt: string
}

export interface OrderAddonService {
  id: string
  name: string
  price: number
}

export interface OrderCreateRequest {
  customerId: number
  phoneNumber: string
  planCode: string
  deviceCode?: string
  addonServiceCodes?: string[]
  quantity?: number
  submitterSub?: string
}

export type OrderCreateResponse = Order

export interface OrderSearchRequest {
  customerId?: string
  phoneNumber?: string
  status?: string
}

export interface OrderSearchResponse {
  orders: Order[]
}
