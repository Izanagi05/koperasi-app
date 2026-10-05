# Sistem Informasi Koperasi — Design System & UX Guide

## 1. Purpose

This document defines the visual identity, UX principles, interaction language, color system, typography, layout philosophy, component behavior, motion direction, and responsive behavior of the **Sistem Informasi Koperasi**.

**This document is the visual source of truth.**

The design must remain consistent across:

* Public Website
* Company Profile
* Registration
* Authentication
* Member Dashboard
* Savings
* Loan
* Loan Extension
* Admin Dashboard
* Member Management
* Financial Management
* Cash & Transactions
* Reports
* Audit Trail
* Settings
* Modals
* Forms
* Tables
* Interactive States
* Responsive Layouts

The design must always follow the requirements defined in `PRD.md`.

---

# 2. Core Design Concept

The product is:

> **A Modern Digital Cooperative**

The experience combines:

**Financial transparency + community + trust + simplicity + modern technology.**

The core emotional journey:

```text
Discover
   ↓
Understand
   ↓
Register
   ↓
Become a Member
   ↓
Save
   ↓
Borrow
   ↓
Repay
   ↓
Grow Together
```

The interface should communicate:

> **"Keuangan koperasi yang transparan, sederhana, dan dekat dengan anggota."**

The user should feel:

* Safe
* Respected
* Informed
* Confident
* Comfortable
* In control

The system should never make financial information feel intimidating.

---

# 3. Design Personality

The product should feel:

* Professional
* Trustworthy
* Modern
* Human
* Warm
* Calm
* Clear
* Premium
* Approachable
* Financially credible

It should NOT feel:

* Corporate-heavy
* Generic SaaS
* Like an old banking website
* Like a government administration portal
* Cold
* Overly technical
* Overly futuristic
* Cyberpunk
* Childish
* Overly playful
* Visually noisy

The design should balance:

```text
Professional Financial Product
          +
Modern Digital Experience
          +
Community-Oriented Institution
```

---

# 4. Anti-AI-Slop Rules

The project must avoid generic AI-generated interface patterns.

## DO NOT use:

* Excessive glassmorphism
* Excessive gradients
* Giant glowing circles
* Random blobs
* Random 3D objects
* Generic AI illustrations
* Excessive floating cards
* Every section inside a card
* Repetitive card grids
* Excessive rounded rectangles
* Excessive pill-shaped UI
* Random badges
* Excessive neon
* Generic SaaS hero sections
* Huge meaningless headlines
* Decorative elements without purpose
* Excessive shadows
* Excessive blur
* Excessive animations
* Dashboard packed with unnecessary charts

Do not make the interface impressive by adding more effects.

Make it impressive through:

**composition, typography, hierarchy, spacing, information design, interaction, and visual storytelling.**

---

# 5. Visual Philosophy

The visual metaphor of the product is:

> **"A modern cooperative office transformed into a digital experience."**

The interface should combine:

**Human trust**

with

**Financial clarity**

and

**Modern technology.**

Public pages should feel welcoming.

Member pages should feel personal.

Admin pages should feel structured and powerful.

Pengawas pages should feel transparent and informative.

---

# 6. Visual Hierarchy

The interface must always establish a clear hierarchy.

Priority:

```text
Primary Information
        ↓
Important Action
        ↓
Supporting Information
        ↓
Secondary Details
```

For financial information:

```text
Total
 ↓
Breakdown
 ↓
Transaction History
 ↓
Detailed Information
```

Do not force users to scan multiple cards to understand their financial situation.

---

# 7. Color Psychology

Color should communicate meaning rather than decoration.

Primary brand direction:

```text
Deep Emerald
Forest Green
Warm Neutral
Dark Charcoal
Soft Gray
```

The overall palette should feel:

* Stable
* Natural
* Trustworthy
* Modern
* Financial
* Human

---

# 8. Primary Green — Trust & Growth

