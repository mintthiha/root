package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.java.en.Given;
import io.cucumber.java.en.Then;
import io.cucumber.java.en.When;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.time.Duration;
import java.time.Instant;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.allOf;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.greaterThanOrEqualTo;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.lessThanOrEqualTo;
import static org.hamcrest.Matchers.not;
import static org.hamcrest.Matchers.notNullValue;
import static org.hamcrest.Matchers.nullValue;

public class CredentialsAuthSteps {

    private final ScenarioContext ctx;

    // Bloom limits registrations and demos per visitor address. A fresh address per scenario keeps
    // scenarios, and repeated runs of the suite, from using up each other's allowance.
    private final String visitorAddress = randomAddress();

    public CredentialsAuthSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @When("a visitor registers with a new email and password {string}")
    public void aVisitorRegistersWithANewEmailAndPassword(String password) {
        String email = uniqueEmail();
        Response response = post("/register", credentials(email, password));
        ctx.setLastResponse(response);
        if (response.statusCode() == 201) {
            rememberRegisteredUser(response, email);
        }
    }

    @Given("a registered user with password {string}")
    public void aRegisteredUserWithPassword(String password) {
        String email = uniqueEmail();
        Response response = post("/register", credentials(email, password));
        assertThat(response.statusCode(), is(201));
        rememberRegisteredUser(response, email);
    }

    @When("a visitor registers with the same email and password {string}")
    public void aVisitorRegistersWithTheSameEmailAndPassword(String password) {
        ctx.setLastResponse(post("/register", credentials(ctx.getString("registeredEmail"), password)));
    }

    @When("a visitor registers without an email")
    public void aVisitorRegistersWithoutAnEmail() {
        ctx.setLastResponse(post("/register", Map.of("password", "correct-horse-1")));
    }

    @When("a visitor registers with the email {string}")
    public void aVisitorRegistersWithTheEmail(String email) {
        ctx.setLastResponse(post("/register", credentials(email, "correct-horse-1")));
    }

    @When("a visitor registers without a password")
    public void aVisitorRegistersWithoutAPassword() {
        ctx.setLastResponse(post("/register", Map.of("email", uniqueEmail())));
    }

    /**
     * Uses rejected registrations, which count towards the limit too, so no accounts are created.
     */
    @Given("a visitor has used up their {int} registration attempts")
    public void aVisitorHasUsedUpTheirRegistrationAttempts(int attempts) {
        for (int attempt = 0; attempt < attempts; attempt++) {
            Response response = post("/register", credentials(uniqueEmail(), "short"));
            assertThat(response.statusCode(), is(400));
        }
    }

    @When("the registered user signs in with password {string}")
    public void theRegisteredUserSignsInWithPassword(String password) {
        ctx.setLastResponse(post("/verify", credentials(ctx.getString("registeredEmail"), password)));
    }

    @When("the registered user signs in with their email in upper case and password {string}")
    public void theRegisteredUserSignsInWithTheirEmailInUpperCase(String password) {
        String upperCaseEmail = ctx.getString("registeredEmail").toUpperCase(Locale.ROOT);
        ctx.setLastResponse(post("/verify", credentials(upperCaseEmail, password)));
    }

    @When("the registered user signs in {int} times with password {string}")
    public void theRegisteredUserSignsInRepeatedly(int attempts, String password) {
        for (int attempt = 0; attempt < attempts; attempt++) {
            theRegisteredUserSignsInWithPassword(password);
        }
    }

    @When("someone signs in with an email that was never registered")
    public void someoneSignsInWithAnEmailThatWasNeverRegistered() {
        ctx.setLastResponse(post("/verify", credentials(uniqueEmail(), "correct-horse-1")));
    }

    @When("the registered user signs in without the internal secret")
    public void theRegisteredUserSignsInWithoutTheInternalSecret() {
        Response response = RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .body(credentials(ctx.getString("registeredEmail"), "correct-horse-1"))
            .when()
                .post(ApiConfig.CREDENTIALS_AUTH_PATH + "/verify")
            .then()
                .extract().response();
        ctx.setLastResponse(response);
    }

    @When("a saved sign-in is requested with password {string}")
    public void aSavedSignInIsRequestedWithPassword(String password) {
        Response response = post("/remember/issue", credentials(ctx.getString("registeredEmail"), password));
        ctx.setLastResponse(response);
        if (response.statusCode() == 200) {
            ctx.set("savedSignInToken", response.jsonPath().getString("token"));
        }
    }

