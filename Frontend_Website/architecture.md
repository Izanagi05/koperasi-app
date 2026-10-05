# Sistem Informasi Koperasi — Architecture Guide

## 1. Purpose

This document defines the technical architecture and implementation rules for the **Sistem Informasi Koperasi**.

The purpose is to ensure that the application remains:

* Consistent
* Maintainable
* Modular
* Scalable
* Secure
* Type-safe
* Easy to extend
* Compatible with the PRD
* Compatible with the Design System
* Suitable for financial data management

**This document is the technical source of truth.**

When implementing features, follow this document together with:

* `PRD.md` → product requirements and business behavior
* `design.md` → visual and UX rules
* `architecture.md` → technical implementation rules

Do not invent alternative architecture unless explicitly requested.

---

# 2. Technology Stack

The application should use a modern web application architecture.

## Core

Recommended:

* React
* TypeScript
* Vite

If the existing project already uses an established framework or structure, preserve it unless a migration is explicitly requested.

---

## Styling

Use:

* Tailwind CSS
* CSS variables for design tokens
* Component-level styling when necessary

The design system defined in `design.md` must be represented through reusable design tokens.

Avoid repeatedly hardcoding colors, spacing, radius, and typography values inside components.

---

## UI Components

Use reusable UI components for:

* Buttons
* Inputs
* Selects
* Tables
* Cards
* Modals
* Dialogs
* Dropdowns
* Tabs
* Badges
* Toasts
* Charts
* Pagination
* Date pickers
* Form controls

External component libraries may be used when appropriate, but do not introduce multiple libraries that solve the same problem.

---

## Data Visualization

Use a charting library when required for:

* Cash flow
* Savings trends
* Loan statistics
* Asset summaries
* Financial reports

Charts should remain lightweight and focused on communicating information.

---

# 3. Architecture Principles

The application follows a:

> **Feature-Oriented + Role-Aware + Modular Architecture**

The system consists of two major experiences:

```text
Public / Member Application
            +
Admin Application
```

The architecture should separate:

* Presentation
* Business logic
* Data access
* Authentication
* Authorization
* Validation
* Financial calculations

---

# 4. System Architecture

High-level architecture:

```text
                    ┌─────────────────────┐
                    │     Web Client      │
                    └──────────┬──────────┘
                               │
                ┌──────────────┴──────────────┐
                │                             │
        Public / Member                  Admin Panel
                │                             │
                └──────────────┬──────────────┘
                               │
                       Authentication
                               │
                         Authorization
                               │
                      Application Services
                               │
                ┌──────────────┼──────────────┐
                │              │              │
             Members       Finance         Loans
                │              │              │
                └──────────────┼──────────────┘
                               │
                           Database
```

If the backend is implemented separately, frontend and backend responsibilities must remain clearly separated.

---

# 5. Recommended Project Structure

Use a feature-oriented structure.

```text
src/

├── assets/
│   ├── images/
│   ├── illustrations/
│   ├── icons/
│   └── logos/
│
├── components/
│   ├── ui/
│   ├── layout/
│   ├── navigation/
│   ├── forms/
│   ├── tables/
│   ├── charts/
│   └── feedback/
│
├── features/
│   ├── auth/
│   ├── registration/
│   ├── members/
│   ├── savings/
│   ├── loans/
│   ├── transactions/
│   ├── cash/
│   ├── reports/
│   ├── audit/
│   └── profile/
│
├── pages/
│   ├── public/
│   │   ├── Home/
│   │   ├── About/
│   │   ├── Savings/
│   │   ├── Loans/
│   │   └── Registration/
│   │
│   ├── member/
│   │   ├── Dashboard/
│   │   ├── Savings/
│   │   ├── Loans/
│   │   ├── Transactions/
│   │   └── Profile/
│   │
│   └── admin/
│       ├── Dashboard/
│       ├── Members/
│       ├── Savings/
│       ├── Loans/
│       ├── Cash/
│       ├── Transactions/
│       ├── Reports/
│       └── Audit/
│
├── hooks/
├── context/
├── services/
├── lib/
├── utils/
├── validators/
├── types/
├── constants/
├── data/
├── routes/
├── styles/
│
├── App.tsx
├── main.tsx
└── index.css
```

