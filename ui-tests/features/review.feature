@Bloom @Reviews
Feature: Monthly Review and Year Recap

  Background:
    Given the user is on the dashboard

  @Smoke
  Scenario: A month is reviewed step by step and then finished
    Given the user has last year's transactions and a "Groceries" budget of 200
    When the user opens the review of "2025-10"
    Then the review heading is "October 2025"
    And the review step shows "How October went"
    And the review step shows "You kept 75% of what came in."
    And the review total "Money in" is "$2,000.00"
    And the review total "Money out" is "$500.00"
    And the review total "Left over" is "$1,500.00"
    And the review step shows "25% more than September"
    When the user continues to the review step "Where it went"
    Then the review step shows "Dining was your biggest category"
    And the review step shows "70% of everything you spent in October."
    When the user continues to the review step "Budgets"
    Then the review step shows "You stayed within your budget."
    And the review step shows "$150.00 of $200.00"
    When the user continues to the review step "Wrap up"
    And the user finishes the review
    Then a confirmation toast "October review complete" is shown
    And the month is marked as reviewed with a "1-month review streak"
    When the user opens the review of "2025-10"
    Then the month is marked as reviewed with a "1-month review streak"

  Scenario: A budget's next month is planned from the review
    Given the user has last year's transactions and a "Dining" budget of 400
    When the user opens the review of "2025-10"
    And the user goes to the review step "Budgets"
    Then the review step shows "$50.00 unspent — turn on rollover to keep it"
    When the user turns on rollover in the review
    Then the review step shows "$50.00 rolls into November"
    When the user changes the "Dining" limit for "November" to "0"
    Then a confirmation toast "Enter a limit greater than zero" is shown
    When the user types "250" as the limit for "November"
    Then a confirmation toast "Dining set to $250.00 for November" is shown
    And the review offers to change "November: $250.00"

  Scenario: The rollover hint counts overspending in earlier months
    Given the user has last year's transactions and a "Groceries" budget of 200
    When the user opens the review of "2025-10"
    And the user goes to the review step "Budgets"
    Then the review step shows "$50.00 unspent — starts fresh in November"
    When the user turns on rollover in the review
    Then the review step shows "$150.00 overspend comes out of November"

  Scenario: A goal shows what was added this month
    Given a "SAVINGS" account exists for "Trip Owner"
    When the user opens the account for "Trip Owner"
    And the user deposits 500
    And the user visits the goals page
    And the user creates a goal named "Trip" with a target of 2000
    And the user opens the review of this month
    And the user goes to the review step "Goals"
    Then the review step shows "You put $500.00 toward your goals"
    And the review step shows "25% there · Added $500.00"

  Scenario: The review opens on last month and never goes past this month
    When the user opens the review without choosing a month
    Then the review shows last month
    When the user opens the review of "2099-01"
    Then the review shows last month
    When the user opens the review of this month
    Then there is no link to the next month

  Scenario: The months next to the one on screen are one click away
    When the user opens the review of "2025-01"
    Then the review step shows "Nothing recorded in January"
    When the user follows the review link "← December"
    Then the review heading is "December 2024"
    When the user follows the review link "January →"
    Then the review heading is "January 2025"

  @Smoke
  Scenario: The year recap shows the year's totals and highlights
    Given the user has last year's transactions and a "Groceries" budget of 200
    When the user opens the recap of 2025
    Then the review heading is "2025 in Bloom"
    And the review total "Money in" is "$5,000"
    And the review total "Money out" is "$900"
    And the review total "Saved" is "$4,100"
    And the recap highlights "Best month" as "September"
    And the recap highlights "Biggest spending month" as "October"
    And the recap highlights "Top category" as "Groceries"
    And the recap highlights "Most visited" as "Superstore"
    And the recap lists "October" with spending "500.00"
    When the user copies the recap
    Then a confirmation toast "Recap copied" is shown
    And the copied recap contains "Money out: $900"

  Scenario: A year without transactions has no recap
    When the user opens the recap of 2019
    Then the review step shows "Nothing recorded in 2019 yet"

  Scenario: A goal reached this year is not credited to last year
    Given the user has last year's transactions and a "Groceries" budget of 200
    When the user visits the goals page
    And the user creates a goal named "Trip" with a target of 100
    And the user opens the recap of 2025
    Then the review heading is "2025 in Bloom"
    And the recap has no highlight "Goal reached"
