@UI @Accounts @AccountsList
Feature: Accounts List

  Background:
    Given the user is on the dashboard
    And these accounts exist:
      | type     | name        | balance |
      | CHEQUING | Quentin Day | 500     |
      | SAVINGS  | Rosa Day    | 1200    |
      | CHEQUING | Anton Day   | 100     |
      | CREDIT   | Simon Day   | 300     |

  @Smoke
  Scenario: Accounts are filtered by type and name
    When the user visits the accounts page
    Then the listed accounts are "Anton Day, Rosa Day, Quentin Day, Simon Day"
    And the total of the listed accounts is "$1,500.00"
    When the user filters the accounts by "Chequing"
    Then the listed accounts are "Anton Day, Quentin Day"
    And the total of the listed accounts is "$600.00"
    When the user filters the accounts by "Credit"
    Then the listed accounts are "Anton Day, Quentin Day, Simon Day"
    And the total of the listed accounts is "$300.00"
    When the user filters the accounts by "All"
    And the user searches the accounts for "rosa"
    Then the listed accounts are "Rosa Day"

  Scenario Outline: Accounts are sorted by <sort>
    When the user visits the accounts page
    And the user sorts the accounts by "<sort>"
    Then the listed accounts are "<accounts>"

    Examples:
      | sort    | accounts                                    |
      | Balance | Rosa Day, Quentin Day, Anton Day, Simon Day |
      | Name    | Anton Day, Quentin Day, Rosa Day, Simon Day |

  Scenario: A hidden account stays hidden and leaves the total
    When the user visits the accounts page
    And the user hides the account "Rosa Day"
    Then the listed accounts are "Anton Day, Quentin Day, Simon Day"
    And the total of the listed accounts is "$300.00"
    When the user reloads the page
    Then the listed accounts are "Anton Day, Quentin Day, Simon Day"
    When the user shows the 1 hidden account
    And the user unhides the account "Rosa Day"
    And the user reloads the page
    Then the listed accounts are "Anton Day, Rosa Day, Quentin Day, Simon Day"

  @Smoke
  Scenario: The dashboard shows the pinned accounts
    When the user is on the dashboard
    Then the dashboard balances are "Rosa Day, Quentin Day, Anton Day"
    When the user visits the accounts page
    And the user pins the account "Simon Day"
    And the user pins the account "Anton Day"
    And the user is on the dashboard
    Then the dashboard balances are "Anton Day, Simon Day"

  Scenario: The user's own order is kept
    When the user visits the accounts page
    And the user drags the account "Quentin Day" onto "Anton Day"
    Then the listed accounts are "Quentin Day, Anton Day, Rosa Day, Simon Day"
    When the user reloads the page
    Then the listed accounts are "Quentin Day, Anton Day, Rosa Day, Simon Day"

  Scenario: The balance map sizes accounts by balance and opens them
    When the user visits the accounts page
    Then the balance map shows "Rosa Day" about 4 times as large as "Simon Day"
    When the user filters the accounts by "Savings"
    Then the balance map only shows "Rosa Day · $1,200.00"
    When the user opens "Rosa Day" from the balance map
    Then the account page of "Rosa Day" is open