The exact structure may evolve as the application grows.

Avoid unnecessary restructuring.

---

# 6. Separation of Responsibilities

Responsibilities must remain separated.

## Pages

Pages are responsible for:

* Page composition
* Layout
* Connecting feature components
* Route-level behavior

Pages should not contain complex business logic.

---

## Features

Features are responsible for:

* Feature-specific UI
* Feature-specific state
* Feature-specific behavior
* Feature-specific validation

Example:

```text
features/loans/

├── LoanForm.tsx
├── LoanSummary.tsx
├── LoanSchedule.tsx
├── LoanStatus.tsx
├── LoanExtension.tsx
├── loanService.ts
├── loanCalculator.ts
└── loanTypes.ts
```

---

## Components

Components contain reusable UI.

Examples:

```text
Button
Input
Select
Modal
Dialog
Card
Table
Badge
Tabs
DatePicker
Pagination
EmptyState
LoadingState
```

Components should not contain unnecessary business logic.

---

## Services

Services handle communication with backend APIs or external data sources.

Example:

```text
services/

├── authService.ts
├── memberService.ts
├── savingsService.ts
├── loanService.ts
├── transactionService.ts
├── cashService.ts
├── reportService.ts
└── auditService.ts
```

---

# 7. Routing

The application should separate public, member, and admin routes.

Recommended structure:

```text
/
├── /tentang
├── /layanan
├── /simpanan
├── /pinjaman
├── /daftar
│
├── /login
│
├── /member
│   ├── /dashboard
│   ├── /simpanan
│   ├── /pinjaman
│   ├── /transaksi
│   └── /profil
│
└── /admin
    ├── /dashboard
    ├── /anggota
    ├── /simpanan
    ├── /pinjaman
    ├── /kas
    ├── /transaksi
    ├── /laporan
    └── /audit
```

Do not create unnecessary routes for simple interactions.

Use:

* Modal
* Drawer
* Inline state
* Confirmation dialog

for small actions.

---

# 8. Authentication

Authentication must distinguish between:

```text
Public User
Member
Admin
```

Admin users must additionally have a role:

```text
Ketua
Bendahara
Sekretaris
Pengawas
```

Expected flow:

```text
Public Website
      ↓
Login / Register
      ↓
Authentication
      ↓
Role Detection
      ↓
Authorized Dashboard
```

Authentication must not rely only on frontend UI hiding.

Backend authorization must also validate the user's role.

---

# 9. Role-Based Access Control

RBAC is a core architectural requirement.

Role matrix:

| Feature         | Ketua | Bendahara |  Sekretaris | Pengawas |     Anggota |
| --------------- | ----: | --------: | ----------: | -------: | ----------: |
| Dashboard       |     ✓ |         ✓ |           ✓ |        ✓ |           ✓ |
| Anggota         |     ✓ |      Read | CRUD/Verify |     Read |    Own Data |
| Simpanan        |     ✓ |      CRUD |        Read |     Read |    Own Data |
| Kas             |     ✓ |      CRUD |        Read |     Read |           - |
| Transaksi       |     ✓ |      CRUD |        Read |     Read |    Own Data |
| Pinjaman        |     ✓ |      CRUD |      Manage |     Read |    Own Loan |
| Laporan         |     ✓ |         ✓ |        Read |     Read | Own Summary |
| Audit Trail     |     ✓ |      Read |        Read |     Read |           - |
| User Management |     ✓ |         - |      Manage |        - | Own Profile |

The exact permission implementation should be centralized.

Do not scatter role checks throughout components.

---

# 10. Permission Architecture

Use permissions rather than repeatedly checking role names.

Example:

```text
members.view
members.create
members.update
members.verify

savings.view
savings.create
savings.update
savings.delete

loans.view
loans.create
loans.update
loans.approve
loans.extend

cash.view
cash.create
cash.update
cash.delete

reports.view

audit.view
```

Role → Permission mapping should be centralized.

This makes the system easier to extend.

---

# 11. Public Registration Architecture

Registration flow:

```text
Public Website
      ↓
Register
      ↓
Biodata
      ↓
Account Creation
      ↓
Registration Submitted
      ↓
Offline Verification
      ↓
Simpanan Pokok Payment
      ↓
Verification Confirmation
      ↓
Member Activation
```

