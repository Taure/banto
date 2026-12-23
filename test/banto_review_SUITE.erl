-module(banto_review_SUITE).

-export([all/0, init_per_suite/1, end_per_suite/1]).
-export([
    swarm_returns_all_reviews/1,
    security_reviewer_catches_injection/1,
    saiten_gate_passes/1,
    saiten_emits_junit_and_no_regression/1,
    maintenance_report/1
]).

-include_lib("common_test/include/ct.hrl").
-include_lib("stdlib/include/assert.hrl").

all() ->
    [
        swarm_returns_all_reviews,
        security_reviewer_catches_injection,
        saiten_gate_passes,
        saiten_emits_junit_and_no_regression,
        maintenance_report
    ].

init_per_suite(Config) ->
    application:set_env(bunko, embedding_dim, 8),
    application:set_env(banto, repo, banto_test_repo),
    application:set_env(banto, embedder, bunko_embedder_stub),
    application:set_env(banto, llm, {banto_test_reviewer_llm, #{}}),
    application:set_env(banto, namespace, ~"banto-review-test"),
    {ok, _} = application:ensure_all_started(kura),
    {ok, _} = application:ensure_all_started(kura_postgres),
    {ok, _} = application:ensure_all_started(gakudan),
    ok = banto_test_repo:start(),
    try
        ok = bunko_store_pgvector:uninstall(#{repo => banto_test_repo}),
        ok = banto:ensure_schema(),
        Config
    catch
        Class:Reason -> {skip, {banto_db_setup, Class, Reason}}
    end.

end_per_suite(_Config) ->
    ok.

swarm_returns_all_reviews(_Config) ->
    Diff = ~"--- a/x.erl\n+++ b/x.erl\n@@\n+f() -> ok.\n",
    {ok, Reviews} = banto_review:review(Diff, #{}),
    Agents = lists:sort([maps:get(agent, R) || R <- Reviews]),
    ?assertEqual([architecture, conventions, security, tests], Agents).

security_reviewer_catches_injection(_Config) ->
    Diff = ~"--- a/runner.erl\n+++ b/runner.erl\n@@\n+run(In) -> os:cmd(\"build \" ++ In).\n",
    {ok, Reviews} = banto_review:review(Diff, #{}),
    [#{content := Content}] = [R || #{agent := security} = R <- Reviews],
    ?assertNotEqual(nomatch, binary:match(Content, ~"command injection")).

saiten_gate_passes(_Config) ->
    %% Runs the swarm over the planted-bug dataset and gates on the scorecard.
    ?assertEqual(ok, saiten:assert_passed(saiten:run(banto_review_eval:suite()))).

saiten_emits_junit_and_no_regression(Config) ->
    Priv = ?config(priv_dir, Config),
    Junit = filename:join(Priv, "review-eval-junit.xml"),
    Baseline = filename:join(Priv, "review-eval-baseline.json"),
    application:set_env(banto, eval_junit_path, Junit),
    application:set_env(banto, eval_baseline_path, Baseline),
    try
        {ok, Scorecard} = saiten:run(banto_review_eval:suite()),
        ?assert(filelib:is_file(Junit)),
        {ok, Xml} = file:read_file(Junit),
        ?assertNotEqual(nomatch, binary:match(Xml, ~"<testsuite")),
        %% no baseline yet -> no-regression is a no-op pass
        ?assertEqual(ok, banto_review_eval:assert_no_regression()),
        %% write the current scorecard as the baseline, then it must not regress
        ok = saiten_sink_json:write(Scorecard, #{path => Baseline}),
        ?assertEqual(ok, banto_review_eval:assert_no_regression())
    after
        application:unset_env(banto, eval_junit_path),
        application:unset_env(banto, eval_baseline_path)
    end.

maintenance_report(Config) ->
    Dir = filename:join(?config(priv_dir, Config), "maint_repo"),
    ok = filelib:ensure_dir(filename:join(Dir, "x")),
    ok = file:write_file(
        filename:join(Dir, "rebar.config"),
        ~"{deps, [{kura, {git, \"u\", {tag, \"v2.0.6\"}}}, {flaky, {git, \"u\", {branch, \"main\"}}}]}.\n"
    ),
    {ok, Report} = banto_maintenance:run(Dir, #{repo => ~"maint"}),
    %% deterministic dep finding
    ?assertNotEqual(nomatch, binary:match(Report, ~"flaky (branch: main)")),
    %% doc-drift agent ran (stub docs persona)
    ?assertNotEqual(nomatch, binary:match(Report, ~"README references")).
