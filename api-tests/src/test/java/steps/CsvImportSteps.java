package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class CsvImportSteps {

    private static final String IMPORT_BATCH_ID = "importBatchId";

    private final ScenarioContext ctx;

    public CsvImportSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    /** Imports the given rows as a silent precondition, asserting that it succeeds. */
    @Given("these transactions have been imported:")
    public void theseTransactionsHaveBeenImported(DataTable table) {
        importAsPrecondition(toRows(table));
    }

    /** Imports generated rows as a silent precondition, asserting that it succeeds. */
    @Given("{int} generated transactions have been imported")
    public void generatedTransactionsHaveBeenImported(int count) {
        importAsPrecondition(generateRows(count));
    }

    /** Each import covers its own year, so that no import holds duplicates of another. */
    @Given("imports of these sizes have been made:")
    public void importsOfTheseSizesHaveBeenMade(DataTable table) {
        int year = 2010;
        for (int size : table.<Integer>asLists(Integer.class).get(0)) {
            importAsPrecondition(generateRows(size, LocalDate.of(year++, 1, 1)));
        }
    }

    @When("these transactions are imported:")
    public void theseTransactionsAreImported(DataTable table) {
        ctx.setLastResponse(postRows(ctx.getUserId(), "/import", toRows(table)));
    }

    @When("{int} generated transactions are imported")
    public void generatedTransactionsAreImported(int count) {
        ctx.setLastResponse(postRows(ctx.getUserId(), "/import", generateRows(count)));
    }

    @When("{int} generated transactions are imported into the second account")
    public void generatedTransactionsAreImportedIntoTheSecondAccount(int count) {
        String path = ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("secondAccountId") + "/import";
        ctx.setLastResponse(
            baseRequest(ctx.getUserId())
                .body(Map.of("rows", generateRows(count)))
            .when()
                .post(path)
            .then()
                .extract().response());
    }

    @When("another user imports a transaction into the account")
    public void anotherUserImportsATransaction() {
        ctx.setLastResponse(postRows(anotherUserId(), "/import", generateRows(1)));
    }

    @When("these transactions are checked for duplicates:")
    public void theseTransactionsAreCheckedForDuplicates(DataTable table) {
        ctx.setLastResponse(postRows(ctx.getUserId(), "/import/duplicates", toRows(table)));
    }

    /** A transaction entered without a date gets the current time, and Bloom compares days in UTC. */
    @When("today's deposit of {double} described as {string} is checked for duplicates")
    public void todaysDepositIsCheckedForDuplicates(double amount, String description) {
        ctx.setLastResponse(postRows(ctx.getUserId(), "/import/duplicates", List.of(Map.of(
            "date", LocalDate.now(ZoneOffset.UTC).toString(),
            "type", "deposit",
            "amount", amount,
            "description", description))));
    }

    @When("another user checks a transaction for duplicates")
    public void anotherUserChecksATransactionForDuplicates() {
        ctx.setLastResponse(postRows(anotherUserId(), "/import/duplicates", generateRows(1)));
    }

    @When("the recent imports are fetched")
    public void theRecentImportsAreFetched() {
        ctx.setLastResponse(fetchRecentImports(ctx.getUserId()));
    }

    @When("another user fetches the recent imports")
    public void anotherUserFetchesTheRecentImports() {
        ctx.setLastResponse(fetchRecentImports(anotherUserId()));
    }

    @When("the last import is undone")
    public void theLastImportIsUndone() {
        ctx.setLastResponse(undoImport(ctx.getUserId(), ctx.getString(IMPORT_BATCH_ID)));
    }

    @When("the import {string} is undone")
    public void theImportIsUndone(String importBatchId) {
        ctx.setLastResponse(undoImport(ctx.getUserId(), importBatchId));
    }

    @When("another user undoes the last import")
    public void anotherUserUndoesTheLastImport() {
        ctx.setLastResponse(undoImport(anotherUserId(), ctx.getString(IMPORT_BATCH_ID)));
    }

    @Then("{int} transactions were imported and {int} were skipped as duplicates")
    public void transactionsWereImportedAndSkipped(int imported, int skipped) {
        assertThat(ctx.getLastResponse().jsonPath().getInt("imported"), is(imported));
        assertThat(ctx.getLastResponse().jsonPath().getInt("skippedDuplicates"), is(skipped));
    }

    /** Row numbers are 1-based, matching how Bloom names rows in its error messages. */
    @Then("only row {int} is flagged as a duplicate")
    public void onlyRowIsFlaggedAsADuplicate(int rowNumber) {
        List<Integer> indexes = ctx.getLastResponse().jsonPath().getList("duplicateRowIndexes");
        assertThat(indexes, contains(rowNumber - 1));
    }

    @Then("the history includes a {string} of {double} described as {string} in category {string} dated {string}")
    public void theHistoryIncludes(String type, double amount, String description, String category, String date) {
        Map<String, Object> transaction = findTransaction(description);
        assertThat(transaction.get("type"), is(type));
        assertThat(Double.parseDouble(transaction.get("amount").toString()), is(amount));
        assertThat(transaction.get("category"), is(category));
        assertThat(transaction.get("effectiveAt").toString(), startsWith(date));
    }

    @Then("the balance after {string} is {double}")
    public void theBalanceAfterIs(String description, double expectedBalance) {
        Object balanceAfter = findTransaction(description).get("balanceAfter");
        assertThat(Double.parseDouble(balanceAfter.toString()), is(expectedBalance));
    }

    @Then("the only recent import has {int} transactions")
    public void theOnlyRecentImportHas(int count) {
        List<Integer> counts = ctx.getLastResponse().jsonPath().getList("transactionCount");
        assertThat(counts, contains(count));
    }

    @Then("the recent imports have these sizes:")
    public void theRecentImportsHaveTheseSizes(DataTable table) {
        List<Integer> sizes = ctx.getLastResponse().jsonPath().getList("transactionCount");
        assertThat(sizes, is(table.<Integer>asLists(Integer.class).get(0)));
    }

    @Then("there are no recent imports")
    public void thereAreNoRecentImports() {
        assertThat(ctx.getLastResponse().statusCode(), is(200));
        assertThat(ctx.getLastResponse().jsonPath().getList("$"), is(empty()));
    }

    @Then("{int} transactions were removed")
    public void transactionsWereRemoved(int count) {
        assertThat(ctx.getLastResponse().jsonPath().getInt("removed"), is(count));
    }

    private void importAsPrecondition(List<Map<String, Object>> rows) {
        Response response = postRows(ctx.getUserId(), "/import", rows);
        assertThat(response.statusCode(), is(200));
        assertThat(response.jsonPath().getInt("imported"), is(rows.size()));
        ctx.set(IMPORT_BATCH_ID, response.jsonPath().getString("importBatchId"));
    }

    private Response postRows(String userId, String path, List<Map<String, Object>> rows) {
        return baseRequest(userId)
                .body(Map.of("rows", rows))
            .when()
                .post(accountPath() + path)
            .then()
                .extract().response();
    }

    private Response fetchRecentImports(String userId) {
        return baseRequest(userId).when().get(accountPath() + "/imports").then().extract().response();
    }

    private Response undoImport(String userId, String importBatchId) {
        return baseRequest(userId)
            .when()
                .delete(accountPath() + "/imports/" + importBatchId)
            .then()
                .extract().response();
    }

    /** Builds $1 deposits on consecutive days, so the same count always produces the same rows. */
    private List<Map<String, Object>> generateRows(int count) {
        return generateRows(count, LocalDate.of(2024, 1, 1));
    }

    private List<Map<String, Object>> generateRows(int count, LocalDate firstDate) {
        List<Map<String, Object>> rows = new ArrayList<>();
        for (int i = 0; i < count; i++) {
            rows.add(Map.of(
                "date", firstDate.plusDays(i).toString(),
                "type", "deposit",
                "amount", 1.00,
                "description", "Generated " + (i + 1)));
        }
        return rows;
    }

    /** Turns table rows into request rows, leaving out blank cells and sending allowDuplicate as a boolean. */
    private List<Map<String, Object>> toRows(DataTable table) {
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Map<String, String> cells : table.asMaps()) {
            Map<String, Object> row = new HashMap<>();
            cells.forEach((column, value) -> {
                if (value == null) return;
                row.put(column, column.equals("allowDuplicate") ? Boolean.valueOf(value) : value);
            });
            rows.add(row);
        }
        return rows;
    }

    private Map<String, Object> findTransaction(String description) {
        List<Map<String, Object>> transactions = ctx.getLastResponse().jsonPath().getList("$");
        return transactions.stream()
            .filter(transaction -> description.equals(transaction.get("description")))
            .findFirst()
            .orElseThrow(() -> new AssertionError("No transaction described as \"" + description + "\""));
    }

    private String accountPath() {
        return ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("accountId");
    }

    private String anotherUserId() {
        return "api-test-" + UUID.randomUUID();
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