Suggested primary colors:

```text
#0B6B4F
#087F5B
#0FA36B
```

Meaning:

* Growth
* Stability
* Trust
* Prosperity
* Positive financial movement
* Community

Use green for:

* Primary CTA
* Active navigation
* Positive financial states
* Savings growth
* Successful actions
* Confirmations
* Important highlights

Green should remain an accent.

Do not turn the entire interface green.

---

# 9. Deep Green — Brand Anchor

Suggested:

```text
#064E3B
```

Use for:

* Important headings
* Brand elements
* Hero visual anchors
* Dark sections
* Strong navigation states

This color provides visual depth without relying on black.

---

# 10. Neutral System

Suggested light neutral palette:

```text
Background
#F7F8F5

Surface
#FFFFFF

Secondary Surface
#F0F3EF

Elevated Surface
#FFFFFF

Text
#17211C

Secondary Text
#526158

Muted Text
#7A857F

Border
#DCE3DE
```

The interface should have a warm neutral feeling rather than pure white everywhere.

Avoid excessive contrast.

---

# 11. Financial Status Colors

Color must communicate state consistently.

## Success

```text
#168A5B
```

Use for:

* Paid
* Active
* Completed
* Positive cash flow
* Successful verification

## Warning

```text
#C78A18
```

Use for:

* Pending
* Waiting verification
* Upcoming payment
* Period approaching end

## Error

```text
#C84C4C
```

Use only for:

* Failed transactions
* Invalid data
* Destructive actions
* Critical system errors

Red must never be used as a representation of "bad member".

---

# 12. Financial Color Philosophy

Financial numbers should not rely only on color.

Example:

```text
+ Rp5.000
Simpanan Wajib
```

Use:

* Typography
* Icons
* Labels
* Supporting context
* Color

to communicate meaning.

Color alone must never be the only indicator.

---

# 13. Typography

Typography should feel:

**Modern + Institutional + Human**

Use:

* One strong display/heading typeface
* One highly readable body typeface

Avoid excessive font combinations.

Hierarchy should come from:

```text
Size
Weight
Spacing
Contrast
Position
```

not from decorative typography.

---

# 14. Financial Typography

Financial numbers are important visual anchors.

Example:

```text
Total Simpanan

Rp 24.850.000
```

The number should be visually prominent.

Use clear numeric formatting.

Avoid:

* Excessive giant numbers
* Decorative number styles
* Difficult-to-read fonts
* Excessive monospaced typography

Numbers should feel precise and trustworthy.

---

# 15. Layout Philosophy

Avoid predictable:

```text
Card
Card
Card
Card
```

Instead use:

* Strong whitespace
* Editorial composition
* Clear grid
* Layered sections
* Asymmetric composition where appropriate
* Large financial figures
* Charts integrated into layouts
* Timeline structures
* Tables with breathing room
* Open sections

The layout should have visual rhythm.

Some sections should be information-dense.

Others should breathe.

---

# 16. Grid System

Use a consistent layout grid.

Desktop:

```text
12-column grid
```

Tablet:

```text
8-column grid
```

Mobile:

```text
4-column grid
```

Use consistent:

* Margins
* Gaps
* Padding
* Alignment

Avoid arbitrary spacing.

---

# 17. Border Radius

Use a refined radius system.

Suggested:

```text
Small
8px

Medium
12px

Large
16px

Featured
20px
```

Do not round every element heavily.

Tables, inputs, buttons, cards, and modals should have a consistent radius language.

---

# 18. Shadows

Shadows should be subtle.

Use shadows to communicate:

* Elevation
* Focus
* Modal depth
* Floating navigation

Avoid:

* Heavy shadows
* Large blurry shadows
* Multiple shadows stacked together

Most surfaces should rely on:

**contrast + spacing + border**

rather than shadows.

---

# 19. Public Website Philosophy

The public website should feel like an introduction to a trustworthy institution.

