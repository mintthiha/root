@UI @Transactions
Feature: Searching and Exporting Transactions

  @Smoke
  Scenario: A search in the header finds a transaction and opens its account
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Gus Hale"
    And a "SAVINGS" account exists for "Hana Hale"
    And the account of "Gus Hale" has these transactions:
      | date       | type    | amount | description  | merchant | category |
      | 2026-01-10 | deposit | 20.00  | Refund       | Metro    | Gift     |
    And the account of "Hana Hale" has these transactions:
      | date       | type    | amount | description  | merchant | category |
      | 2026-01-12 | deposit | 35.00  | Metro refund |          | Gift     |
      | 2026-01-14 | deposit | 50.00  | Birthday     |          | Gift     |
    When the user searches all transactions for "metro"
    Then the search results are:
      | Metro refund |
      | Metro        |
    When the user opens the search result "Hana Hale"
    Then the account page of "Hana Hale" is open

  Scenario: A search that finds nothing says so
    Given the user is on the dashboard
    When the user searches all transactions for "yacht"
    Then the search finds nothing for "yacht"

  @Smoke
  Scenario: The transactions page exports what its filters show
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Ilse Frank"
    And the account of "Ilse Frank" has these transactions:
      | date       | type       | amount | description   | merchant | category  |
      | 2026-01-10 | deposit    | 100.00 | January pay   |          | Salary    |
      | 2026-01-12 | withdrawal | 12.50  | Milk, "fresh" | Metro    | Groceries |
    When the user visits the transactions explorer
    And the user filters the transactions explorer by type "WITHDRAWAL"
    Then the transactions table shows 1 rows
    When the user exports the listed transactions
    Then the downloaded file is named like "bloom-transactions-<date>.csv"
    And the downloaded CSV is:
      """
      date,type,amount,account,description,merchant,category
      2026-01-12,withdrawal,12.50,Ilse Frank,"Milk, ""fresh""",Metro,Groceries
      """

  @Import
  Scenario: An account's exported history is recognised when it is imported again
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Juno Beck"
    When the user opens the account for "Juno Beck"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-10,deposit,100.00,January pay,,Salary
      2026-01-12,withdrawal,12.50,"Milk, ""fresh""",Metro,Groceries
      """
    And the user confirms the import
    And the user exports the listed transactions
    Then the downloaded CSV has 2 transactions
    When the user chooses the downloaded file to import
    Then there is nothing to import

  # Bloom bug: the export stops at 100 transactions without saying so.
  @Pending
  Scenario: The transactions page exports more than 100 transactions
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Kai Stern"
    And the account of "Kai Stern" has 120 transactions
    When the user visits the transactions explorer
    And the user exports the listed transactions
    Then the downloaded CSV has 120 transactions
