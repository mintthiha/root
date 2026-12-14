@UI @UserData
Feature: Data Export and Account Deletion

  @Smoke @Export
  Scenario: Download everything as JSON
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Nora Bergeron"
    And the user opens the account for "Nora Bergeron"
    And the user deposits 500 with category "Salary"
    And the user withdraws 120 with category "Groceries"
    When the user visits the profile page
    And the user downloads their data as "Everything (JSON)"
    Then a confirmation toast "Data exported" is shown
    And the downloaded file is named like "bloom-my-data-<date>.json"
    And the downloaded JSON has the account "Nora Bergeron" with a balance of 380
    And the downloaded JSON has a "DEPOSIT" of 500 and a "WITHDRAWAL" of 120

  @Smoke @Export @Import
  Scenario: Transactions downloaded as CSV can be imported into another account
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Old Account"
    And a "CHEQUING" account exists for "New Account"
    And the user opens the account for "Old Account"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-15,deposit,1500.00,"Salary, January",,Salary
      2026-01-18,withdrawal,85.50,"The ""big"" shop",Loblaws,Groceries
      """
    And the user confirms the import
    When the user visits the profile page
    And the user downloads their data as "Transactions CSV"
    Then the downloaded file is named like "bloom-transactions-<date>.csv"
    When the user opens the account for "New Account"
    And the user chooses the downloaded file to import
    Then the import preview shows "Salary, January"
    And the import preview shows 'The "big" shop'
    And the import button reads "Import 2 transactions"
    When the user confirms the import
    Then the available balance shows "$1,414.50"

  @AccountDeletion
  Scenario: Cancelling keeps the account
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Keep Me"
    When the user visits the profile page
    And the user starts to delete their Bloom account but cancels
    And the user opens the account for "Keep Me"
    Then the available balance shows "$0.00"

  @Smoke @AccountDeletion @Unauthenticated
  Scenario: Deleting the account signs the user out for good
    Given a visitor has already registered
    And the visitor is on the login page
    When the visitor signs in and asks to be remembered
    And the user completes onboarding with first name "Gone"
    And the user visits the profile page
    And the user deletes their Bloom account
    Then the user is redirected to the login page
    And the remembered user is not offered
    When the visitor tries to sign in with their old email and password
    Then the login error "Invalid email or password. Please try again." is visible
    When the user visits the home page
    Then the user is redirected to the login page