It should answer:

```text
Siapa koperasi ini?
        ↓
Apa yang ditawarkan?
        ↓
Bagaimana cara menjadi anggota?
        ↓
Bagaimana simpanan bekerja?
        ↓
Bagaimana pinjaman bekerja?
        ↓
Bagaimana cara mulai?
```

The website should never feel like an admin dashboard.

---

# 20. Public Hero

The hero should immediately establish trust.

Primary message:

> **Bersama Membangun Kesejahteraan.**

Supporting message should explain the cooperative in simple language.

Hero composition should include:

* Strong typography
* Clear CTA
* Secondary action
* Subtle financial/community visual
* Trust indicators

Avoid:

```text
Huge headline
Subtitle
Two buttons
Random illustration
```

as a generic SaaS hero.

Instead use:

* Strong composition
* Layered visual elements
* Editorial spacing
* Human-centered imagery or purposeful abstract financial visual

---

# 21. Public Website Sections

Suggested flow:

```text
Navbar
   ↓
Hero
   ↓
Trust / Key Benefits
   ↓
About Cooperative
   ↓
How Membership Works
   ↓
Savings
   ↓
Loan
   ↓
Transparency
   ↓
FAQ
   ↓
CTA
   ↓
Footer
```

Each section must have a different visual rhythm.

Do not make every section identical.

---

# 22. Trust Section

Trust should be communicated visually.

Possible information:

* Transparent transactions
* Secure member data
* Clear financial records
* Structured loan management
* Activity tracking

Use:

* Typography
* Numbers
* Small illustrations
* Data visualization
* Editorial composition

Avoid generic icon grids.

---

# 23. Membership Journey

Membership should be represented as a clear visual journey.

```text
01
Daftar Online

↓

02
Verifikasi Offline

↓

03
Bayar Simpanan Pokok

↓

04
Akun Diaktifkan

↓

05
Menjadi Anggota
```

Use timeline design.

The offline verification requirement must be visually obvious.

---

# 24. Registration UX

Registration should feel:

**Simple + Safe + Reassuring**

Use multi-step forms.

```text
Biodata
   ↓
Akun
   ↓
Review
   ↓
Verifikasi Offline
   ↓
Aktivasi
```

Always show progress.

Do not present a massive form on one page.

---

# 25. Registration Confirmation

After registration:

Show a clear success state.

Example:

> **Pendaftaran berhasil dikirim.**

Then explain:

> Silakan datang ke kantor koperasi untuk melakukan verifikasi data dan pembayaran Simpanan Pokok sebesar Rp1.000.000.

The next action must be obvious.

---

# 26. Member Experience

The member interface should feel:

> **Personal financial space**

rather than an administration system.

Primary navigation should remain simple.

Possible navigation:

```text
Beranda
Simpanan
Pinjaman
Transaksi
Profil
```

Do not overwhelm members with administrative terminology.

---

# 27. Member Dashboard

The dashboard should answer immediately:

```text
Berapa simpanan saya?
        ↓
Apakah saya punya pinjaman?
        ↓
Berapa sisa pinjaman?
        ↓
Kapan cicilan berikutnya?
        ↓
Apa aktivitas keuangan terbaru?
```

Primary visual:

**Total Simpanan**

Secondary information:

* Simpanan Pokok
* Simpanan Wajib
* Pinjaman
* Cicilan berikutnya

---

# 28. Savings Experience

Savings should feel positive and transparent.

Show:

```text
Total Simpanan

Simpanan Pokok
Simpanan Wajib

↓

Pertumbuhan

↓

Riwayat Transaksi
```

Use simple charts.

Avoid financial dashboards that look like stock trading platforms.

---

# 29. Savings Visualization

Potential visualization:

```text
Simpanan

Rp 25.000.000
│
│       ╭──────
│    ╭──╯
│ ╭──╯
└────────────────
 Jan Feb Mar Apr
```

