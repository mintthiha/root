package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.path.json.JsonPath;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class UserDataSteps {

    // Chat messages are only checked when empty: creating one needs the AI service.
    private static final List<String> EXPORT_SECTIONS = List.of(
        "accounts", "transactions", "budgets", "savingsGoals", "recurringTransactions", "manualEntries",
        "categorizationRules", "customCategories", "netWorthSnapshots", "chatMessages");

    private final ScenarioContext ctx;
    private final String otherUserId = "api-test-" + UUID.randomUUID();
    private Map<String, Object> otherUserExport;
    private String budgetId;
    private String savingsAccountId;

    public UserDataSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @Given("the user has data in every part of Bloom")
    public void theUserHasDataInEveryPartOfBloom() {
        fillAccount(ctx.getUserId(), "Export");
    }

    @Given("another user has data in every part of Bloom")
    public void anotherUserHasDataInEveryPartOfBloom() {
        String ownBudgetId = budgetId;
        String ownSavingsAccountId = savingsAccountId;
        fillAccount(otherUserId, "Neighbour");
        budgetId = ownBudgetId;
        savingsAccountId = ownSavingsAccountId;
        otherUserExport = exportWithoutTimestamp(otherUserId);
    }

    @Given("the user has completed the monthly review for {string}")
    public void theUserHasCompletedTheMonthlyReviewFor(String month) {
        create(ctx.getUserId(), "/api/reviews/monthly/" + month + "/complete", Map.of());
        assertThat(monthlyReview(month).getString("completedAt"), is(notNullValue()));
    }

    @Given("the user deletes their budget and their savings account")
    public void theUserDeletesTheirBudgetAndTheirSavingsAccount() {
        assertThat(delete(ctx.getUserId(), ApiConfig.BUDGETS_PATH + "/" + budgetId).statusCode(), is(204));
        assertThat(delete(ctx.getUserId(), ApiConfig.ACCOUNTS_PATH + "/" + savingsAccountId).statusCode(), is(204));
    }

    @When("the user exports their data")
    public void theUserExportsTheirData() {
        ctx.setLastResponse(get(ctx.getUserId(), ApiConfig.USER_DATA_PATH + "/export"));
    }

    @When("the user deletes their account")
    public void theUserDeletesTheirAccount() {
        ctx.setLastResponse(delete(ctx.getUserId(), ApiConfig.USER_DATA_PATH));
    }

    @When("the registered user deletes their account")
    public void theRegisteredUserDeletesTheirAccount() {
        ctx.setLastResponse(delete(ctx.getString("registeredUserId"), ApiConfig.USER_DATA_PATH));
    }

    @When("the user's data is exported without signing in")
    public void theUsersDataIsExportedWithoutSigningIn() {
        ctx.setLastResponse(get(null, ApiConfig.USER_DATA_PATH + "/export"));
    }

    @When("the user's data is deleted without signing in")
    public void theUsersDataIsDeletedWithoutSigningIn() {
        ctx.setLastResponse(delete(null, ApiConfig.USER_DATA_PATH));
    }

    @When("the user tries to restore their savings account")
    public void theUserTriesToRestoreTheirSavingsAccount() {
        ctx.setLastResponse(
            post(ctx.getUserId(), ApiConfig.ACCOUNTS_PATH + "/" + savingsAccountId + "/restore", Map.of()));
    }

    @Then("the exported profile has first name {string}")
    public void theExportedProfileHasFirstName(String firstName) {
        assertThat(lastJson().getString("profile.firstName"), is(firstName));
    }

    /** Each row names a section, how many items it holds, and the values of one field in any order. */
    @Then("the export contains:")
    public void theExportContains(DataTable table) {
        for (Map<String, String> row : table.asMaps()) {
            String section = row.get("section");
            List<String> values = lastJson().getList(section + "." + row.get("field"), String.class);
            assertThat(section, values, hasSize(Integer.parseInt(row.get("count"))));
            assertThat(section, values, containsInAnyOrder(row.get("values").split(",\\s*")));
        }
    }

    @Then("the export section {string} has {int} items")
    public void theExportSectionHasItems(String section, int count) {
        assertThat(section, lastJson().getList(section), hasSize(count));
    }

    @Then("the exported balance of {string} is {double}")
    public void theExportedBalanceOfIs(String ownerName, double balance) {
        assertNumber(findItem("accounts", "ownerName", ownerName).get("balance"), balance);
    }

    @Then("the exported {string} is {double} at {string} in category {string}")
    public void theExportedTransactionIs(String type, double amount, String merchant, String category) {
        Map<String, Object> transaction = findItem("transactions", "type", type);
        assertNumber(transaction.get("amount"), amount);
        assertThat(transaction.get("merchant"), is(merchant));
        assertThat(transaction.get("category"), is(category));
    }

    @Then("the exported manual entry {string} is {double} dated {string}")
    public void theExportedManualEntryIs(String name, double amount, String date) {
        Map<String, Object> entry = findItem("manualEntries", "name", name);
        assertNumber(entry.get("amount"), amount);
        assertThat(entry.get("date"), is(date));
    }

    @Then("the export is empty")
    public void theExportIsEmpty() {
        assertThat(lastJson().get("profile"), is(nullValue()));
        for (String section : EXPORT_SECTIONS) {
            assertThat(section, lastJson().getList(section), is(empty()));
        }
    }

    @Then("the export has none of the other user's accounts or details")
    public void theExportHasNoneOfTheOtherUsersData() {
        String export = ctx.getLastResponse().asString();
        assertThat(export, not(containsString("Neighbour")));
        assertThat(export, not(containsString(otherUserId)));
        for (String accountId : get(otherUserId, ApiConfig.ACCOUNTS_PATH).jsonPath().getList("id", String.class)) {
            assertThat(export, not(containsString(accountId)));
        }
    }

    /** Checks the app's own lists too, including the parts that an export leaves out. */
    @Then("nothing is left of the user's data")
    public void nothingIsLeftOfTheUsersData() {
        for (String path : List.of(
            ApiConfig.ACCOUNTS_PATH, ApiConfig.BUDGETS_PATH, ApiConfig.SAVINGS_GOALS_PATH, ApiConfig.RECURRING_PATH,
            ApiConfig.CATEGORIZATION_RULES_PATH, "/api/manual-entries")) {
            Response response = get(ctx.getUserId(), path);
            assertThat(path, response.statusCode(), is(200));
            assertThat(path, response.jsonPath().getList("$"), is(empty()));
        }
        assertThat(get(ctx.getUserId(), "/api/transactions").jsonPath().getInt("total"), is(0));
        assertThat(get(ctx.getUserId(), "/api/activity").jsonPath().getInt("total"), is(0));
        assertThat(
            get(ctx.getUserId(), ApiConfig.NOTIFICATIONS_PATH).jsonPath().getList("notifications"), is(empty()));
    }

    @Then("the monthly review for {string} is not completed")
    public void theMonthlyReviewIsNotCompleted(String month) {
        assertThat(monthlyReview(month).getString("completedAt"), is(nullValue()));
    }

    @Then("the other user's data is unchanged")
    public void theOtherUsersDataIsUnchanged() {
        assertThat(exportWithoutTimestamp(otherUserId), is(otherUserExport));
    }

    /** Creates one of everything a user can store. The name marks whose data it is. */
    private void fillAccount(String userId, String name) {
        String username = "u_" + UUID.randomUUID().toString().replace("-", "").substring(0, 10);
        Response profile = put(userId, ApiConfig.PROFILE_PATH, Map.of(
            "firstName", name, "lastName", "Tester", "username", username, "email", username + "@example.com"));
        assertThat(profile.statusCode(), is(200));

        String chequingId = create(userId, ApiConfig.ACCOUNTS_PATH,
            Map.of("ownerName", name + " Chequing", "accountType", "CHEQUING"));
        savingsAccountId = create(userId, ApiConfig.ACCOUNTS_PATH,
            Map.of("ownerName", name + " Savings", "accountType", "SAVINGS"));
        String chequingPath = ApiConfig.ACCOUNTS_PATH + "/" + chequingId;
        create(userId, chequingPath + "/deposit", Map.of("amount", 1000));
        create(userId, chequingPath + "/withdraw",
            Map.of("amount", 100, "merchant", "Loblaws", "category", "Groceries"));
        create(userId, chequingPath + "/transfer", Map.of("toAccountId", savingsAccountId, "amount", 200));

        Response budget = put(userId, ApiConfig.BUDGETS_PATH, Map.of("category", "Groceries", "monthlyLimit", 400));
        assertThat(budget.statusCode(), is(200));
        budgetId = budget.jsonPath().getString("id");
        Response rule = put(userId, ApiConfig.CATEGORIZATION_RULES_PATH,
            Map.of("merchant", "Loblaws", "category", "Groceries"));
        assertThat(rule.statusCode(), lessThan(300));

        create(userId, ApiConfig.SAVINGS_GOALS_PATH,
            Map.of("accountId", savingsAccountId, "name", "Emergency Fund", "targetAmount", 5000));
        create(userId, ApiConfig.RECURRING_PATH, Map.of(
            "accountId", chequingId, "name", "Rent", "type", "WITHDRAWAL", "amount", 800, "category", "Rent",
            "frequency", "MONTHLY", "startDate", Instant.now().plus(20, ChronoUnit.DAYS).toString()));
        create(userId, "/api/manual-entries",
            Map.of("name", "Car", "type", "ASSET", "amount", 5000, "date", "2026-01-31"));
        create(userId, "/api/categories", Map.of("name", "Pet Care", "type", "EXPENSE", "color", "#f59e0b"));
        create(userId, ApiConfig.ACCOUNTS_PATH + "/networth/snapshot", Map.of());
    }

    private Map<String, Object> exportWithoutTimestamp(String userId) {
        Map<String, Object> export = get(userId, ApiConfig.USER_DATA_PATH + "/export").jsonPath().getMap("$");
        assertThat((List<?>) export.get("accounts"), hasSize(2));
        export.remove("exportedAt");
        return export;
    }

    private JsonPath monthlyReview(String month) {
        Response response = get(ctx.getUserId(), "/api/reviews/monthly?timeZone=UTC&month=" + month);
        assertThat(response.statusCode(), is(200));
        return response.jsonPath();
    }

    private JsonPath lastJson() {
        return ctx.getLastResponse().jsonPath();
    }

    private Map<String, Object> findItem(String section, String field, String value) {
        List<Map<String, Object>> items = lastJson().getList(section);
        return items.stream()
            .filter(item -> value.equals(item.get(field)))
            .findFirst()
            .orElseThrow(() -> new AssertionError("No " + section + " item with " + field + " \"" + value + "\""));
    }

    /** Amounts must be JSON numbers: Postgres decimals turn into text unless they are converted. */
    private void assertNumber(Object actual, double expected) {
        assertThat(actual, is(instanceOf(Number.class)));
        assertThat(((Number) actual).doubleValue(), is(expected));
    }

    /** Creates something as a precondition, asserting that it worked, and returns its id if it has one. */
    private String create(String userId, String path, Map<String, Object> body) {
        Response response = post(userId, path, body);
        assertThat(path + ": " + response.asString(), response.statusCode(), lessThan(300));
        return response.jsonPath().getString("id");
    }

    private Response get(String userId, String path) {
        return baseRequest(userId).when().get(path).then().extract().response();
    }

    private Response post(String userId, String path, Map<String, Object> body) {
        return baseRequest(userId).body(body).when().post(path).then().extract().response();
    }

    private Response put(String userId, String path, Map<String, Object> body) {
        return baseRequest(userId).body(body).when().put(path).then().extract().response();
    }

    private Response delete(String userId, String path) {
        return baseRequest(userId).when().delete(path).then().extract().response();
    }

    /** Leaves out the user header when there is no user, as for a request without a sign-in. */
    private RequestSpecification baseRequest(String userId) {
        RequestSpecification request = RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
        return userId == null ? request : request.header("X-User-Id", userId);
    }
}
