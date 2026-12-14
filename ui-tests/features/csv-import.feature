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

  @Smoke @Duplicates
  Scenario: Choosing the same file again offers nothing to import
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Wendy Chan"
    When the user opens the account for "Wendy Chan"
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    And the user chooses a CSV file with 3 rows to import
    Then the import preview shows "Everything in this file is already imported"
    And there is nothing to import
    And the available balance shows "$3.00"

  @Duplicates
  Scenario: An overlapping file imports only the new rows
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Xavier Pelletier"
    When the user opens the account for "Xavier Pelletier"
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    And the user chooses a CSV file with 5 rows to import
    Then the import preview shows "3 already imported"
    And the import button reads "Import 2 transactions"
    When the user confirms the import
    Then the available balance shows "$5.00"

  @Duplicates
  Scenario: A repeat purchase can be imported anyway
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Zack Morin"
    When the user opens the account for "Zack Morin"
    And the user chooses a CSV file with 1 rows to import
    And the user confirms the import
    And the user chooses a CSV file with 1 rows to import
    And the user chooses to import the duplicate anyway
    Then the import button reads "Import 1 transaction"
    When the user confirms the import
    Then the available balance shows "$2.00"

  @Smoke @ImportUndo
  Scenario: Undo an import
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Alma Fortin"
    When the user opens the account for "Alma Fortin"
    And the user deposits 200
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    Then the available balance shows "$203.00"
    And the transaction "Generated 1" is listed
    When the user undoes the import
    Then a confirmation toast "Import undone — 3 transactions removed" is shown
    And the available balance shows "$200.00"
    And the transaction "Generated 1" is no longer listed
    And the recent imports list is gone

  @ImportUndo
  Scenario: Cancelling an undo keeps the import
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Bruno Leclerc"
    When the user opens the account for "Bruno Leclerc"
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    And the user starts to undo the import but cancels
    Then the available balance shows "$3.00"
    And the recent imports list shows "3 transactions"
