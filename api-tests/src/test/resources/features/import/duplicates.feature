@Bloom @Import @Duplicates
Feature: CSV Import Duplicates

  @Smoke
  Scenario: Importing the same file twice does not double-count it
    Given a chequing account exists for "Wendy Chan"
    And 3 generated transactions have been imported
    When 3 generated transactions are imported
    Then the response status is 200
    And 0 transactions were imported and 3 were skipped as duplicates
    When the account is fetched by ID
    Then the account balance is 3.0

  Scenario: An overlapping file only adds the new transactions
    Given a chequing account exists for "Xavier Pelletier"
    And 3 generated transactions have been imported
    When 5 generated transactions are imported
    Then the response status is 200
    And 2 transactions were imported and 3 were skipped as duplicates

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

  Scenario: A transaction entered by hand is recognised in an import
    Given a chequing account exists for "Jade Wilson"
    And 20.00 is deposited into the account with description "Birthday gift"
    When today's deposit of 20.00 described as "birthday  GIFT" is checked for duplicates
    Then the response status is 200
    And only row 1 is flagged as a duplicate

  Scenario: Identical purchases in one file are all imported
    Given a chequing account exists for "Karim Nasser"
    When these transactions are imported:
      | date       | type       | amount | description |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
    Then the response status is 200
    And 2 transactions were imported and 0 were skipped as duplicates

  Scenario: Only as many repeats are skipped as the account already has
    Given a chequing account exists for "Lena Fischer"
    And these transactions have been imported:
      | date       | type       | amount | description |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
    When these transactions are imported:
      | date       | type       | amount | description |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
      | 2026-01-15 | withdrawal | 4.50   | Coffee      |
    Then the response status is 200
    And 1 transactions were imported and 1 were skipped as duplicates

  Scenario: A deleted transaction can be imported again
    Given a chequing account exists for "Marco Silva"
    And 2 generated transactions have been imported
    When the transaction "Generated 1" is deleted
    And 2 generated transactions are imported
    Then the response status is 200
    And 1 transactions were imported and 1 were skipped as duplicates

  @RiskManagement
  Scenario: Another user cannot check the account for duplicates
    Given a chequing account exists for "Nora Lind"
    When another user checks a transaction for duplicates
    Then the response status is 404
