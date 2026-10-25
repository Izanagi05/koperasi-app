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
import { DEMO_MEMBER_SHU_ROWS } from '../../data/financialDemoData'
import { DEMO_SHU_ALLOCATIONS, DEMO_SHU_CALCULATIONS, DEMO_SHU_COMPONENTS, DEMO_SHU_DEDUCTION_RULES, DEMO_SHU_PAYMENTS, DEMO_SHU_PERIODS, DEMO_SHU_RECIPIENTS, DEMO_SHU_RECIPIENT_COMPONENTS, DEMO_SHU_SCHEME } from '../../data/financialDemoData'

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
  schemes: [DEMO_SHU_SCHEME], components: DEMO_SHU_COMPONENTS, periods: DEMO_SHU_PERIODS, calculations: DEMO_SHU_CALCULATIONS,
  allocations: DEMO_SHU_ALLOCATIONS, recipients: DEMO_SHU_RECIPIENTS, recipientComponents: DEMO_SHU_RECIPIENT_COMPONENTS,
  deductions: [], deductionRules: DEMO_SHU_DEDUCTION_RULES, payments: DEMO_SHU_PAYMENTS, memberRows: DEMO_MEMBER_SHU_ROWS,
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
    periodSaved(state, action: PayloadAction<ShuPeriod>) { const index = state.periods.findIndex((item) => item.id === action.payload.id); if (index < 0) state.periods.unshift(action.payload); else state.periods[index] = action.payload },
    calculationsLoaded(state, action: PayloadAction<ShuCalculation[]>) { state.calculations = action.payload; state.error = null },
    calculationSaved(state, action: PayloadAction<ShuCalculation>) {
      const index = state.calculations.findIndex((item) => item.id === action.payload.id)
      if (index < 0) state.calculations.unshift(action.payload)
      else state.calculations[index] = action.payload
    },
    allocationsLoaded(state, action: PayloadAction<ShuAllocation[]>) { state.allocations = action.payload; state.error = null },
    allocationSaved(state, action: PayloadAction<ShuAllocation>) { const index = state.allocations.findIndex((item) => item.id === action.payload.id); if (index < 0) state.allocations.unshift(action.payload); else state.allocations[index] = action.payload },
    recipientsLoaded(state, action: PayloadAction<ShuRecipient[]>) { state.recipients = action.payload; state.error = null },
    recipientSaved(state, action: PayloadAction<ShuRecipient>) { const index = state.recipients.findIndex((item) => item.id === action.payload.id); if (index < 0) state.recipients.unshift(action.payload); else state.recipients[index] = action.payload },
    recipientComponentsLoaded(state, action: PayloadAction<ShuRecipientComponent[]>) { state.recipientComponents = action.payload; state.error = null },
    deductionsLoaded(state, action: PayloadAction<ShuDeduction[]>) { state.deductions = action.payload; state.error = null },
    deductionSaved(state, action: PayloadAction<ShuDeduction>) { const index = state.deductions.findIndex((item) => item.id === action.payload.id); if (index < 0) state.deductions.unshift(action.payload); else state.deductions[index] = action.payload },
    deductionRulesLoaded(state, action: PayloadAction<ShuDeductionRule[]>) { state.deductionRules = action.payload; state.error = null },
    deductionRuleSaved(state, action: PayloadAction<ShuDeductionRule>) { const index = state.deductionRules.findIndex((item) => item.id === action.payload.id); if (index < 0) state.deductionRules.unshift(action.payload); else state.deductionRules[index] = action.payload },
    paymentsLoaded(state, action: PayloadAction<ShuPayment[]>) { state.payments = action.payload; state.error = null },
    paymentSaved(state, action: PayloadAction<ShuPayment>) {
      const index = state.payments.findIndex((item) => item.id === action.payload.id)
      if (index < 0) state.payments.unshift(action.payload)
      else state.payments[index] = action.payload
    },
    paymentDeleted(state, action: PayloadAction<string>) { state.payments = state.payments.filter((item) => item.id !== action.payload) },
    memberRowsLoaded(state, action: PayloadAction<MemberShuRow[]>) { state.memberRows = action.payload; state.error = null },
    distributionRulesLoaded(state, action: PayloadAction<ShuDistributionRow[]>) { state.distributionRules = action.payload; state.error = null },
    setLoading(state, action: PayloadAction<boolean>) { state.loading = action.payload },
    setError(state, action: PayloadAction<string | null>) { state.error = action.payload },
  },
})

export const shuActions = shuSlice.actions
export default shuSlice.reducer
