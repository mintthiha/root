@Bloom @Transactions
Feature: Finding Transactions

  Background:
    Given a chequing account exists for "Rosa Lange"
    And these transactions have been imported:
      | date       | type       | amount  | description | merchant | category  |
      | 2026-01-05 | deposit    | 2000.00 | January pay |          | Salary    |
      | 2026-01-10 | withdrawal | 60.00   | Weekly shop | Metro    | Groceries |
      | 2026-02-03 | withdrawal | 25.00   | Cinema      |          |           |
      | 2026-02-10 | withdrawal | 90.00   | Big shop    | Metro    | Groceries |

  @Smoke
  Scenario Outline: The transactions page is filtered by <filter>
    When the transactions page is opened with "<filter>"
    Then the transactions page lists "<transactions>"

    Examples:
      | filter                          | transactions                               |
      | type=DEPOSIT                    | January pay                                |
      | category=Groceries              | Big shop, Weekly shop                      |
      | category=Uncategorized          | Cinema                                     |
      | search=METRO                    | Big shop, Weekly shop                      |
      | start=2026-02-01&end=2026-02-10 | Cinema                                     |
      | category=Groceries&search=big   | Big shop                                   |
      | sort=date_asc                   | January pay, Weekly shop, Cinema, Big shop |
      | sort=amount_desc                | January pay, Big shop, Weekly shop, Cinema |

  Scenario: The transactions page is read one page at a time
    When the transactions page is opened with "limit=3"
    Then the transactions page lists "Big shop, Cinema, Weekly shop"
    And the transactions page counts 4 transactions in all
    When the transactions page is opened with "limit=3&page=2"
    Then the transactions page lists "January pay"

  Scenario: The transactions page covers every account
    Given a second chequing account exists for "Sven Lange"
    And 1 generated transactions are imported into the second account
    When the transactions page is opened with "search=generated"
    Then the transactions page lists "Generated 1"
    When the account's history is opened with "search=generated"
    Then the history or search lists ""

  Scenario Outline: An account's history is filtered by <filter>
    When the account's history is opened with "<filter>"
    Then the history or search lists "<transactions>"

    Examples:
      | filter                          | transactions          |
      | type=DEPOSIT                    | January pay           |
      | category=Groceries              | Big shop, Weekly shop |
      | category=Uncategorized          | Cinema                |
      | search=METRO                    | Big shop, Weekly shop |
      | start=2026-02-01&end=2026-02-10 | Cinema                |

  @Smoke
  Scenario Outline: All accounts are searched for <text>
    When the user searches all accounts for "<text>"
    Then the history or search lists "<transactions>"

    Examples:
      | text   | transactions          |
      | WEEKLY | Weekly shop           |
      | metro  | Big shop, Weekly shop |
      | salary | January pay           |
      | yacht  |                       |

  @RiskManagement
  Scenario: Another user's transactions are never found
    Then another user finds no transactions

  @Validation
  Scenario Outline: The transactions page rejects <filter>
    When the transactions page is opened with "<filter>"
    Then the response status is 400
    And the error message is "<error>"

    Examples:
      | filter                    | error                                                             |
      | type=GIFT                 | type must be a valid transaction type                             |
      | sort=newest               | sort must be one of: date_desc, date_asc, amount_desc, amount_asc |
      | start=yesterday&end=today | start and end must be valid dates                                 |

  # Bloom bug: "%" and "_" in a search match any text instead of themselves.
  @Pending
  Scenario: A search for a percent sign only finds percent signs
    Given 5.00 is deposited into the account with description "50% refund"
    When the user searches all accounts for "%"
    Then the history or search lists "50% refund"
    When the transactions page is opened with "search=%"
    Then the transactions page lists "50% refund"
