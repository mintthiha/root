package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.util.List;
import java.util.Map;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class NetWorthSteps {

    private final ScenarioContext ctx;

    public NetWorthSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    /** Bloom's dashboard does this each time it is opened. */
    @When("a net worth snapshot is taken")
    public void aNetWorthSnapshotIsTaken() {
        Response response = baseRequest().post(ApiConfig.NET_WORTH_PATH + "/snapshot");
        assertThat(response.statusCode(), is(200));
    }

    /** Each row is a month and its amounts, oldest first. The history must hold these months and no others. */
    @Then("the net worth history shows:")
    public void theNetWorthHistoryShows(DataTable table) {
        List<Map<String, Object>> history = fetchHistory();
        List<Map<String, String>> expectedMonths = table.asMaps();
        assertThat(history, hasSize(expectedMonths.size()));
        for (int index = 0; index < expectedMonths.size(); index++) {
            Map<String, Object> actual = history.get(index);
            expectedMonths.get(index).forEach((field, expected) -> {
                if (field.equals("month")) assertThat(actual.get(field), is(expected));
                else assertThat(field, toDouble(actual.get(field)), is(Double.parseDouble(expected)));
            });
        }
    }

    /** A month that is missing from the history counts as 0. */
    @Then("the net worth of {string} is {double}")
    public void theNetWorthOfIs(String month, double expected) {
        double actual = fetchHistory().stream()
            .filter(entry -> month.equals(entry.get("month")))
            .mapToDouble(entry -> toDouble(entry.get("netWorth")))
            .sum();
        assertThat(actual, is(expected));
    }

    private List<Map<String, Object>> fetchHistory() {
        Response response = baseRequest().get(ApiConfig.NET_WORTH_PATH + "/history");
        assertThat(response.statusCode(), is(200));
        return response.jsonPath().getList("$");
    }

    private double toDouble(Object amount) {
        return ((Number) amount).doubleValue();
    }

    private RequestSpecification baseRequest() {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .header("X-User-Id", ctx.getUserId())
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
    }
}
