@UI @Import
Feature: CSV Import

  @Smoke
  Scenario: Import a CSV file into an account
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Nadia Tremblay"
    When the user opens the account for "Nadia Tremblay"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-15,deposit,1500.00,January salary,,Salary
      2026-01-18,withdrawal,85.50,"Groceries, weekly",Loblaws,Groceries
      """
    Then the import preview shows "2 rows parsed"
    And the import button reads "Import 2 transactions"
    When the user confirms the import
    Then a confirmation toast "Imported 2 transactions" is shown
    And the available balance shows "$1,414.50"
    And the transaction history shows 2 records
    And the transaction "January salary" is listed
    And the transaction "Loblaws" is listed
    And the recent imports list shows "Jan 15 – Jan 18, 2026"

  Scenario: Import an RBC bank export
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Omar Haddad"
    When the user opens the account for "Omar Haddad"
    And the user chooses this CSV file to import:
      """
      "Account Type","Account Number","Transaction Date","Cheque Number","Description 1","Description 2","CAD$","USD$"
      Chequing,00000-0000000,1/15/2026,,"PAYROLL DEPOSIT","ACME INC",900.00,
      Chequing,00000-0000000,1/18/2026,,"TIM HORTONS #1234",,-4.50,
      """
    Then the import button reads "Import 2 transactions"
    When the user confirms the import
    Then the available balance shows "$895.50"
    And the transaction "Payroll Deposit" is listed
    And the transaction "Tim Hortons" is listed
    And the recent imports list shows "Jan 15 – Jan 18, 2026"

  Scenario: Imported transactions stay listed when an older request finishes last
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Remi Gauthier"
    When the user opens the account for "Remi Gauthier"
    And the user chooses a CSV file with 3 rows to import
    And the current month's history is slow to load
    And the user confirms the import
    Then the transaction "Generated 1" is listed
    When the slow history request finally finishes
    Then the transaction "Generated 1" is listed
    And the transaction history shows 3 records

  @Validation
  Scenario: Rows with errors are flagged and left out
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Paula Simard"
    When the user opens the account for "Paula Simard"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description
      2026-01-15,deposit,100.00,Good row
      2026-01-16,transfer,10.00,Bad type
      someday,deposit,10.00,Bad date
      2026-01-17,deposit,-5,Bad amount
      """
    Then the import preview shows "3 with errors"
    And the import preview shows 'Unknown type "transfer"'
    And the import preview shows 'Invalid date "someday"'
    And the import preview shows 'Invalid amount "-5"'
    And the import button reads "Import 1 transaction"
    When the user confirms the import
    Then the available balance shows "$100.00"

  @Validation
  Scenario: A file with no transactions is rejected
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Quentin Roy"
    When the user opens the account for "Quentin Roy"
    And the user chooses a CSV file with 0 rows to import
    Then the import preview shows "No data rows found in file."
    And there is nothing to import

  @Validation
  Scenario: A file with more than 500 rows is refused
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Tessa Cote"
    When the user opens the account for "Tessa Cote"
    And the user chooses a CSV file with 501 rows to import
    And the user attempts the import
    Then an error message shows "Cannot import more than 500 rows at once"
    And the available balance shows "$0.00"

  Scenario: The downloaded template can be imported as it is
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Amelie Roy"
    When the user opens the account for "Amelie Roy"
    And the user downloads the import template
    And the user chooses the downloaded file to import
    Then the import button reads "Import 2 transactions"
    When the user confirms the import
    Then the available balance shows "$1,414.50"

  Scenario: Import an RBC credit card export
    Given the user is on the dashboard
    And a "CREDIT" account exists for "Basil Khan"
    When the user opens the account for "Basil Khan"
    And the user chooses this CSV file to import:
      """
      "Account Type","Account Number","Transaction Date","Cheque Number","Description 1","Description 2","CAD$","USD$"
      Visa,4500000000000000,1/15/2026,,"STARBUCKS #55 MONTREAL",,-45.00,
      Visa,4500000000000000,1/20/2026,,"PAYMENT - THANK YOU",,20.00,
      """
    Then import row 1 has type "charge", merchant "Starbucks" and category "Dining"
    And import row 2 has type "payment", merchant "—" and category "—"
    When the user confirms the import
    Then the balance owed shows "$25.00"

  Scenario: Debits and credits count as withdrawals and deposits
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Celine Dubois"
    When the user opens the account for "Celine Dubois"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description
      2026-01-15,Credit,100.00,Refund
      2026-01-16,DEBIT,30.00,Bank fee
      """
    And the user confirms the import
    Then the available balance shows "$70.00"

  @CategorizationRules
  Scenario: A saved rule chooses the category, even over the one in the file
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Dario Conti"
    When the user visits the auto-categorize page
    And the user creates a categorization rule for merchant "Corner Store" with category "Groceries"
    And the user opens the account for "Dario Conti"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-15,deposit,100.00,Pay,,Salary
      2026-01-16,withdrawal,12.00,Snacks,CORNER STORE,Shopping
      """
    Then import row 2 has type "withdrawal", merchant "CORNER STORE" and category "Groceries"
    When the user confirms the import
    Then the transaction category "Groceries" is visible
