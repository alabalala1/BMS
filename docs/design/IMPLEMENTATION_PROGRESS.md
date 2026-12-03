# V2 implementation progress

## Completed screens
- 01: PIN / biometric login.
- 02: projects dashboard, search, filters, real financial data and creation sheet.
- 03: lifecycle workspace with exactly 12 tabs, grid tab selector, contextual actions, and the same five bottom navigation destinations.
- 04: three-step quotation wizard, editable lines, stored currency/date/unit/line discount, details, approval, sharing, cloning and invoice conversion.
- 06: home dashboard with the same providers, real alert counts, a presentation-only configured currency selector, responsive light/dark KPI cards, existing quick-create actions and fixed five-item navigation.
- 05: invoice details with live payment history, collection form, actual remaining amount, A4 preview/share/print and a reference QR code.

## Workspace data and existing functions
- BOQ estimates, stock records, tasks, custody records, report notes and meetings are persisted in project_workspace_entries, scoped by project and kind. Entries can be added, edited and deleted; tasks/meetings can be completed and custody marked returned.
- Progress is completed task count / task count; a project marked completed shows 100%. The elapsed timeline remains separately labelled by the existing timeline UI.
- Estimates are proposals, and stock quantities are manually recorded project balances. They do not create purchases, expenses or cash movements automatically.
- Existing purchase, expense, document, financing/loan repayment, timeline and network-device operations remain accessible. Reports can be exported as real PDFs.
- Database v7 adds workspace entries and quote/invoice metadata to the existing v6 database. No database reset is required.

## Financial document consistency
- The persisted quote total subtracts line discounts and the document discount. Fetching, editing and converting retain the same net amount and currency.
- Invoice conversion prevents a second conversion through the detail UI. Discounted line prices are carried into invoice items and the document discount is retained separately.
- Foreign-currency payments require the actual counterpart in treasury currency. The invoice payment and cash movement still commit together. No exchange rate is guessed.
- Base-currency dashboard/project aggregates exclude foreign-currency invoice amounts; each invoice and quotation displays its own currency. This is not a new consolidated currency-conversion reporting system.
- New PDFs show actual payment totals and any difference between stored invoice totals and line sums explicitly. Legacy invoice tax information that was never stored cannot be reconstructed.
- QR codes carry a document reference/summary; they are not a statutory tax-compliance QR implementation.

## Builds and identity
- Android only: universal, ARM32, ARM64 and x86_64. Flutter 3.44.0 is pinned.
- applicationId stays com.bms.app; per-run APK version codes are unified and increase on subsequent runs.
- Stable release signing requires BMS_KEYSTORE_BASE64, BMS_STORE_PASSWORD, BMS_KEY_PASSWORD and BMS_KEY_ALIAS in GitHub repository secrets. No signing key or secret is committed. Until configured, preview builds use an ephemeral debug key.
- The private key setup instructions are local in C:\apps\BMS\.signing\README.txt.

## Validation
- CI analyzes changed Dart sources and tests v6-to-v7 migration, fresh database creation, legacy project fields, persisted quote discounts/currency/date, and atomic foreign-currency payments with overpayment rejection.
- APK builds verify compilation. Physical-device behavior, biometric prompts and print/share system sheets still require device review.

## Home dashboard behavior
- Treasury balance, primary-currency invoice sum, costs and expected profit retain their existing definitions. Currency selection only multiplies their displayed values by the configured primary-to-secondary exchange rate; it does not mutate accounting settings or documents.
- The unread alert dot acknowledges the current alert set for the current home session. It returns when overdue invoice IDs or outstanding advances change. There is no new remote notification controller.
- Pull-to-refresh reloads the same providers; advances also refresh when ProjectFundsProvider notifies listeners. Returning from project/client/settings screens refreshes global aggregates after project-scoped providers were used.
- The overdue banner opens the overdue/unpaid invoice filter. The advances banner keeps repayment inside the project funding workflow.
- CI widget tests cover source totals, display currency, theme/logout callbacks, alert acknowledgment and updates, missing client references, and 320px RTL layouts with 2x text scale in both themes.

## Screens 07 and 08
- Quotation and invoice lists retain their providers and detail/create routes. Searches match references, project names and client names; status chips and chronological/reference sorting work on copied lists without mutating provider order.
- Active quotations map sent/active states to the active badge; draft and approved remain distinct filters. Invoice overdue status takes display priority over partial collection; the partial filter still includes overdue partially paid invoices.
- The existing unpaid/overdue constructor arguments initialize invoice list filters, including dashboard deep links. Collection ratios and financial footers use actual paidAmount values.
- More contains exactly six existing destinations in two groups. MainLayout continues to own the five-item navigation bar, avoiding duplicated navigation bars inside its child screens.
- Client cards retain client details, project workspace links and WhatsApp actions. Settlement opens the selected invoice collection form. Message totals stay grouped by currency; debt sorting uses the primary currency explicitly.
- Catalog CRUD keeps the existing fields and provider; numeric costs are validated and failed saves keep the editor open.
- Treasury keeps its global balance/deposit/withdrawal definitions when filtering the movement list. Adding a movement waits for persistence, rejects invalid amounts and propagates persistence failures to the UI.
- Memo quick-create uses a bottom sheet and the existing MemosProvider. Tapping a saved memo retains the existing full editor/PDF export; deletion remains confirmed.
- CI widget tests exercise filtering/search/sort, locked navigation, client settlement, catalog validation, treasury filtering, memo persistence feedback, and small RTL layouts in both themes.
