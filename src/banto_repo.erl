-module(banto_repo).
-moduledoc "The kura repo. The pool is started by kura from the `{kura, {repos, ...}}` config.".

-behaviour(kura_repo).

-export([otp_app/0]).
-export([
    all/1,
    get/2,
    get_by/2,
    one/1,
    insert/1, insert/2,
    update/1,
    delete/1,
    update_all/2,
    delete_all/1,
    insert_all/2, insert_all/3,
    exists/1,
    reload/2,
    transaction/1,
    multi/1,
    preload/3,
    query/2
]).

-doc false.
otp_app() -> banto.

-doc false.
all(Q) -> kura_repo_worker:all(?MODULE, Q).
-doc false.
get(Schema, Id) -> kura_repo_worker:get(?MODULE, Schema, Id).
-doc false.
get_by(Schema, Clauses) -> kura_repo_worker:get_by(?MODULE, Schema, Clauses).
-doc false.
one(Q) -> kura_repo_worker:one(?MODULE, Q).
-doc false.
insert(CS) -> kura_repo_worker:insert(?MODULE, CS).
-doc false.
insert(CS, Opts) -> kura_repo_worker:insert(?MODULE, CS, Opts).
-doc false.
update(CS) -> kura_repo_worker:update(?MODULE, CS).
-doc false.
delete(CS) -> kura_repo_worker:delete(?MODULE, CS).
-doc false.
update_all(Query, Updates) -> kura_repo_worker:update_all(?MODULE, Query, Updates).
-doc false.
delete_all(Query) -> kura_repo_worker:delete_all(?MODULE, Query).
-doc false.
insert_all(Schema, Entries) -> kura_repo_worker:insert_all(?MODULE, Schema, Entries).
-doc false.
insert_all(Schema, Entries, Opts) -> kura_repo_worker:insert_all(?MODULE, Schema, Entries, Opts).
-doc false.
exists(Q) -> kura_repo_worker:exists(?MODULE, Q).
-doc false.
reload(Schema, Record) -> kura_repo_worker:reload(?MODULE, Schema, Record).
-doc false.
transaction(Fun) -> kura_repo_worker:transaction(?MODULE, Fun).
-doc false.
multi(Multi) -> kura_repo_worker:multi(?MODULE, Multi).
-doc false.
preload(Schema, Records, Assocs) -> kura_repo_worker:preload(?MODULE, Schema, Records, Assocs).
-doc false.
query(SQL, Params) -> kura_repo_worker:query(?MODULE, SQL, Params).
