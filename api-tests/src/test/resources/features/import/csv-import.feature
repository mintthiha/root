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

  Scenario: An import fills in net worth for the months it covers
    Given a chequing account exists for "Elise Bouchard"
    When these transactions are imported:
      | date       | type       | amount | description |
      | 2026-01-10 | deposit    | 100.00 | January pay |
      | 2026-02-10 | deposit    | 50.00  | February pay |
      | 2026-02-20 | withdrawal | 30.00  | Groceries   |
    Then the response status is 200
    And the net worth history shows:
      | month   | totalAssets | totalDebt | netWorth |
      | 2026-01 | 100         | 0         | 100      |
      | 2026-02 | 120         | 0         | 120      |

  Scenario: Charges imported to a credit card count as debt
    Given a "CREDIT" account is created for "Felix Arsenault"
    When these transactions are imported:
      | date       | type       | amount | description |
      | 2026-01-10 | deposit    | 80.00  | Charge      |
      | 2026-01-12 | withdrawal | 30.00  | Payment     |
    Then the response status is 200
    And the net worth history shows:
      | month   | totalAssets | totalDebt | netWorth |
      | 2026-01 | 0           | 50        | -50      |

  @Activity
  Scenario: An import is logged once, not once for each transaction
    Given a chequing account exists for "Gina Morel"
    When 3 generated transactions are imported
    Then the activity log "group=TRANSACTION" shows:
      | TRANSACTION_IMPORTED | Imported 3 transactions to "Gina Morel" |

  # Bloom bug: February 31 is saved as March 3, a tiny amount as $0, and a huge amount fails with a 500.
  @Pending @Validation
  Scenario Outline: A row with <problem> is rejected
    Given a chequing account exists for "Hana Osman"
    When these transactions are imported:
      | date   | type    | amount   | description |
      | <date> | deposit | <amount> | Bad row     |
    Then the response status is 400
    When the transaction history is fetched
    Then there are 0 transactions

    Examples:
      | problem                       | date       | amount              |
      | a date that does not exist    | 2026-02-31 | 10.00               |
      | less than a cent              | 2026-01-15 | 0.001               |
      | an amount too large to store  | 2026-01-15 | 1000000000000000.00 |

  # Bloom bug: importing again overwrites a past month's net worth without its manual entries.
  @Pending @ManualEntries
  Scenario: Importing again keeps manual entries in past net worth
    Given a chequing account exists for "Ivan Petrov"
    And a manual entry is added with amount 5000.00 and date "2026-01-01"
    And these transactions have been imported:
      | date       | type    | amount | description |
      | 2026-01-10 | deposit | 100.00 | First file  |
    And a net worth snapshot is taken
    When these transactions are imported:
      | date       | type    | amount | description |
      | 2026-01-11 | deposit | 1.00   | Second file |
    And a net worth snapshot is taken
    Then the net worth of "2026-01" is 5101.0