Charts should communicate trends rather than overwhelm the user with data.

---

# 30. Loan Experience

Loan interface must communicate:

**Clarity + Responsibility + Transparency**

Show:

* Amount
* Tenor
* Installment
* Administrative fee
* Remaining balance
* Payment schedule
* Loan status

Every financial calculation should be understandable.

---

# 31. Loan Application

The application should feel like a guided process.

```text
Nominal
   ↓
Tenor
   ↓
Calculation
   ↓
Review
   ↓
Submit
```

The system should dynamically explain:

```text
Pinjaman
Rp10.000.000

Tenor
6 Bulan

Estimasi Cicilan
Rp1.666.667 / bulan

Biaya Administrasi
Rp30.000 / 3 bulan
```

Avoid overwhelming forms.

---

# 32. Loan Timeline

The loan timeline is an important visual component.

Example:

```text
Periode 1
Bulan 1–3
Admin Rp30.000

       ↓

Perpanjangan

       ↓

Periode 2
Bulan 4–6
Admin Rp30.000

       ↓

Perpanjangan

       ↓

Lunas
```

The timeline should make the loan lifecycle understandable at a glance.

---

# 33. Loan Extension

IMPORTANT:

There is **NO late-payment penalty**.

Do not use visual language that suggests punishment.

Never use:

* Red warning screens
* "Penalty"
* "Fine"
* "Denda"
* Aggressive warning language

Instead communicate:

> **Periode pinjaman diperpanjang**

and:

> **Biaya administrasi periode: Rp30.000**

The experience should feel informational rather than punitive.

---

# 34. Loan Status

Use a consistent status system:

```text
Diajukan
   ↓
Diproses
   ↓
Disetujui
   ↓
Dicairkan
   ↓
Berjalan
   ↓
Diperpanjang
   ↓
Lunas
```

Use visual progression rather than relying only on badges.

---

# 35. Admin Experience

The admin interface should feel:

**Powerful + Structured + Efficient**

Unlike the member interface, admin pages can contain more information.

However:

> More information does not mean more visual noise.

Prioritize:

* Search
* Filtering
* Sorting
* Quick actions
* Data hierarchy
* Clear status
* Financial summaries

---

# 36. Admin Navigation

Suggested sidebar:

```text
Dashboard

Anggota
  └ Pendaftaran
  └ Anggota Aktif

Simpanan

Pinjaman

Kas & Transaksi

Laporan

Audit Trail

Pengaturan
```

The current section must always be visually obvious.

---

# 37. Admin Dashboard

The dashboard should provide an immediate overview.

Primary metrics:

```text
Total Aset
Total Simpanan
Total Piutang
Saldo Kas
```

Secondary metrics:

```text
Anggota Aktif
Pinjaman Aktif
Pendapatan Admin
Pengeluaran
```

Do not make every metric visually equal.

Create hierarchy.

---

# 38. Financial Dashboard

Use a combination of:

* Large KPI
* Line chart
* Bar chart
* Recent transactions
* Loan status
* Activity timeline

Possible structure:

```text
┌─────────────────────────────┐
│ Total Aset                  │
│ Rp xxx.xxx.xxx              │
└─────────────────────────────┘

┌───────────┐ ┌───────────────┐
│ Simpanan  │ │ Kas           │
└───────────┘ └───────────────┘

┌─────────────────────────────┐
│ Cash Flow                   │
│             Chart           │
└─────────────────────────────┘

┌─────────────────┐ ┌─────────┐
│ Recent Activity │ │ Loans   │
└─────────────────┘ └─────────┘
```

---

# 39. Data Visualization

Charts should be:

* Minimal
* Readable
* Informative
* Consistent

Use:

* Line chart for trends
* Bar chart for comparisons
* Donut chart only when useful
* Progress chart for loan repayment
* Area chart for cash flow when appropriate

Avoid:

