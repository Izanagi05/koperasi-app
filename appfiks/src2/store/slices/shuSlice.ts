import { createSlice, type PayloadAction } from '@reduxjs/toolkit'
import type {
  ShuAllocation,
  ShuCalculation,
  ShuDeduction,
  ShuDeductionRule,
  ShuPayment,
  ShuPeriod,
  ShuRecipient,
  ShuRecipientComponent,
  ShuScheme,
  ShuSchemeComponent,
} from '../../types/cooperative-modules'
import type { MemberShuRow, ShuDistributionRow } from '../../types/cooperative-reports'

export interface ShuState {
  schemes: ShuScheme[]
  components: ShuSchemeComponent[]
  periods: ShuPeriod[]
  calculations: ShuCalculation[]
  allocations: ShuAllocation[]
  recipients: ShuRecipient[]
  recipientComponents: ShuRecipientComponent[]
  deductions: ShuDeduction[]
  deductionRules: ShuDeductionRule[]
  payments: ShuPayment[]
  memberRows: MemberShuRow[]
  distributionRules: ShuDistributionRow[]
  loading: boolean
  error: string | null
}

const initialState: ShuState = {
  schemes: [], components: [], periods: [], calculations: [], allocations: [], recipients: [],
  recipientComponents: [], deductions: [], deductionRules: [], payments: [], memberRows: [],
  distributionRules: [], loading: false, error: null,
}

const shuSlice = createSlice({
  name: 'shu',
  initialState,
  reducers: {
    schemesLoaded(state, action: PayloadAction<ShuScheme[]>) { state.schemes = action.payload; state.error = null },
    schemeSaved(state, action: PayloadAction<ShuScheme>) {
      const index = state.schemes.findIndex((item) => item.id === action.payload.id)
      if (index < 0) state.schemes.unshift(action.payload)
      else state.schemes[index] = action.payload
    },
    componentsLoaded(state, action: PayloadAction<ShuSchemeComponent[]>) { state.components = action.payload; state.error = null },
    componentSaved(state, action: PayloadAction<ShuSchemeComponent>) {
      const index = state.components.findIndex((item) => item.id === action.payload.id)
      if (index < 0) state.components.unshift(action.payload)
      else state.components[index] = action.payload
    },
    periodsLoaded(state, action: PayloadAction<ShuPeriod[]>) { state.periods = action.payload; state.error = null },
    calculationsLoaded(state, action: PayloadAction<ShuCalculation[]>) { state.calculations = action.payload; state.error = null },
    calculationSaved(state, action: PayloadAction<ShuCalculation>) {
      const index = state.calculations.findIndex((item) => item.id === action.payload.id)
      if (index < 0) state.calculations.unshift(action.payload)
      else state.calculations[index] = action.payload
    },
    allocationsLoaded(state, action: PayloadAction<ShuAllocation[]>) { state.allocations = action.payload; state.error = null },
    recipientsLoaded(state, action: PayloadAction<ShuRecipient[]>) { state.recipients = action.payload; state.error = null },
    recipientComponentsLoaded(state, action: PayloadAction<ShuRecipientComponent[]>) { state.recipientComponents = action.payload; state.error = null },
    deductionsLoaded(state, action: PayloadAction<ShuDeduction[]>) { state.deductions = action.payload; state.error = null },
    deductionRulesLoaded(state, action: PayloadAction<ShuDeductionRule[]>) { state.deductionRules = action.payload; state.error = null },
    paymentsLoaded(state, action: PayloadAction<ShuPayment[]>) { state.payments = action.payload; state.error = null },
    paymentSaved(state, action: PayloadAction<ShuPayment>) {
      const index = state.payments.findIndex((item) => item.id === action.payload.id)
      if (index < 0) state.payments.unshift(action.payload)
      else state.payments[index] = action.payload
    },
    memberRowsLoaded(state, action: PayloadAction<MemberShuRow[]>) { state.memberRows = action.payload; state.error = null },
    distributionRulesLoaded(state, action: PayloadAction<ShuDistributionRow[]>) { state.distributionRules = action.payload; state.error = null },
    setLoading(state, action: PayloadAction<boolean>) { state.loading = action.payload },
    setError(state, action: PayloadAction<string | null>) { state.error = action.payload },
  },
})

export const shuActions = shuSlice.actions
export default shuSlice.reducer
