import type { Contract } from './contract'

export interface Customer {
  id: number
  name: string
  birthday: string
  email: string
  phoneNumber?: string
  contracts?: Contract[]
}


export interface AddonService {
  id: string
  name: string
  price: number
  description?: string
}

export interface CustomerSearchRequest {
  keyword: string
}

export interface CustomerCreateRequest {
  name: string
  birthDate: string
  email: string
}

export type CustomerSearchResponse = Customer[]

export type CustomerCreateResponse = Customer