* 3D charts
* Decorative charts
* Too many colors
* Unnecessary legends
* Dense data points

---

# 40. Member Management

Member management should prioritize scanning.

Table hierarchy:

```text
Nama
ID
Status
Simpanan
Pinjaman
Tanggal Bergabung
Action
```

Use:

* Search
* Filter
* Sorting
* Pagination

Avoid excessively dense rows.

---

# 41. Member Detail

Member detail should feel like a complete profile.

Structure:

```text
Profile
   ↓
Membership
   ↓
Savings
   ↓
Loans
   ↓
Transactions
   ↓
Activity
```

Use tabs where appropriate.

Do not display everything simultaneously.

---

# 42. Financial Management

Finance pages should prioritize:

**Accuracy + clarity + control**

Every transaction should clearly communicate:

```text
What?
Who?
When?
How much?
Why?
Recorded by whom?
```

Example:

```text
+ Rp30.000
Biaya Administrasi Periode
PJM-00231
28 September 2026
Recorded by Bendahara
```

---

# 43. Transaction Design

Use visual differentiation between:

**Income**

and

**Expense**

But do not rely solely on red/green.

Use:

* Direction icon
* Label
* Typography
* Amount formatting
* Supporting description

---

# 44. Reports

Reports should feel official but modern.

Use:

* Clear report title
* Date range
* Filter
* Summary
* Visualization
* Detailed table
* Export action

Report hierarchy:

```text
Summary
   ↓
Visualization
   ↓
Detailed Data
```

Avoid turning reports into huge spreadsheet-like screens.

---

# 45. Audit Trail

Audit Trail should feel transparent and trustworthy.

Use timeline/list design.

Example:

```text
● Bendahara
  Mencatat pembayaran cicilan

  PJM-00231
  10:42 WIB

● Sekretaris
  Memverifikasi anggota baru

  AGT-00124
  09:31 WIB
```

Important actions should remain traceable.

---

# 46. Role-Based UX

The UI must adapt to the user's role.

## Ketua

Full access.

The interface can expose all modules.

---

## Bendahara

Prioritize:

* Dashboard
* Simpanan
* Pinjaman
* Kas
* Transaksi
* Laporan

Financial actions should be easy to access.

---

## Sekretaris

Prioritize:

* Anggota
* Pendaftaran
* Verifikasi
* Pinjaman
* Administrasi

---

## Pengawas

The interface is:

**Read-Only Monitoring**

The user can see:

* Data
* Reports
* Analytics
* Transactions
* Activities

But cannot:

* Create
* Edit
* Delete
* Approve
* Mutate financial records

Editing controls should not simply appear disabled everywhere.

Where possible, unauthorized actions should be hidden entirely.

---

# 47. Buttons

Primary button:

* Strong brand color
* High contrast
* Clear action
* Strong hover state

Examples:

```text
Daftar Sekarang
Ajukan Pinjaman
Simpan
Verifikasi
Konfirmasi
```

Secondary:

```text
Lihat Detail
Pelajari
Kembali
Batal
```

Danger:

```text
Hapus
Batalkan
```

Use danger styling sparingly.

---

# 48. Forms

Forms should feel:

**Simple + Structured + Calm**

Rules:

* Clear labels
* Helpful descriptions
* Logical grouping
* Inline validation
* Visible required fields
* Clear error messages

Do not rely on placeholder text as labels.

---

# 49. Tables

Tables should prioritize readability.

Rules:

* Comfortable row height
* Clear column hierarchy
* Sticky header when necessary
* Clear action area
* Responsive behavior
* Pagination
* Search
* Filters

On mobile, convert tables into:

* Stacked cards
* List rows
* Detail drawers

depending on the information density.

---

# 50. Cards

Cards are supporting components, not the foundation of every layout.

Use cards for:

* Financial summaries
* Important information
* Loan summary
* Member summary
* Reports
* Selected grouped information

Do not put:

