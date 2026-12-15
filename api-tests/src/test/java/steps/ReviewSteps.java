package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.Given;
import io.cucumber.java.en.Then;
import io.cucumber.java.en.When;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.time.YearMonth;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class ReviewSteps {

    private final ScenarioContext ctx;

    public ReviewSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    /** Unlike an import, this can record the exact time of a transaction. */
    @Given("these transactions are recorded:")
    public void theseTransactionsAreRecorded(DataTable table) {
        for (Map<String, String> row : table.asMaps()) {
            String operation = row.get("type").equals("deposit") ? "/deposit" : "/withdraw";
            post(ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("accountId") + operation, Map.of(
                "amount", Double.parseDouble(row.get("amount")),
                "category", row.get("category"),
                "merchant", row.get("merchant"),
                "effectiveAt", row.get("date")))
                .then().statusCode(200);
        }
    }

    /** Bloom records a charge to a credit card as a deposit, because it raises what is owed. */
    @Given("the user has charged {double} to a credit card and paid it off")
    public void theUserHasChargedACreditCardAndPaidItOff(double amount) {
        String cardId = post(ApiConfig.ACCOUNTS_PATH, Map.of("ownerName", "Card", "accountType", "CREDIT"))
            .then().statusCode(201).extract().path("id");
        post(ApiConfig.ACCOUNTS_PATH + "/" + cardId + "/deposit", Map.of("amount", amount, "category", "Shopping"))
            .then().statusCode(200);
        post(ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("accountId") + "/transfer",
            Map.of("toAccountId", cardId, "amount", amount))
            .then().statusCode(200);
    }

    @When("the review of {string} is opened")
    public void theReviewIsOpened(String month) {
        theReviewIsOpenedFrom(month, "America/Toronto");
    }

    @When("the review of {string} is opened from {string}")
    public void theReviewIsOpenedFrom(String month, String timeZone) {
        theReviewPathIsOpened("monthly?month=" + month + "&timeZone=" + timeZone);
    }

    @When("the review of this month is opened")
    public void theReviewOfThisMonthIsOpened() {
        theReviewIsOpenedFrom(YearMonth.now(ZoneOffset.UTC).toString(), "UTC");
    }

    @When("the recap of this year is opened")
    public void theRecapOfThisYearIsOpened() {
        theReviewPathIsOpened("year?year=" + YearMonth.now(ZoneOffset.UTC).getYear() + "&timeZone=UTC");
    }

    @When("another user opens the review of {string}")
    public void anotherUserOpensTheReview(String month) {
        ctx.setLastResponse(baseRequest("api-test-" + UUID.randomUUID())
            .get(ApiConfig.REVIEWS_PATH + "/monthly?month=" + month + "&timeZone=UTC"));
    }

    @When("the recap of {int} is opened")
    public void theRecapIsOpened(int year) {
        theReviewPathIsOpened("year?year=" + year + "&timeZone=America/Toronto");
    }

    @When("the review path {string} is opened")
    public void theReviewPathIsOpened(String path) {
        ctx.setLastResponse(baseRequest(ctx.getUserId()).get(ApiConfig.REVIEWS_PATH + "/" + path));
    }

    @When("the review of {string} is finished")
    public void theReviewIsFinished(String month) {
        ctx.setLastResponse(post(ApiConfig.REVIEWS_PATH + "/monthly/" + month + "/complete", Map.of()));
    }

    @When("the {string} limit for {string} is set to {double}")
    public void theLimitForAMonthIsSet(String category, String month, double limit) {
        String budgetId = baseRequest(ctx.getUserId()).get(ApiConfig.BUDGETS_PATH)
            .jsonPath().param("category", category).getString("find { it.category == category }.id");
        ctx.setLastResponse(baseRequest(ctx.getUserId())
            .body(Map.of("limit", limit))
            .put(ApiConfig.BUDGETS_PATH + "/" + budgetId + "/months/" + month));
    }

    /** Each row is the path of a value in the response and the value it should have. */
    @Then("the review shows:")
    public void theReviewShows(DataTable table) {
        for (List<String> row : table.asLists()) {
            Object actual = ctx.getLastResponse().jsonPath().get(row.get(0));
            if (actual instanceof Number number) {
                assertThat(row.get(0), number.doubleValue(), closeTo(Double.parseDouble(row.get(1)), 0.001));
            } else {
                assertThat(row.get(0), String.valueOf(actual), is(row.get(1)));
            }
        }
    }

    private Response post(String path, Map<String, Object> body) {
        return baseRequest(ctx.getUserId()).body(body).post(path);
    }

    private RequestSpecification baseRequest(String userId) {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .header("X-User-Id", userId)
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
    }
}
