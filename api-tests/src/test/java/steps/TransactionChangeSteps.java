package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class TransactionChangeSteps {

    private final ScenarioContext ctx;
    private String deletedTransactionId;

    public TransactionChangeSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @When("the transaction {string} is changed to amount {double}")
    public void theTransactionIsChangedToAmount(String description, double amount) {
        change(ctx.getUserId(), find("description", description), Map.of("amount", amount));
    }

    @When("the transaction {string} is changed to category {string}")
    public void theTransactionIsChangedToCategory(String description, String category) {
        change(ctx.getUserId(), find("description", description), Map.of("category", category));
    }

    @When("the transaction {string} is changed to category {string}, merchant {string} and date {string}")
    public void theTransactionDetailsAreChanged(String description, String category, String merchant, String date) {
        change(ctx.getUserId(), find("description", description),
            Map.of("category", category, "merchant", merchant, "effectiveAt", date));
    }

    @When("another user changes the transaction {string} to amount {double}")
    public void anotherUserChangesTheTransaction(String description, double amount) {
        change(anotherUserId(), find("description", description), Map.of("amount", amount));
    }

    @When("the transfer is changed to amount {double}")
    public void theTransferIsChangedToAmount(double amount) {
        change(ctx.getUserId(), find("type", "TRANSFER_OUT"), Map.of("amount", amount));
    }

    @When("the transaction {string} is deleted")
    public void theTransactionIsDeleted(String description) {
        delete(ctx.getUserId(), find("description", description));
    }

    @When("another user deletes the transaction {string}")
    public void anotherUserDeletesTheTransaction(String description) {
        delete(anotherUserId(), find("description", description));
    }

    @When("the transfer is deleted")
    public void theTransferIsDeleted() {
        delete(ctx.getUserId(), find("type", "TRANSFER_OUT"));
    }

    @When("the withdrawal is deleted")
    public void theWithdrawalIsDeleted() {
        delete(ctx.getUserId(), find("type", "WITHDRAWAL"));
    }

    @When("the deleted transaction is restored")
    public void theDeletedTransactionIsRestored() {
        ctx.setLastResponse(
            baseRequest(ctx.getUserId())
            .when()
                .post(transactionPath(deletedTransactionId) + "/restore")
            .then()
                .extract().response());
    }

    /** Each row is a category and its amount. */
    @When("the transaction {string} is split into:")
    public void theTransactionIsSplitInto(String description, DataTable table) {
        split(find("description", description), table);
    }

    @When("the withdrawal is split into:")
    public void theWithdrawalIsSplitInto(DataTable table) {
        split(find("type", "WITHDRAWAL"), table);
    }

    @When("the withdrawal's split is removed")
    public void theWithdrawalsSplitIsRemoved() {
        ctx.setLastResponse(
            baseRequest(ctx.getUserId())
            .when()
                .delete(transactionPath(find("type", "WITHDRAWAL")) + "/splits")
            .then()
                .extract().response());
    }

    @Then("the transaction {string} has category {string}, merchant {string} and date {string}")
    public void theTransactionHas(String description, String category, String merchant, String date) {
        Map<String, Object> transaction = find("description", description);
        assertThat(transaction.get("category"), is(category));
        assertThat(transaction.get("merchant"), is(merchant));
        assertThat(transaction.get("effectiveAt"), is(date));
    }

    /** Sends the transaction as it is now with some fields changed, because Bloom replaces all of them. */
    private void change(String userId, Map<String, Object> transaction, Map<String, Object> changes) {
        Map<String, Object> body = new HashMap<>();
        for (String field : List.of("amount", "category", "merchant", "description", "effectiveAt")) {
            if (transaction.get(field) != null) body.put(field, transaction.get(field));
        }
        body.putAll(changes);
        ctx.setLastResponse(
            baseRequest(userId)
                .body(body)
            .when()
                .patch(transactionPath(transaction))
            .then()
                .extract().response());
    }

    private void delete(String userId, Map<String, Object> transaction) {
        deletedTransactionId = (String) transaction.get("id");
        ctx.setLastResponse(
            baseRequest(userId).when().delete(transactionPath(transaction)).then().extract().response());
    }

    private void split(Map<String, Object> transaction, DataTable table) {
        List<Map<String, Object>> splits = new ArrayList<>();
        for (List<String> row : table.asLists()) {
            splits.add(Map.of("category", row.get(0), "amount", Double.parseDouble(row.get(1))));
        }
        ctx.setLastResponse(
            baseRequest(ctx.getUserId())
                .body(Map.of("splits", splits))
            .when()
                .put(transactionPath(transaction) + "/splits")
            .then()
                .extract().response());
    }

    /** Finds a transaction in the account's current history, without replacing the last response. */
    private Map<String, Object> find(String field, String value) {
        List<Map<String, Object>> history = baseRequest(ctx.getUserId())
            .when()
                .get(ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("accountId") + "/transactions")
            .then()
                .extract().jsonPath().getList("$");
        return history.stream()
            .filter(transaction -> value.equals(transaction.get(field)))
            .findFirst()
            .orElseThrow(() -> new AssertionError("No transaction with " + field + " \"" + value + "\""));
    }

    private String transactionPath(Map<String, Object> transaction) {
        return transactionPath((String) transaction.get("id"));
    }

    private String transactionPath(String transactionId) {
        return ApiConfig.ACCOUNTS_PATH + "/" + ctx.getString("accountId") + "/transactions/" + transactionId;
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
