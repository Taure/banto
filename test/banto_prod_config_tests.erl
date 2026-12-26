-module(banto_prod_config_tests).

-include_lib("eunit/include/eunit.hrl").

defaults_encrypt_test() ->
    Repo = repo(#{}),
    ?assertMatch(#{ssl := true, timeout := 60000}, Repo),
    Opts = #{user => ~"banto", ssl => maps:get(ssl, Repo), timeout => maps:get(timeout, Repo)},
    ?assertEqual(ok, minato_conn:validate(Opts)).

ssl_opt_out_test() ->
    ?assertMatch(#{ssl := false}, repo(#{"BANTO_DB_SSL" => "false"})).

timeout_override_test() ->
    ?assertMatch(#{timeout := 120000}, repo(#{"BANTO_DB_TIMEOUT" => "120000"})).

repo(Overrides) ->
    Env = maps:merge(entrypoint_defaults(), Overrides),
    {ok, Src} = file:read_file("config/prod.sys.config.src"),
    Parts = re:split(Src, ~"\\$\\{([A-Z_]+)\\}", [{return, list}]),
    {ok, Tokens, _} = erl_scan:string(lists:append(substitute(Parts, Env))),
    {ok, [_ | _] = Config} = erl_parse:parse_term(Tokens),
    Kura = proplists:get_value(kura, Config),
    maps:get(banto_repo, proplists:get_value(repos, Kura)).

substitute([Text, Name | Rest], Env) ->
    [Text, maps:get(Name, Env, "1") | substitute(Rest, Env)];
substitute(Rest, _Env) ->
    Rest.

entrypoint_defaults() ->
    {ok, Script} = file:read_file("entrypoint.sh"),
    {match, Pairs} = re:run(Script, ~": \"\\$\\{([A-Z_]+):=([^}]*)\\}\"", [
        global, {capture, all_but_first, list}
    ]),
    #{Name => Value || [Name, Value] <- Pairs}.