* Hero sections
* Every paragraph
* Every chart
* Every button

inside cards.

---

# 51. Modal Design

Use modals for:

* Confirmation
* Important information
* Quick actions
* Transaction confirmation
* Loan confirmation

Avoid using large modals for entire workflows when a dedicated page would be clearer.

---

# 52. Empty States

Empty states should be helpful.

Examples:

```text
Belum ada pinjaman aktif.

Anda belum memiliki pinjaman.
```

or:

```text
Belum ada transaksi.

Transaksi keuangan Anda akan muncul di sini.
```

Include CTA when relevant.

Do not make empty states feel like errors.

---

# 53. Loading States

Use:

* Skeleton loaders
* Progressive loading
* Subtle transitions

Avoid generic full-screen spinners whenever possible.

Tables should have skeleton rows.

Cards should have skeleton structures.

Charts should have lightweight loading states.

---

# 54. Error States

Error messages must be:

* Clear
* Human
* Actionable

Avoid technical messages like:

```text
500 Internal Server Error
```

as the primary user-facing message.

Prefer:

> **Data belum dapat dimuat.**

> Coba lagi beberapa saat kemudian.

---

# 55. Success States

Successful actions should receive immediate feedback.

Examples:

```text
Pendaftaran berhasil dikirim.

Pembayaran berhasil dicatat.

Data anggota berhasil diperbarui.

Periode pinjaman berhasil diperpanjang.
```

Use subtle animation.

Do not over-celebrate financial transactions.

---

# 56. Motion Design

Motion is part of the product language.

Use motion for:

```text
Navigation
Feedback
State Change
Progression
Data Transition
```

Not decoration.

Motion should feel:

* Smooth
* Calm
* Precise
* Professional
* Natural

---

# 57. Motion Characteristics

Public website:

* Slightly expressive
* Smooth
* Editorial
* Welcoming

Member interface:

* Calm
* Responsive
* Subtle

Admin interface:

* Fast
* Precise
* Functional

Do not use the same motion intensity everywhere.

---

# 58. Microinteractions

Use subtle:

* Button hover
* Navigation transitions
* Table row hover
* Chart animation
* Modal transitions
* Dropdown transitions
* Toast appearance
* Progress animation
* Form validation feedback
* Success feedback

Microinteractions should confirm user actions.

They should never distract from financial information.

---

# 59. Scroll Experience

The public website may use smooth scrolling and subtle scroll-based transitions.

Possible:

* Section reveal
* Text reveal
* Image movement
* Parallax
* Number animation
* Timeline progression

Do not make the entire website scroll-jacky.

The scroll experience should feel:

**smooth + premium + intentional.**

Admin and member dashboards should prioritize usability over scroll effects.

---

# 60. Responsive UX

Desktop and mobile must both be intentionally designed.

Do not simply shrink desktop layouts.

### Desktop

Use:

```text
Sidebar
+
Main Content
```

### Tablet

Use:

```text
Compact Sidebar
+
Main Content
```

### Mobile

Use:

```text
Compact Header
+
Bottom Navigation / Drawer
+
Single-column Content
```

Financial information must remain readable.

---

# 61. Accessibility

Maintain:

* Strong color contrast
* Keyboard navigation
* Clear focus states
* Readable typography
* Semantic hierarchy
* Accessible form labels
* Non-color status indicators
* Reduced motion support

Visual aesthetics must never reduce usability.

---

# 62. Responsive Data Strategy

Complex desktop components should transform intelligently.

Example:

```text
Desktop Table
      ↓
Tablet Compact Table
      ↓
Mobile List
```

Do not force users to horizontally scroll large tables whenever the information can be represented more clearly.

---

# 63. Design Consistency Rules

Do not randomly introduce:

* New colors
* New typography
* New radius
* New shadows
* New button styles
* New card styles
* New status colors

Every new component must follow the existing system.

---

# 64. Financial Terminology Consistency