The system must distinguish between:

```text
Calon Anggota
Anggota Aktif
```

---

# 12. Registration Status

Recommended status:

```text
PENDING
   ↓
VERIFICATION_REQUIRED
   ↓
PAYMENT_PENDING
   ↓
VERIFIED
   ↓
ACTIVE
```

Possible rejected/cancelled states may be introduced if required by the business process.

The UI should clearly communicate the current status.

---

# 13. Member Architecture

Member data should be separated from authentication data.

Conceptually:

```text
User
  │
  └── Member Profile
          │
          ├── Savings
          ├── Loans
          └── Transactions
```

Do not store all member information inside a single oversized user object.

---

# 14. Member Data

Recommended member information:

```text
Member

id
memberNumber
userId
fullName
identityNumber
phone
email
address
registrationDate
status
verifiedAt
verifiedBy
```

Sensitive personal data must be protected appropriately.

---

# 15. Savings Architecture

The system supports:

```text
Simpanan Pokok
Simpanan Wajib
```

## Simpanan Pokok

Rules:

```text
Amount = Rp1.000.000
Frequency = Once
```

It is recorded during the membership activation process.

---

## Simpanan Wajib

Rules:

```text
Amount = Rp5.000
Frequency = Monthly
```

The system should maintain transaction history rather than simply overwriting the current balance.

---

# 16. Savings Ledger

Financial balances should be derived from transaction records where practical.

Conceptually:

```text
Savings Account
      ↓
Savings Transactions
      ↓
Balance
```

Do not rely solely on manually editable balance fields.

Every financial mutation should leave a transaction record.

---

# 17. Transaction Architecture

Transactions should have a consistent structure.

Example:

```text
Transaction

id
referenceNumber
memberId
type
category
amount
transactionDate
description
createdBy
createdAt
updatedAt
```

Possible transaction types:

```text
INCOME
EXPENSE
SAVING
LOAN_DISBURSEMENT
LOAN_PAYMENT
ADMIN_FEE
```

The exact transaction taxonomy should remain centralized.

---

# 18. Financial Calculation Rules

Financial calculations must be centralized.

Do not duplicate formulas across:

* UI
* Dashboard
* Reports
* Loan detail
* Transaction detail

Create reusable calculation services.

Example:

```text
financial/

├── savingsCalculator.ts
├── loanCalculator.ts
├── adminFeeCalculator.ts
└── cashFlowCalculator.ts
```

---

# 19. Loan Architecture

A loan should contain:

```text
Loan

id
loanNumber
memberId
principalAmount
tenor
installmentAmount
startDate
currentPeriodStart
currentPeriodEnd
status
remainingBalance
createdAt
updatedAt
```

The exact fields may expand according to implementation needs.

---

# 20. Loan Lifecycle

The loan lifecycle:

```text
DRAFT
   ↓
SUBMITTED
   ↓
REVIEW
   ↓
APPROVED
   ↓
DISBURSED
   ↓
ACTIVE
   ↓
EXTENDED
   ↓
PAID_OFF
```

The system must preserve the history of status changes.

---

# 21. Loan Installment Architecture

Each loan should have an installment schedule.

Example:

```text
Loan
 │
 ├── Installment 1
 ├── Installment 2
 ├── Installment 3
 ├── ...
 └── Installment N
```

Recommended installment data:

```text
Installment

id
loanId
periodNumber
dueDate
amount
paidAmount
paidAt
status
```

Possible statuses:

```text
UPCOMING
DUE
PAID
EXTENDED
```

---

# 22. Loan Administrative Fee

The business rule is:

> **Rp30.000 per 3-month loan period.**

The fee must be calculated based on the loan period.

Example:

```text
Period 1
Month 1–3
Admin Fee = Rp30.000
```

If the loan continues into another period:

```text
Period 2
Month 4–6
Admin Fee = Rp30.000
```

The administrative fee must be recorded as cooperative income.

---

# 23. Loan Extension Rule

IMPORTANT:

**There is no late-payment penalty.**

If the loan has not been fully repaid when the current 3-month period ends:

```text
Current Period Ends
       ↓
Loan Not Fully Paid
       ↓
New 3-Month Period
       ↓
Additional Admin Fee
Rp30.000
       ↓
Installment Continues
```

The system must NOT calculate:

```text
Penalty
Fine
Late Fee
Daily Fine
Monthly Penalty
```

The extension is a continuation of the installment period.

---

# 24. Loan Extension Architecture

Loan extension should create a new period record rather than overwriting the previous period.

Example:

```text
Loan
 │
 ├── Period 1
 │    ├── Month 1
 │    ├── Month 2
 │    └── Month 3
 │
 ├── Period 2
 │    ├── Month 4
 │    ├── Month 5
 │    └── Month 6
 │
 └── Period 3
      ├── Month 7
      ├── Month 8
      └── Month 9
```

This preserves the full loan history.

---

# 25. Loan Period Model

Recommended:

```text
LoanPeriod

id
loanId
periodNumber
startDate
endDate
adminFee
status
createdAt
```

Possible status:

```text
ACTIVE
COMPLETED
EXTENDED
```

The extension fee should be associated with the new period.

---

# 26. No Penalty Architecture

The application must not contain a `penalty`, `fine`, or `late_fee` financial calculation.

Avoid creating:

```text
penaltyAmount
lateFee
fineAmount
```

unless a future PRD explicitly introduces such a business rule.

If a payment is late:

```text
Late Payment
     ↓
Period Extension
     ↓
New Administrative Fee
```

not:

```text
Late Payment
     ↓
Penalty
```

---

# 27. Cash Management

Cash management records:

* Cash income
* Cash expenses
* Administrative fee income
* Savings-related cash flow
* Loan-related cash flow

Cash transactions should remain traceable to their source.

Example:

```text
Loan Payment
      ↓
Transaction
      ↓
Cash Inflow
```

---

# 28. Asset Calculation

Total cooperative assets should be derived from defined financial sources.

Conceptually:

```text
Total Assets
=
Cash
+
Savings
+
Outstanding Loan Receivables
+
Other Defined Assets
```

The exact accounting formula must follow the cooperative's actual accounting rules.

Do not hardcode assumptions that are not defined in the PRD or accounting specification.

---

# 29. Dashboard Architecture

Dashboard data should be aggregated through dedicated services.

Example:

```text
DashboardService

├── getTotalAssets()
├── getTotalSavings()
├── getOutstandingLoans()
├── getCashBalance()
├── getActiveMembers()
├── getActiveLoans()
├── getAdminFeeIncome()
└── getCashFlow()
```

Do not calculate complex dashboard metrics directly inside React components.

---

# 30. Reporting Architecture

Reports should use reusable report services.

Possible reports:

```text
Member Report
Savings Report
Loan Report
Cash Flow Report
Income Report
Expense Report
Asset Report
Activity Report
```

Each report should support:

* Date range
* Filtering
* Sorting where appropriate
* Summary
* Detailed records

---

# 31. Audit Trail

Every important administrative mutation should generate an audit record.

Example:

```text
AuditLog

id
userId
action
module
entityType
entityId
description
timestamp
metadata
```

Examples:

```text
Bendahara
CREATE
Savings
SP-00124

Sekretaris
VERIFY
Member
AGT-00125

Ketua
UPDATE
Loan
PJM-00021
```

---

# 32. Audit Trail Rules

Audit records should be append-only.

Normal users must not be able to edit or delete audit logs.

The purpose is:

* Accountability
* Transparency
* Security
* Traceability

Audit records should capture who performed an action and when it happened.

---

# 33. Data Validation

Validation must exist at multiple levels.

```text
UI Validation
      ↓
Application Validation
      ↓
Backend Validation
      ↓
Database Constraints
```

Never rely only on frontend validation for financial operations.

---

# 34. Financial Data Integrity

Financial operations require strong consistency.

For important transactions:

```text
Validate
   ↓
Calculate
   ↓
Create Transaction
   ↓
Update Related Record
   ↓
Create Audit Log
   ↓
Commit
```

If the operation fails, related financial mutations should not be partially applied.

Use database transactions on the backend where applicable.

---

# 35. Money Representation

Do not use floating-point arithmetic for financial values where precision matters.

