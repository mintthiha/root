@Bloom @Reviews
Feature: Monthly Review and Year Recap

  @Smoke
  Scenario: The review adds up a month and compares it with the month before
    Given a chequing account exists for "Review Owner"
    And these transactions are recorded:
      | type       | amount  | category  | merchant   | date                 |
      | deposit    | 3000.00 | Salary    | Employer   | 2025-09-01T16:00:00Z |
      | withdrawal | 400.00  | Groceries | Superstore | 2025-09-10T16:00:00Z |
      | deposit    | 2000.00 | Salary    | Employer   | 2025-10-01T16:00:00Z |
      | withdrawal | 100.00  | Groceries | Superstore | 2025-10-05T16:00:00Z |
      | withdrawal | 300.00  | Dining    | Bistro     | 2025-10-20T16:00:00Z |
      | withdrawal | 100.00  | Dining    | Bistro     | 2025-10-21T16:00:00Z |
    When the review of "2025-10" is opened
    Then the response status is 200
    And the review shows:
      | cashFlow.income                   | 2000.0  |
      | cashFlow.spending                 | 500.0   |
      | cashFlow.netCashFlow              | 1500.0  |
      | cashFlow.savingsRate              | 0.75    |
      | cashFlow.transactionCount         | 4       |
      | cashFlow.previousIncome           | 3000.0  |
      | cashFlow.previousSpending         | 400.0   |
      | cashFlow.spendingChangePercent    | 0.25    |
      | topCategories[0].category         | Dining  |
      | topCategories[0].spending         | 400.0   |
      | topCategories[0].shareOfSpending  | 0.8     |
      | topCategories[1].category         | Groceries |
      | topCategories[1].previousSpending | 400.0   |
      | topCategories[1].changePercent    | -0.75   |
      | biggestExpense.label              | Bistro  |
      | biggestExpense.amount             | 300.0   |

  Scenario: Each part of a split purchase counts in its own category
    Given a chequing account exists for "Review Split Owner"
    And these transactions are recorded:
      | type       | amount | category | merchant   | date                 |
      | deposit    | 500.00 | Salary   | Employer   | 2025-10-01T16:00:00Z |
      | withdrawal | 120.00 | Shopping | Superstore | 2025-10-05T16:00:00Z |
    And the withdrawal is split into:
      | Groceries | 90.00 |
      | Shopping  | 30.00 |
    When the review of "2025-10" is opened
    Then the review shows:
      | cashFlow.spending         | 120.0     |
      | cashFlow.transactionCount | 2         |
      | topCategories[0].category | Groceries |
      | topCategories[0].spending | 90.0      |
      | topCategories[1].category | Shopping  |
      | topCategories[1].spending | 30.0      |

  Scenario: A late evening purchase counts in the user's own month
    Given a chequing account exists for "Review Evening Owner"
    And these transactions are recorded:
      | type       | amount | category | merchant | date                 |
      | deposit    | 500.00 | Salary   | Employer | 2025-10-01T16:00:00Z |
      | withdrawal | 350.00 | Dining   | Bistro   | 2025-11-01T02:00:00Z |
    When the review of "2025-10" is opened from "America/Toronto"
    Then the review shows:
      | cashFlow.spending | 350.0 |
    When the review of "2025-10" is opened from "UTC"
    Then the review shows:
      | cashFlow.spending | 0 |

  # Known Bloom bug: budgets use UTC months, so one review counts a late evening purchase as October
  # spending but leaves it out of October's budget. Remove @Pending once it is fixed.
  @Pending
  Scenario: A late evening purchase also counts in that month's budget
    Given a chequing account exists for "Review Evening Budget Owner"
    And there is a budget for "Dining"
    And these transactions are recorded:
      | type       | amount | category | merchant | date                 |
      | deposit    | 500.00 | Salary   | Employer | 2025-10-01T16:00:00Z |
      | withdrawal | 350.00 | Dining   | Bistro   | 2025-11-01T02:00:00Z |
    When the review of "2025-10" is opened from "America/Toronto"
    Then the review shows:
      | cashFlow.spending       | 350.0 |
      | budgets[0].spent        | 350.0 |
      | budgetResults.overCount | 1     |

  Scenario: Paying off a credit card is not counted as spending again
    Given a chequing account exists for "Review Card Owner"
    And the account has been funded with 500.00
    And the user has charged 80.00 to a credit card and paid it off
    When the review of this month is opened
    Then the review shows:
      | cashFlow.income           | 500.0 |
      | cashFlow.spending         | 80.0  |
      | cashFlow.transactionCount | 2     |

  Scenario: A deleted transaction is left out
    Given a chequing account exists for "Review Delete Owner"
    And these transactions are recorded:
      | type       | amount | category | merchant | date                 |
      | deposit    | 500.00 | Salary   | Employer | 2025-10-01T16:00:00Z |
      | withdrawal | 350.00 | Dining   | Bistro   | 2025-10-02T16:00:00Z |
    When the withdrawal is deleted
    And the review of "2025-10" is opened
    Then the review shows:
      | cashFlow.spending         | 0 |
      | cashFlow.transactionCount | 1 |

  Scenario: Budgets show how they did, and a new limit changes the next month only
    Given a chequing account exists for "Review Budget Owner"
    And there is a budget for "Groceries"
    And these transactions are recorded:
      | type       | amount  | category  | merchant   | date                 |
      | deposit    | 1000.00 | Salary    | Employer   | 2025-10-01T16:00:00Z |
      | withdrawal | 350.00  | Groceries | Superstore | 2025-10-05T16:00:00Z |
    When the "Groceries" limit for "2025-11" is set to 450.00
    Then the response status is 200
    When the review of "2025-10" is opened
    Then the review shows:
      | budgetResults.overCount   | 1     |
      | budgets[0].limit          | 300.0 |
      | budgets[0].spent          | 350.0 |
      | budgets[0].remaining      | -50.0 |
      | budgets[0].nextMonthLimit | 450.0 |
    When the review of "2025-11" is opened
    Then the review shows:
      | budgets[0].limit          | 450.0 |
      | budgets[0].nextMonthLimit | 300.0 |

  Scenario: The review says what turning on rollover would really carry
    Given a chequing account exists for "Review Rollover Owner"
    And there is a budget for "Groceries"
    And these transactions are recorded:
      | type       | amount  | category  | merchant   | date                 |
      | deposit    | 1000.00 | Salary    | Employer   | 2025-09-01T16:00:00Z |
      | withdrawal | 400.00  | Groceries | Superstore | 2025-09-05T16:00:00Z |
      | withdrawal | 250.00  | Groceries | Superstore | 2025-10-05T16:00:00Z |
    When the review of "2025-10" is opened
    Then the review shows:
      | budgets[0].rolloverEnabled      | false |
      | budgets[0].remaining            | 50.0  |
      | budgets[0].carryOutWithRollover | -50.0 |

  Scenario: A goal shows what was added this month
    Given a chequing account exists for "Review Goal Owner"
    And the account has been funded with 500.00
    And a savings goal named "Trip" exists for the account with target amount 400.00
    When the review of this month is opened
    Then the review shows:
      | goals[0].name                | Trip  |
      | goals[0].contributed         | 500.0 |
      | goals[0].wasReachedThisMonth | true  |

  @Smoke
  Scenario: Finishing reviews builds a streak, and finishing one twice changes nothing
    When the review of "2025-09" is finished
    Then the response status is 201
    And the review shows:
      | reviewStreak | 1 |
    When the review of "2025-10" is finished
    And the review of "2025-10" is finished
    Then the review shows:
      | reviewStreak | 2 |
    When the review of "2025-12" is finished
    Then the review shows:
      | reviewStreak | 1 |

  @Validation
  Scenario: A month that has not happened yet cannot be finished
    When the review of "2099-01" is finished
    Then the response status is 400
    And the error message is "You can't review a month that hasn't happened yet"

  @RiskManagement
  Scenario: A review never includes another user's money
    Given a chequing account exists for "Review Private Owner"
    And these transactions are recorded:
      | type    | amount | category | merchant | date                 |
      | deposit | 500.00 | Salary   | Employer | 2025-10-01T16:00:00Z |
    When another user opens the review of "2025-10"
    Then the review shows:
      | cashFlow.income | 0     |
      | hasActivity     | false |

  @Smoke
  Scenario: The year recap adds up the year and picks its highlights
    Given a chequing account exists for "Recap Owner"
    And these transactions are recorded:
      | type       | amount  | category  | merchant   | date                 |
      | deposit    | 9999.00 | Salary    | Employer   | 2024-12-31T16:00:00Z |
      | deposit    | 2000.00 | Salary    | Employer   | 2025-03-01T16:00:00Z |
      | withdrawal | 100.00  | Groceries | Superstore | 2025-03-05T16:00:00Z |
      | withdrawal | 100.00  | Groceries | Superstore | 2025-06-05T16:00:00Z |
      | withdrawal | 600.00  | Travel    | Airline    | 2025-06-06T16:00:00Z |
      | withdrawal | 500.00  | Travel    | Airline    | 2026-01-01T16:00:00Z |
    And the review of "2025-03" is finished
    When the recap of 2025 is opened
    Then the response status is 200
    And the review shows:
      | isYearComplete                | true       |
      | totals.income                 | 2000.0     |
      | totals.spending               | 800.0      |
      | totals.netSaved               | 1200.0     |
      | totals.savingsRate            | 0.6        |
      | totals.transactionCount       | 4          |
      | months.size()                 | 12         |
      | months[5].spending            | 700.0      |
      | bestSavingMonth.month         | 2025-03    |
      | highestSpendingMonth.month    | 2025-06    |
      | topCategories[0].category     | Travel     |
      | topMerchant.label             | Superstore |
      | topMerchant.visitCount        | 2          |
      | biggestExpense.label          | Airline    |
      | biggestExpense.amount         | 600.0      |
      | reviewsCompleted              | 1          |

  Scenario: A goal is credited to the year it was reached in, and to no other
    Given a chequing account exists for "Recap Goal Owner"
    And the account has been funded with 500.00
    And a savings goal named "Trip" exists for the account with target amount 400.00
    When the recap of 2025 is opened
    Then the review shows:
      | goalsReached.size() | 0 |
    When the recap of this year is opened
    Then the review shows:
      | goalsReached.size() | 1    |
      | goalsReached[0]     | Trip |

  @Validation
  Scenario Outline: A request for <what> is rejected
    When the review path "<path>" is opened
    Then the response status is 400
    And the error message is "<message>"

    Examples:
      | what              | path                                  | message                              |
      | a month 13        | monthly?month=2025-13&timeZone=UTC    | month must be in YYYY-MM format      |
      | no time zone      | monthly?month=2025-10                 | timeZone is required                 |
      | a made-up zone    | monthly?month=2025-10&timeZone=Mars   | timeZone must be a valid IANA time zone |
      | a two-digit year  | year?year=25&timeZone=UTC             | year must be a four-digit year       |
      | the year 1999     | year?year=1999&timeZone=UTC           | year must be a four-digit year       |

  @Validation
  Scenario: A month in the year 0 is rejected
    When the review path "monthly?month=0000-01&timeZone=UTC" is opened
    Then the response status is 400
    And the error message is "month must be between 2000-01 and 2100-12"
    When the review of "0000-01" is finished
    Then the response status is 400
