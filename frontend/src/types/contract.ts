export interface Contract {
  id: number
  orderId: number
  customerId: number
  createdAt: string
}

export interface ContractSearchRequest {
  contractId: number
}

export type ContractSearchResponse = Contract
