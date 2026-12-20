package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class TransactionSearchSteps {

    private final ScenarioContext ctx;

    public TransactionSearchSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    /** Filters are written as in a URL, such as "type=DEPOSIT&sort=amount_asc". */
    @When("the transactions page is opened with {string}")
    public void theTransactionsPageIsOpenedWith(String filters) {
        ctx.setLastResponse(baseRequest(ctx.getUserId())
            .queryParams(parseFilters(filters))
            .get(ApiConfig.TRANSACTIONS_PATH));
    }

    @When("the account's history is opened with {string}")
    public void theAccountsHistoryIsOpenedWith(String filters) {
        ctx.setLastResponse(baseRequest(ctx.getUserId())
            .queryParams(parseFilters(filters))
            .get(ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("accountId") + "/transactions"));
    }

    @When("the user searches all accounts for {string}")
    public void theUserSearchesAllAccountsFor(String text) {
        ctx.setLastResponse(searchAllAccounts(ctx.getUserId(), text));
    }

    /** Takes the descriptions in the order they are listed, separated by commas. */
    @Then("the transactions page lists {string}")
    public void theTransactionsPageLists(String descriptions) {
        assertDescriptions("rows.description", descriptions);
    }

    @Then("the history or search lists {string}")
    public void theHistoryOrSearchLists(String descriptions) {
        assertDescriptions("description", descriptions);
    }

    @Then("the transactions page counts {int} transactions in all")
    public void theTransactionsPageCounts(int count) {
        assertThat(ctx.getLastResponse().jsonPath().getInt("total"), is(count));
    }

    @Then("another user finds no transactions")
    public void anotherUserFindsNoTransactions() {
        String otherUserId = "api-test-" + UUID.randomUUID();
        Response page = baseRequest(otherUserId).get(ApiConfig.TRANSACTIONS_PATH);
        assertThat(page.jsonPath().getInt("total"), is(0));
        assertThat(searchAllAccounts(otherUserId, "shop").jsonPath().getList("$"), is(empty()));
    }

    private void assertDescriptions(String path, String descriptions) {
        Response response = ctx.getLastResponse();
        assertThat(response.asString(), response.statusCode(), is(200));
        List<String> actual = response.jsonPath().getList(path);
        assertThat(String.join(", ", actual), is(descriptions));
    }

    private Response searchAllAccounts(String userId, String text) {
        return baseRequest(userId).queryParam("q", text).get(ApiConfig.TRANSACTIONS_PATH + "/search");
    }

    private Map<String, String> parseFilters(String filters) {
        Map<String, String> params = new LinkedHashMap<>();
        for (String filter : filters.split("&")) {
            String[] parts = filter.split("=", 2);
            params.put(parts[0], parts[1]);
        }
        return params;
    }

    private RequestSpecification baseRequest(String userId) {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .header("X-User-Id", userId)
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
    }
}
