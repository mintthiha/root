@Bloom @Import
Feature: CSV Import

  @Smoke
  Scenario: Importing transactions updates the balance and history
    Given a chequing account exists for "Nadia Tremblay"
    When these transactions are imported:
      | date       | type       | amount  | description      | merchant | category  |
      | 2026-01-15 | deposit    | 1500.00 | January salary   |          | Salary    |
      | 2026-01-18 | withdrawal | 85.50   | Weekly groceries | Loblaws  | Groceries |
    Then the response status is 200
    And 2 transactions were imported and 0 were skipped as duplicates
    When the account is fetched by ID
    Then the account balance is 1414.5
    When the transaction history is fetched
    Then there are 2 transactions
    And the history includes a "WITHDRAWAL" of 85.5 described as "Weekly groceries" in category "Groceries" dated "2026-01-18"

  Scenario: Balances follow transaction dates, not the order of the file
    Given a chequing account exists for "Omar Haddad"
    When these transactions are imported:
      | date       | type       | amount | description |
      | 2026-02-10 | withdrawal | 40.00  | Later       |
      | 2026-02-01 | deposit    | 100.00 | Earlier     |
    Then the response status is 200
    When the transaction history is fetched
    Then the balance after "Earlier" is 100.0
    And the balance after "Later" is 60.0

  Scenario: Imported history may take an account below zero
    Given a chequing account exists for "Paula Simard"
    When these transactions are imported:
      | date       | type       | amount | description |
      | 2026-02-01 | withdrawal | 25.00  | Bank fee    |
    Then the response status is 200
    When the account is fetched by ID
    Then the account balance is -25.0

  @Validation
  Scenario Outline: A file with a bad row is rejected and nothing is saved
    Given a chequing account exists for "Quentin Roy"
    When these transactions are imported:
      | date       | type    | amount   | description |
      | 2026-01-15 | deposit | 100.00   | Good row    |
      | <date>     | <type>  | <amount> | Bad row     |
    Then the response status is 400
    And the error message is "<message>"
    When the transaction history is fetched
    Then there are 0 transactions

    Examples:
      | date       | type     | amount | message                                          |
      | 2026-01-16 | transfer | 10.00  | Row 2: type must be \"deposit\" or \"withdrawal\" |
      | 2026-01-16 | deposit  | 0      | Row 2: amount must be a positive number          |
      | 2026-01-16 | deposit  | -5.00  | Row 2: amount must be a positive number          |
      | 2026-01-16 | deposit  | ten    | Row 2: amount must be a positive number          |
      | not-a-date | deposit  | 10.00  | Row 2: date must be a valid date                 |

  @Validation
  Scenario: An import with no rows is rejected
    Given a chequing account exists for "Rosa Blais"
    When 0 generated transactions are imported
    Then the response status is 400
    And the error message is "rows must not be empty"

  @Validation
  Scenario: An import of 500 rows is accepted
    Given a chequing account exists for "Samir Gill"
    When 500 generated transactions are imported
    Then the response status is 200
    And 500 transactions were imported and 0 were skipped as duplicates
    When the account is fetched by ID
    Then the account balance is 500.0

  @Validation
  Scenario: An import of more than 500 rows is rejected
    Given a chequing account exists for "Tessa Cote"
    When 501 generated transactions are imported
    Then the response status is 400
    And the error message is "Cannot import more than 500 rows at once"

  @RiskManagement
  Scenario: A frozen account rejects imports
    Given a frozen chequing account exists for "Uma Patel"
    When 1 generated transactions are imported
    Then the response status is 403
    And the error message is "Account is frozen"

  @RiskManagement
  Scenario: Another user cannot import into the account
    Given a chequing account exists for "Victor Lam"
    When another user imports a transaction into the account
    Then the response status is 404
    When the transaction history is fetched
    Then there are 0 transactions

  @Smoke @Duplicates
  Scenario: Importing the same file twice does not double-count it
    Given a chequing account exists for "Wendy Chan"
    And 3 generated transactions have been imported
    When 3 generated transactions are imported
    Then the response status is 200
    And 0 transactions were imported and 3 were skipped as duplicates
    When the account is fetched by ID
    Then the account balance is 3.0

  @Duplicates
  Scenario: An overlapping file only adds the new transactions
    Given a chequing account exists for "Xavier Pelletier"
    And 3 generated transactions have been imported
    When 5 generated transactions are imported
    Then the response status is 200
    And 2 transactions were imported and 3 were skipped as duplicates

  @Duplicates
  Scenario: The duplicate check flags only rows that are already on the account
    Given a chequing account exists for "Yara Nguyen"
    And these transactions have been imported:
      | date       | type       | amount | description |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
    When these transactions are checked for duplicates:
      | date       | type       | amount | description |
      | 2026-01-15 | deposit    | 4.50   | Coffee      |
      | 2026-01-15 | withdrawal | 4.50   | COFFEE      |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
      | 2026-01-16 | withdrawal | 4.50   | Coffee      |
    Then the response status is 200
    And only row 2 is flagged as a duplicate
    When the transaction history is fetched
    Then there are 1 transactions

  @Duplicates
  Scenario: A repeat purchase can be imported on purpose
    Given a chequing account exists for "Zack Morin"
    And these transactions have been imported:
      | date       | type       | amount | description |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
    When these transactions are imported:
      | date       | type       | amount | description | allowDuplicate |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      | true           |
    Then the response status is 200
    And 1 transactions were imported and 0 were skipped as duplicates
    When the account is fetched by ID
    Then the account balance is -9.0

  @Smoke @ImportUndo
  Scenario: Undoing an import removes only that import
    Given a chequing account exists for "Alma Fortin"
    And the account has been funded with 200.00
    And 3 generated transactions have been imported
    When the recent imports are fetched
    Then the only recent import has 3 transactions
    When the last import is undone
    Then the response status is 200
    And 3 transactions were removed
    When the account is fetched by ID
    Then the account balance is 200.0
    When the transaction history is fetched
    Then there are 1 transactions
    When the recent imports are fetched
    Then there are no recent imports

  @ImportUndo
  Scenario: An undone import can be imported again
    Given a chequing account exists for "Bruno Leclerc"
    And 3 generated transactions have been imported
    When the last import is undone
    And 3 generated transactions are imported
    Then the response status is 200
    And 3 transactions were imported and 0 were skipped as duplicates

  @ImportUndo
  Scenario: An import cannot be undone twice
    Given a chequing account exists for "Carla Diaz"
    And 1 generated transactions have been imported
    When the last import is undone
    And the last import is undone
    Then the response status is 404
    And the error message is "Import not found"

  @ImportUndo @RiskManagement
  Scenario: Another user cannot undo the import
    Given a chequing account exists for "Derek Poirier"
    And 1 generated transactions have been imported
    When another user undoes the last import
    Then the response status is 404
    When the account is fetched by ID
    Then the account balance is 1.0
