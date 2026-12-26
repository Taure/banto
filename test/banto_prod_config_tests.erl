-module(banto_prod_config_tests).

-include_lib("eunit/include/eunit.hrl").

bound_by_default_test() ->
    Repo = repo(#{}),
    ?assertMatch(
        #{
            ssl := true,
            ssl_options := [{verify, verify_none}],
            auth := [scram_sha_256],
            channel_binding := require,
            timeout := 60000
        },
        Repo
    ),
    ?assertEqual(ok, minato_conn:validate(conn(Repo))).

tls_off_test() ->
    Repo = repo(#{"BANTO_DB_TLS" => "off"}),
    ?assertMatch(#{ssl := false}, Repo),
    ?assertNot(maps:is_key(ssl_options, Repo)),
    ?assertEqual(ok, minato_conn:validate(conn(Repo))).

timeout_override_test() ->
    ?assertMatch(#{timeout := 120000}, repo(#{"BANTO_DB_TIMEOUT" => "120000"})).

conn(Repo) ->
    Keys = [ssl, ssl_options, auth, channel_binding, timeout],
    (maps:with(Keys, Repo))#{user => ~"banto"}.

repo(Overrides) ->
    Env0 = maps:merge(entrypoint_defaults(), Overrides),
    Env = Env0#{"BANTO_DB_TLS_OPTS" => tls_opts(maps:get("BANTO_DB_TLS", Env0))},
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

tls_opts(Mode) ->
    {ok, Script} = file:read_file("entrypoint.sh"),
    {match, [Opts]} = re:run(
        Script, "\\s" ++ Mode ++ "\\) BANTO_DB_TLS_OPTS='([^']*)'", [{capture, all_but_first, list}]
    ),
    Opts.
