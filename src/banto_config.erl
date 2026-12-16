-module(banto_config).
-moduledoc """
Reads banto's runtime configuration from the `banto` application environment,
with defaults that keep CI offline and deterministic (stub embedder + stub LLM).

| Key | Default | Meaning |
| --- | --- | --- |
| `repo` | `banto_repo` | the kura repo module backing the store |
| `namespace` | `~"banto"` | the single bunko namespace; repos are told apart by metadata |
| `embedder` | `bunko_embedder_stub` | a `bunko_embedder` ref; set `{banto_embedder, #{...}}` for real |
| `llm` | `{gakudan_llm_stub, #{}}` | a `gakudan_llm` ref; point at sekisho for real |
| `model` | `~"claude-sonnet-4-6"` | the model name sent in completions |
| `mcp_port` | `8080` | the madoguchi MCP server port |
| `mcp_ip` | `{127, 0, 0, 1}` | the address the MCP server binds; the release sets `{0, 0, 0, 0}` |
| `max_distance` | `undefined` | drop recall hits whose cosine distance exceeds this |
| `hybrid` | `true` | fuse keyword (BM25/tsvector) + vector lanes for recall |
| `embed_cache` | `true` | content-hash embedding cache on the embedder ref |
| `llm_retry` | `#{max_attempts => 3}` | wrap the LLM backend in a retry backend; `false` to disable |
| `llm_fallback` | `[]` | extra `{Mod, Opts}` backends to fall through to after the primary |
""".

-export([
    repo/0, store/0, embedder/0, llm/0, resilient_llm/0, model/0, mcp_port/0, mcp_ip/0, namespace/0
]).
-export([max_distance/0, hybrid/0, llm_retry/0, llm_fallback/0]).

-doc "The kura repo module backing the store (`repo`, default `banto_repo`).".
-spec repo() -> module().
repo() -> application:get_env(banto, repo, banto_repo).

-doc "The bunko pgvector store ref over `repo/0`.".
-spec store() -> bunko_store:ref().
store() -> {bunko_store_pgvector, #{repo => repo()}}.

-doc "The `bunko_embedder` ref (`embedder`), with the content-hash cache turned on unless `embed_cache` is `false`.".
-spec embedder() -> bunko_embedder:ref().
embedder() ->
    Ref = application:get_env(banto, embedder, bunko_embedder_stub),
    case embed_cache() of
        true -> with_cache(Ref);
        false -> Ref
    end.

embed_cache() -> application:get_env(banto, embed_cache, true).

with_cache(Mod) when is_atom(Mod) -> {Mod, #{cache => true}};
with_cache({Mod, Opts}) -> {Mod, Opts#{cache => true}}.

-doc "The raw `gakudan_llm` backend (`llm`, default the offline stub). See `resilient_llm/0` for the wrapped one.".
-spec llm() -> {module(), map()}.
llm() -> application:get_env(banto, llm, {gakudan_llm_stub, #{}}).

-doc """
The configured LLM backend wrapped for resilience: optional fallback backends
first, then a retry/backoff wrapper, so transient upstream errors do not fail an
ask or review. Set `llm_retry` to `false` and `llm_fallback` to `[]` to get the
raw backend back.
""".
-spec resilient_llm() -> {module(), map()}.
resilient_llm() ->
    with_retry(with_fallback(llm(), llm_fallback())).

with_fallback(Primary, []) ->
    Primary;
with_fallback(Primary, Backends) when is_list(Backends) ->
    {gakudan_llm_fallback, #{backends => [Primary | Backends]}}.

with_retry(Backend) ->
    case llm_retry() of
        false -> Backend;
        Opts when is_map(Opts) -> {gakudan_llm_retry, Opts#{backend => Backend}}
    end.

-doc "The model name sent in completions (`model`).".
-spec model() -> binary().
model() -> application:get_env(banto, model, ~"claude-sonnet-4-6").

-doc "The port of the madoguchi MCP HTTP server (`mcp_port`, default 8080).".
-spec mcp_port() -> pos_integer().
mcp_port() -> application:get_env(banto, mcp_port, 8080).

-doc "The address the MCP HTTP server binds (`mcp_ip`, default loopback). The MCP tools have no authentication.".
-spec mcp_ip() -> inet:ip_address().
mcp_ip() -> application:get_env(banto, mcp_ip, {127, 0, 0, 1}).

-doc "The single bunko namespace all repos are stored under (`namespace`, default `~\"banto\"`).".
-spec namespace() -> binary().
namespace() -> application:get_env(banto, namespace, ~"banto").

-doc "Cosine distance above which recall hits are dropped (`max_distance`), or `undefined` to keep all.".
-spec max_distance() -> number() | undefined.
max_distance() -> application:get_env(banto, max_distance, undefined).

-doc "Whether recall fuses the keyword and vector lanes (`hybrid`, default `true`).".
-spec hybrid() -> boolean().
hybrid() -> application:get_env(banto, hybrid, true).

-doc "Options for the retry wrapper around the LLM backend (`llm_retry`), or `false` to disable it.".
-spec llm_retry() -> map() | false.
llm_retry() -> application:get_env(banto, llm_retry, #{max_attempts => 3}).

-doc "Backends tried in order after the primary LLM fails (`llm_fallback`, default `[]`).".
-spec llm_fallback() -> [{module(), map()}].
llm_fallback() -> application:get_env(banto, llm_fallback, []).
