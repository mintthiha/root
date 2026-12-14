@UI @Auth @Registration @Unauthenticated
Feature: Email Registration

  @Smoke
  Scenario: New visitor registers, creates a profile, and reaches the dashboard
    Given the visitor is on the login page
    When the visitor follows the link to create an account
    And the visitor registers with a new email
    Then the onboarding screen is visible
    And the onboarding email is the registered email
    When the user completes onboarding with first name "Priya"
    Then the dashboard greeting says "Good morning, Priya."

  @Validation
  Scenario: Passwords that do not match are rejected
    Given the visitor is on the registration page
    When the visitor submits a registration with password "correct-horse-1" and confirmation "different-pass-2"
    Then the registration error "Passwords do not match" is visible
    And the visitor is still on the registration page

  @Validation
  Scenario: A password shorter than 8 characters is not submitted
    Given the visitor is on the registration page
    When the visitor submits a registration with password "short-1" and confirmation "short-1"
    Then the password is flagged as too short
    And the visitor is still on the registration page

  @Validation
  Scenario: An email that is already registered is rejected
    Given a visitor has already registered
    And the visitor is on the registration page
    When the visitor registers again with the same email
    Then the registration error "An account with this email already exists" is visible
    And the visitor is still on the registration page
