-module(banto_reviewer_security).
-moduledoc "Review-swarm agent: security concerns.".
-behaviour(gakudan_agent).

-export([id/0, system_prompt/0, tools/0, model/0, request_options/0]).

-doc false.
id() -> security.

-doc false.
system_prompt() ->
    ~"You are the SECURITY reviewer on a code-review swarm. Examine the diff for injection (SQL, command, path), secret/credential leakage, missing authz/authn checks, unsafe deserialization, and unvalidated external input. Use the provided repository context (ADRs, conventions) to judge what the codebase already guarantees. Return your findings as the structured object: one entry per concrete issue with severity, a short title, the file/function in `location`, and the explanation in `detail`. An empty `findings` list means no issues.".

-doc false.
tools() -> [].

-doc false.
model() -> banto_config:model().

-doc false.
request_options() -> banto_finding:request_options().