Prefer:

```text
Integer smallest currency unit
```

or:

```text
Decimal / NUMERIC
```

For Indonesian Rupiah, integer Rupiah values can be used when no fractional currency is required.

Example:

```text
1000000
5000
30000
```

Formatting into:

```text
Rp1.000.000
Rp5.000
Rp30.000
```

should happen at the presentation layer.

---

# 36. Date & Time

Financial calculations must use explicit dates.

Important dates include:

* Registration date
* Verification date
* Payment date
* Loan start date
* Loan period end date
* Installment due date
* Extension date
* Transaction date

Use a consistent timezone configuration.

For the Indonesian deployment context, use:

```text
Asia/Jakarta
```

unless the deployment requirements specify otherwise.

---

# 37. State Management

Use the simplest state management solution that satisfies the application.

Prefer:

```text
useState
useReducer
Context
Server State Library
```

depending on the actual implementation.

Do not introduce Redux, Zustand, MobX, or another global state library without a clear architectural need.

Local UI state should remain local.

Examples:

```text
modalOpen
selectedRow
isFilterOpen
activeTab
```

should not become global state unnecessarily.

---

# 38. Server State

If the application uses an API, server state should be treated separately from local UI state.

Examples:

```text
members
savings
loans
transactions
reports
auditLogs
```

Use caching and refetching strategies where appropriate.

Avoid manually duplicating server data across multiple unrelated global states.

---

# 39. Authentication State

Authentication state should contain only what is necessary.

Conceptually:

```text
AuthState

user
role
permissions
isAuthenticated
```

Do not expose unnecessary sensitive information to the client.

---

# 40. Security Architecture

Security is a core requirement.

Implement:

* RBAC
* Authentication
* Authorization
* Input validation
* Secure password handling
* Session/token security
* CSRF protection where applicable
* XSS protection
* SQL injection prevention
* Secure file handling
* Rate limiting where appropriate
* Audit logging

Follow OWASP principles.

---

# 41. Sensitive Data

Sensitive member information must not be unnecessarily exposed.

Examples:

* Identity information
* Contact information
* Financial information
* Authentication information

Only authorized roles should access sensitive data.

---

# 42. API Architecture

If a REST API is used, organize endpoints by domain.

Example:

```text
/api/auth
/api/members
/api/savings
/api/loans
/api/transactions
/api/cash
/api/reports
/api/audit
```

Avoid creating one large generic endpoint for unrelated business operations.

---

# 43. API Response Structure

Use a consistent response structure.

Example:

```json
{
  "success": true,
  "data": {},
  "message": "Operation successful"
}
```

Errors should follow a predictable structure.

Example:

```json
{
  "success": false,
  "message": "Data tidak dapat diproses",
  "errors": {}
}
```

---

# 44. Error Handling

Errors should be handled at the appropriate layer.

```text
API Error
    ↓
Service Layer
    ↓
UI Error State
    ↓
User Feedback
```

Do not expose raw stack traces or database errors to users.

---

# 45. Loading States

Every asynchronous operation should have a defined loading state.

Use:

* Skeleton
* Inline loader
* Button loading state
* Table loading state
* Chart loading state

Avoid blocking the entire application unnecessarily.

---

# 46. Empty States

Every list should have a meaningful empty state.

Examples:

```text
Belum ada anggota.

Belum ada transaksi.

Belum ada pinjaman.

Belum ada laporan pada periode ini.
```

When possible, provide a relevant action.

---

# 47. Responsive Architecture

The application must support:

```text
Mobile
Tablet
Desktop
```

Responsive behavior must be handled at component level.

Examples:

```text
Desktop Table
      ↓
Mobile List
```

```text
Desktop Sidebar
      ↓
Mobile Navigation
```

Do not simply shrink desktop components.

---

# 48. Component Reusability

Before creating a new component, check whether an existing component can be reused.

For example:

Do not create:

```text
MemberButton
LoanButton
SavingsButton
```

when:

```text
Button
```

already provides the required behavior.

Create specialized components only when they contain genuinely different behavior.

---

# 49. Form Architecture

Forms should be separated from page layout.

Example:

```text
features/members/

MemberForm.tsx
MemberFormSchema.ts
MemberFormFields.tsx
```

Use schema-based validation where appropriate.

Financial forms should validate:

* Required fields
* Numeric values
* Minimum/maximum values
* Dates
* Relationships
* Business rules

---

# 50. Business Rule Centralization

Business rules must not be duplicated.

Examples:

```text
Simpanan Pokok
= Rp1.000.000

Simpanan Wajib
= Rp5.000 / bulan

Admin Fee
= Rp30.000 / 3 bulan
```

Store these values in centralized configuration/constants.

Example:

```ts
export const COOPERATIVE_RULES = {
  BASIC_SAVINGS: 1_000_000,
  MONTHLY_SAVINGS: 5_000,
  LOAN_ADMIN_FEE: 30_000,
  LOAN_PERIOD_MONTHS: 3,
};
```

Do not hardcode the same value in multiple components.

---

# 51. Loan Calculation Service

Loan calculations should be centralized.

Example:

```text
loanCalculator

calculateInstallment()
calculateLoanPeriod()
calculateAdminFee()
calculateRemainingBalance()
calculateNextPeriod()
```

The calculator must not include any penalty calculation.

---

# 52. Loan Extension Service

Loan extension should be handled by a dedicated service.

Conceptually:

```text
extendLoanPeriod(loanId)
        ↓
Validate loan
        ↓
Check remaining balance
        ↓
Close current period
        ↓
Create next period
        ↓
Create admin fee
        ↓
Update loan status
        ↓
Create transaction
        ↓
Create audit log
```

This operation should be atomic.

---

# 53. Transaction Reference

Every financial transaction should have a unique reference number.

Examples:

```text
SP-20260928-0001
SW-20260928-0001
PJM-20260928-0001
ADM-20260928-0001
KAS-20260928-0001
```

The exact numbering format may be adjusted during implementation.

Reference generation should be centralized.

---

# 54. Database Principles

The database should prioritize:

* Data integrity
* Referential integrity
* Constraints
* Indexing
* Normalization where appropriate
* Auditability

Financial records should not be casually deleted.

Prefer:

```text
Status / reversal / correction
```

over destructive deletion where financial history is involved.

---

# 55. Financial Record Deletion

For financial records:

**Do not physically delete important historical transactions unless explicitly required by the accounting/business rules.**

Instead consider:

```text
VOID
REVERSED
CANCELLED
```

with an audit trail.

This preserves financial history.

---

# 56. Concurrency

Financial operations must account for concurrent updates.

Example:

Two administrators should not be able to accidentally create duplicate financial records because both submitted the same operation simultaneously.

Use:

* Unique constraints
* Transactions
* Idempotency where appropriate
* Server-side validation

---

# 57. Performance

The application should remain responsive as data grows.

Priorities:

* Pagination
* Database indexing
* Server-side filtering
* Server-side sorting
* Lazy loading
* Efficient queries
* Cached dashboard summaries where appropriate

Do not load the entire transaction history into the browser.

---

# 58. Dashboard Performance

Dashboard queries should use optimized aggregate queries.

Avoid:

```text
Fetch all transactions
        ↓
Calculate everything in browser
```

Prefer:

```text
Database Aggregate
        ↓
Dashboard API
        ↓
UI
```

---

# 59. Security Logging

Security-sensitive events should be logged.

Examples:

* Login
* Failed login
* Role changes
* Member verification
* Loan approval
* Financial mutation
* User permission changes

Do not log passwords or sensitive authentication secrets.

---

# 60. AI Coding Rules

When using AI coding agents to implement the application:

## DO

* Read `PRD.md`
* Read `design.md`
* Read `architecture.md`
* Inspect existing code
* Reuse existing components
* Follow existing naming conventions
* Preserve working functionality
* Keep TypeScript strict
* Centralize business rules
* Validate financial calculations
* Validate RBAC
* Test important financial operations

## DO NOT

* Rewrite the entire project for a small feature
* Introduce unnecessary dependencies
* Change the framework without instruction
* Change the architecture without reason
* Duplicate business logic
* Hardcode financial rules repeatedly
* Create duplicate components
* Bypass RBAC
* Store sensitive data unnecessarily
* Implement a penalty system
* Invent financial rules
* Remove existing functionality without instruction

