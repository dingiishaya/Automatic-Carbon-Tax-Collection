# 🌱 Automatic Carbon Tax Collection Smart Contract

A blockchain-based smart contract system for automating carbon tax collection from companies based on their emissions reporting. Built on the Stacks blockchain using Clarity.

## 🚀 Overview

This smart contract enables transparent and automated carbon tax collection by:
- 📋 Registering companies in the system
- 📊 Recording emissions reports from companies  
- ✅ Verifying emissions data by authorized regulators
- 💰 Automatically calculating and collecting carbon taxes
- 🔍 Providing transparent tracking of all transactions

## ✨ Features

### For Companies 🏢
- **Register Company**: Join the carbon tax system with company details
- **Report Emissions**: Submit periodic emissions data
- **Pay Carbon Tax**: Pay calculated taxes on verified emissions
- **View Company Info**: Check registration status and tax history

### For Regulators 🏛️
- **Verify Reports**: Validate company emissions reports
- **Set Tax Rates**: Adjust carbon tax rates as needed
- **Monitor Compliance**: Track company reporting and payments
- **Manage System**: Deactivate companies, transfer ownership

### For Public 👥
- **Transparency**: View total tax collected and company data
- **Audit Trail**: Check emission reports and payment history

## 🛠️ Contract Functions

### Read-Only Functions

```clarity
(get-contract-owner)           ; Get contract owner address
(get-carbon-tax-rate)          ; Get current tax rate per unit
(get-total-tax-collected)      ; Get total taxes collected
(get-reporting-deadline)       ; Get reporting deadline in blocks
(get-company-info company-id)  ; Get company information
(get-company-by-principal)     ; Get company info by owner
(get-emission-report company-id period) ; Get emission report
(calculate-carbon-tax amount)  ; Calculate tax for emissions
(is-reporting-overdue company-id period) ; Check if reporting is late
```

### Public Functions

```clarity
; Company Functions
(register-company name industry)         ; Register new company
(report-emissions amount period)         ; Submit emissions report
(pay-carbon-tax company-id period)       ; Pay tax on verified report

; Regulator Functions  
(verify-emission-report company-id period) ; Verify emissions data
(set-carbon-tax-rate new-rate)           ; Update tax rate
(set-reporting-deadline new-deadline)     ; Update reporting deadline
(deactivate-company company-id)          ; Deactivate a company
(transfer-ownership new-owner)           ; Transfer contract ownership
```

## 🏁 Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- Node.js and npm for testing

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd Automatic-Carbon-Tax-Collection
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Run tests**
   ```bash
   npm test
   ```

4. **Check contract syntax**
   ```bash
   clarinet check
   ```

## 📈 Usage Examples

### 1. Register a Company
```clarity
(register-company "EcoTech Industries" "Manufacturing")
; Returns: (ok u1) - company ID
```

### 2. Report Emissions  
```clarity
(report-emissions u1000 u1)  ; 1000 units for period 1
; Returns: (ok u50000) - calculated tax amount
```

### 3. Verify Report (Regulator Only)
```clarity
(verify-emission-report u1 u1)  ; Verify company 1, period 1
; Returns: (ok true)
```

### 4. Pay Carbon Tax
```clarity
(pay-carbon-tax u1 u1)  ; Pay tax for company 1, period 1
; Returns: (ok u1) - payment ID
```

## 💼 Business Logic

### Tax Calculation 📊
- **Tax Amount** = Emissions Amount × Carbon Tax Rate
- **Default Rate**: 50 micro-STX per emission unit
- **Rate Range**: 1-1000 micro-STX per unit

### Reporting Cycle 📅
- **Default Deadline**: 52,560 blocks (~1 year on Stacks)
- **Process**: Report → Verify → Pay
- **Status Tracking**: Unverified → Verified → Paid

### Access Control 🔐
- **Companies**: Can register, report, and pay taxes
- **Contract Owner**: Can verify reports and manage system
- **Public**: Can view all data for transparency

## 🔒 Security Features

- ✅ Input validation on all parameters
- ✅ Access control for sensitive functions  
- ✅ Prevent duplicate registrations
- ✅ Prevent double payments
- ✅ Comprehensive error handling
- ✅ Rate limiting through blockchain consensus

## 🌍 Environmental Impact

This smart contract promotes environmental responsibility by:
- 🎯 Incentivizing emission reductions through taxation
- 📈 Providing transparent carbon accounting
- 🔄 Automating compliance processes
- 💡 Enabling data-driven environmental policy

## 🧪 Testing

Run the test suite to ensure contract functionality:

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Start local devnet
clarinet console
```

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.


## 🔮 Future Enhancements

- 🌐 Integration with IoT sensors for automated reporting
- 📱 Mobile app for company management
- 🔗 Cross-chain carbon credit trading
- 📊 Advanced analytics and reporting dashboards
- 🤖 AI-powered emissions estimation and verification