    @When("the saved sign-in is used")
    public void theSavedSignInIsUsed() {
        ctx.setLastResponse(post("/remember/verify", Map.of("token", ctx.getString("savedSignInToken"))));
    }

    @When("an unknown saved sign-in is used")
    public void anUnknownSavedSignInIsUsed() {
        ctx.setLastResponse(post("/remember/verify", Map.of("token", "unknown-" + UUID.randomUUID())));
    }

    @When("the saved sign-in is revoked")
    public void theSavedSignInIsRevoked() {
        Response response = RestAssured
            .given(baseRequest())
                .body(Map.of("token", ctx.getString("savedSignInToken")))
            .when()
                .delete(ApiConfig.CREDENTIALS_AUTH_PATH + "/remember")
            .then()
                .extract().response();
        ctx.setLastResponse(response);
    }

    @When("a visitor starts a demo")
    public void aVisitorStartsADemo() {
        Response response = post("/demo", Map.of());
        ctx.setLastResponse(response);
        if (response.statusCode() == 201) {
            ctx.set("savedSignInToken", response.jsonPath().getString("token"));
        }
    }

    @Then("the response identifies the registered user")
    public void theResponseIdentifiesTheRegisteredUser() {
        assertThat(ctx.getLastResponse().jsonPath().getString("id"), is(ctx.getString("registeredUserId")));
        assertThat(ctx.getLastResponse().jsonPath().getString("email"), is(ctx.getString("registeredEmail")));
    }

    @Then("the response does not contain a password")
    public void theResponseDoesNotContainAPassword() {
        assertThat(ctx.getLastResponse().asString().toLowerCase(Locale.ROOT), not(containsString("password")));
    }

    @Then("the response does not contain a token")
    public void theResponseDoesNotContainAToken() {
        assertThat(ctx.getLastResponse().jsonPath().getString("token"), is(nullValue()));
    }

    @Then("the saved sign-in lasts about 30 days")
    public void theSavedSignInLastsAbout30Days() {
        Instant expiresAt = Instant.parse(ctx.getLastResponse().jsonPath().getString("expiresAt"));
        long hoursLeft = Duration.between(Instant.now(), expiresAt).toHours();
        assertThat(hoursLeft, allOf(greaterThanOrEqualTo(29L * 24), lessThanOrEqualTo(31L * 24)));
    }

    @Then("the signed-in user has a profile named {string}")
    public void theSignedInUserHasAProfileNamed(String expectedFirstName) {
        Response response = getAsSignedInUser(ApiConfig.PROFILE_PATH);
        assertThat(response.statusCode(), is(200));
        assertThat(response.jsonPath().getString("firstName"), is(expectedFirstName));
    }

    @Then("the signed-in user has {int} accounts")
    public void theSignedInUserHasAccounts(int expectedCount) {
        Response response = getAsSignedInUser(ApiConfig.ACCOUNTS_PATH);
        assertThat(response.statusCode(), is(200));
        assertThat(response.jsonPath().getList("$"), hasSize(expectedCount));
    }

    private void rememberRegisteredUser(Response response, String email) {
        String userId = response.jsonPath().getString("id");
        assertThat(userId, is(notNullValue()));
        ctx.set("registeredUserId", userId);
        ctx.set("registeredEmail", email);
    }

    private Map<String, String> credentials(String email, String password) {
        Map<String, String> body = new HashMap<>();
        body.put("email", email);
        body.put("password", password);
        return body;
    }

    private Response post(String path, Map<String, String> body) {
        return RestAssured
            .given(baseRequest())
                .body(body)
            .when()
                .post(ApiConfig.CREDENTIALS_AUTH_PATH + path)
            .then()
                .extract().response();
    }

    /**
     * Reads data belonging to whoever the last sign-in response identified.
     */
    private Response getAsSignedInUser(String path) {
        return RestAssured
            .given(baseRequest())
                .header("X-User-Id", ctx.getLastResponse().jsonPath().getString("id"))
            .when()
                .get(path)
            .then()
                .extract().response();
    }

    private RequestSpecification baseRequest() {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .header("X-Client-Ip", visitorAddress)
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
    }

    private static String uniqueEmail() {
        return "api-auth-" + UUID.randomUUID() + "@example.com";
    }

    private static String randomAddress() {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        return "10." + random.nextInt(256) + "." + random.nextInt(256) + "." + random.nextInt(1, 255);
    }
}