The following terminology must remain consistent throughout the application.

Use:

* Simpanan Pokok
* Simpanan Wajib
* Pinjaman
* Cicilan
* Biaya Administrasi
* Perpanjangan Periode
* Biaya Administrasi Periode
* Sisa Pinjaman
* Lunas

Do NOT use:

* Denda
* Penalti
* Late Fee
* Fine
* Denda Keterlambatan

The system does not implement a penalty mechanism.

---

# 65. Loan Extension Visual Language

The extension state should be informative rather than alarming.

Correct:

```text
Periode pinjaman telah berakhir.

Sisa pinjaman:
Rp3.500.000

Periode berikutnya:
3 bulan

Biaya administrasi:
Rp30.000
```

Avoid:

```text
PERINGATAN!
ANDA TERLAMBAT!
DENDA!
```

The product should never shame members because they have not completed a loan within the current period.

---

# 66. Information Density

Different interfaces have different density levels.

### Public

Low density.

Focus on:

```text
Story
Trust
Understanding
CTA
```

### Member

Medium-low density.

Focus on:

```text
Personal Finance
Actions
Status
History
```

### Admin

Medium-high density.

Focus on:

```text
Data
Analytics
Operations
Financial Control
```

### Pengawas

Medium density.

Focus on:

```text
Monitoring
Reports
Transparency
Activity
```

---

# 67. Visual Rhythm

Every page should have a rhythm.

Example:

```text
Large Visual
      ↓
Short Explanation
      ↓
Detailed Information
      ↓
Interactive Element
      ↓
Whitespace
      ↓
Next Section
```

Do not create walls of identical cards.

---

# 68. Photography & Illustration

If visual assets are used:

Prefer:

* Authentic community photography
* Professional cooperative/environmental context
* Human-centered imagery
* Abstract financial visualization
* Custom illustrations

Avoid:

* Generic corporate stock photography
* Overused handshake imagery
* Generic smiling businessman photos
* Generic AI-generated people
* Random 3D finance illustrations

Assets should reinforce trust and community.

---

# 69. Iconography

Use one consistent icon family.

Icons should be:

* Simple
* Professional
* Clear
* Consistent stroke weight

Do not mix multiple icon styles.

Icons should support comprehension rather than become decoration.

---

# 70. Design Decision Rule

When choosing between:

**More visual effects**

and

**Better hierarchy**

choose:

**Better hierarchy.**

When choosing between:

**More animation**

and

**Clearer interaction**

choose:

**Clearer interaction.**

When choosing between:

**More cards**

and

**Better information architecture**

choose:

**Better information architecture.**

When choosing between:

**More decoration**

and

**Better trust**

choose:

**Better trust.**

When choosing between:

**More complexity**

and

**Simpler user experience**

choose:

**Simpler user experience.**

---

# 71. Final Design Goal

The Sistem Informasi Koperasi should feel like:

> **A modern cooperative that people can trust.**

It should not feel like:

* A banking clone
* A generic SaaS dashboard
* A government portal
* A student template
* An AI-generated interface

The product should communicate:

```text
TRUST
  ↓
TRANSPARENCY
  ↓
SIMPLICITY
  ↓
FINANCIAL CLARITY
  ↓
COMMUNITY
```

Every design decision should support the central product experience:

```text
REGISTER
   ↓
VERIFY
   ↓
BECOME A MEMBER
   ↓
SAVE
   ↓
BORROW
   ↓
REPAY
   ↓
EXTEND IF NECESSARY
   ↓
COMPLETE
   ↓
GROW TOGETHER
```

The interface should make financial information feel **clear rather than intimidating**, administrative processes feel **simple rather than complicated**, and the cooperative feel **modern without losing its human character**.

The final product must look and feel like a **production-ready digital product designed by a professional product design team**, with strong visual identity, thoughtful UX, refined assets, consistent interaction patterns, and a cohesive design language across every screen.
