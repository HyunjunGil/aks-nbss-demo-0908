export interface Product {
  id: number
  code: string
  name: string
  price: number
  status: string
  createdAt: string
  description?: string
}

export interface Phone extends Product {
  model: string
  manufacturer: string
}

export interface Plan extends Product {
  // Plans only have the base Product fields
}

export interface AddonService extends Product {
  // Addon services only have the base Product fields
}

export interface ProductSearchRequest {
  type?: string
  category?: string
  keyword?: string
}

export type ProductSearchResponse = Product[]
