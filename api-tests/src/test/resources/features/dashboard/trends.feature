@Bloom @Dashboard
Feature: Six-Month Trends

  @Smoke
  Scenario: Trends cover this month and the five before it
    Given a chequing account exists for "Yusuf Demir"
    And the account had these transactions in past months:
      | months ago | type       | amount |
      | 6          | deposit    | 900.00 |
      | 5          | deposit    | 500.00 |
      | 5          | withdrawal | 120.00 |
      | 1          | withdrawal | 75.00  |
      | 0          | deposit    | 300.00 |
    Then the monthly trends show:
      | months ago | income | spending | net |
      | 5          | 500    | 120      | 380 |
      | 1          | 0      | 75       | -75 |
      | 0          | 300    | 0        | 300 |

  Scenario: Credit card charges count as spending, and payments do not count as income
    Given a "CREDIT" account is created for "Zoe Kent"
    And the account had these transactions in past months:
      | months ago | type       | amount |
      | 1          | deposit    | 80.00  |
      | 1          | withdrawal | 30.00  |
    Then the monthly trends show:
      | months ago | income | spending | net |
      | 1          | 0      | 80       | -80 |