---

# 61. Implementation Priority

Recommended implementation order:

```text
1. Project Foundation
        ↓
2. Design Tokens
        ↓
3. Global Layout
        ↓
4. Authentication
        ↓
5. RBAC
        ↓
6. Public Website
        ↓
7. Registration
        ↓
8. Member Management
        ↓
9. Savings
        ↓
10. Loan Management
        ↓
11. Loan Period & Extension
        ↓
12. Cash & Transactions
        ↓
13. Admin Dashboard
        ↓
14. Reports
        ↓
15. Audit Trail
        ↓
16. Responsive Polish
        ↓
17. Accessibility
        ↓
18. Performance Optimization
```

Do not begin with advanced visual effects before the core business logic works correctly.

---

# 62. Testing Strategy

Testing priority should follow financial risk.

## Highest Priority

* Authentication
* RBAC
* Savings calculation
* Loan calculation
* Installment calculation
* Administrative fee
* Loan extension
* Transaction creation
* Financial balance
* Audit trail

## Medium Priority

* Dashboard
* Reports
* Member management
* Registration flow

## UI Priority

* Responsive layout
* Form validation
* Loading states
* Empty states
* Error states
* Accessibility

---

# 63. Definition of Done

A feature is complete only when:

* UI works
* Business logic works
* Validation works
* Authorization works
* Financial calculations are correct
* Audit trail works where required
* Responsive layout works
* Loading states work
* Error states work
* Empty states work
* TypeScript passes
* No unrelated functionality is broken
* No unnecessary dependency was introduced
* PRD behavior is respected
* Design system is respected
* Architecture rules are respected

---

# 64. Source of Truth

When conflicts occur:

```text
PRD.md
   ↓
Product Requirements & Business Rules

design.md
   ↓
Visual & UX Rules

architecture.md
   ↓
Technical Implementation Rules
```

The three documents work together.

### PRD answers:

> What should the product do?

### design.md answers:

> How should the product look and feel?

### architecture.md answers:

> How should the product be implemented?

---

# 65. Critical Business Rule

The following rule must always be preserved:

> **Pinjaman tidak memiliki denda keterlambatan.**

When the current 3-month loan period ends and the loan has not been fully repaid:

```text
Loan Period Ends
       ↓
Remaining Balance
       ↓
Loan Period Extended
       ↓
New 3-Month Period
       ↓
Administrative Fee
Rp30.000
       ↓
Installment Continues
```

There is no additional penalty calculation.

The Rp30.000 is the **administrative fee for the new 3-month period**, not a late-payment fine.

This rule must be reflected consistently in:

* Database
* Backend
* Financial calculations
* Loan UI
* Loan timeline
* Reports
* Transactions
* Dashboard
* Audit trail

---

# 66. Final Architecture Goal

The final system should be:

```text
Secure
   +
Modular
   +
Maintainable
   +
Financially Accurate
   +
Role-Aware
   +
Transparent
   +
Scalable
```

The architecture must support the complete cooperative workflow:

```text
PUBLIC
   ↓
REGISTER
   ↓
VERIFY OFFLINE
   ↓
PAY SIMPANAN POKOK
   ↓
MEMBER ACTIVE
   ↓
SIMPANAN WAJIB
   ↓
LOAN APPLICATION
   ↓
LOAN APPROVAL
   ↓
DISBURSEMENT
   ↓
INSTALLMENT
   ↓
PERIOD ENDS
   ↓
IF NOT PAID
   ↓
LOAN PERIOD EXTENSION
   ↓
ADMIN FEE Rp30.000 / 3 MONTHS
   ↓
CONTINUE INSTALLMENT
   ↓
PAID OFF
   ↓
FINANCIAL REPORT
   ↓
AUDIT TRAIL
```

The architecture must prioritize **financial integrity, role-based security, traceability, maintainability, and a clear separation between business logic and presentation**.

**Do not invent business rules that are not defined in `PRD.md`.**

**Do not introduce penalty/denda logic.**

**Do not bypass RBAC.**

**Do not modify financial history destructively without an explicit business requirement.**

**Keep the implementation aligned with `PRD.md` and `design.md`.**
