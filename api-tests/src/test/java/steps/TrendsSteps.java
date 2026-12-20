package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.time.YearMonth;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Map;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class TrendsSteps {

    private final ScenarioContext ctx;

    public TrendsSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    /** Each transaction is dated the first of its month, where 0 months ago is this month. */
    @Given("the account had these transactions in past months:")
    public void theAccountHadTheseTransactionsInPastMonths(DataTable table) {
        List<Map<String, Object>> rows = table.asMaps().stream()
            .map(row -> Map.<String, Object>of(
                "date", monthsAgo(row.get("months ago")).atDay(1).toString(),
                "type", row.get("type"),
                "amount", Double.parseDouble(row.get("amount"))))
            .toList();
        Response response = baseRequest()
            .body(Map.of("rows", rows))
            .post(ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("accountId") + "/import");
        assertThat(response.asString(), response.statusCode(), is(200));
    }

    @Then("the monthly trends show:")
    public void theMonthlyTrendsShow(DataTable table) {
        Response response = baseRequest().get(ApiConfig.ACCOUNTS_PATH + "/summary/trends");
        assertThat(response.statusCode(), is(200));
        List<Map<String, Object>> months = response.jsonPath().getList("$");
        List<List<String>> actual = months.stream()
            .map(month -> List.of(
                month.get("month").toString(),
                toAmount(month.get("income")),
                toAmount(month.get("spending")),
                toAmount(month.get("net"))))
            .toList();
        List<List<String>> expected = table.asMaps().stream()
            .map(row -> List.of(
                monthsAgo(row.get("months ago")).toString(),
                toAmount(row.get("income")),
                toAmount(row.get("spending")),
                toAmount(row.get("net"))))
            .toList();
        assertThat(actual, is(expected));
    }

    private YearMonth monthsAgo(String months) {
        return YearMonth.now(ZoneOffset.UTC).minusMonths(Long.parseLong(months));
    }

    private String toAmount(Object value) {
        return String.valueOf(Double.parseDouble(value.toString()));
    }

    private RequestSpecification baseRequest() {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .header("X-User-Id", ctx.getUserId())
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
    }
}
