# CSC 370 · Why these 13 tables?

**The simplest explanation for class**  
Rafi has one account. He joins a match once. He can be a Contractor in round one and an Inspector in round two. In round one he buys rods from Tuli twice. That takes one membership, two participation rows and two action rows. A player, a seat in a match, a role in a round and a purchase all describe different things.

## Run the demonstration in MySQL 8.4

Create a fresh schema in Workbench and select it as default, or run these two lines first with a new name.

```sql
CREATE DATABASE corruption_class;
USE corruption_class;
```

Run 01_schema.sql once, then 02_catalog.sql. Stop here for empty matches. For the class demo run 03_example.sql once. Its final three queries show the five roles in play, two public bids and two payments adding up to 500. Rafi's bid shows a thick card without disclosing 500 in the envelope. All amounts are whole coins. The example illustrates inserts and joins. It does not transfer balances.

## From the supplied EER and schema to 3NF

### 1NF · One value per field

The EER groups project and state attributes. The original relational drawing already splits those groups into scalar fields. Keep that work. Each round has one phase and at most one news event at a time. Store three competing bids as three rows, never as a list in a round. Use one row per section and per action. The old ACTS key would reject a repeat purchase. An action ID solves that identity problem independently of normalization.

### 2NF · Use the whole candidate key

Suppose we wrote (match_id, round_no, user_id, display_name, team_no, role_id, suspicion). The key is the first three fields. Display name depends only on user_id. Team assignment depends only on match_id and user_id. Move them to player and membership. Role and suspicion depend on all three fields and stay in participation. Otherwise a name correction would require changing each round.

In USER, user_id and email are each unique by assumption. Together they form a nonminimal superkey. Use user_id as the primary key, keep email and username unique, and reference only the ID in admin and player. An email edit now touches one row. In JOINS, team_no is a value, since the same player cannot join the same match twice. Solo uses NULL.

### 3NF · Remove dependencies through other facts

With one project per map, (match_id, round_no) determines map_id and map_id determines map_name, project_type and opening_test. Store that second set once in game_map. Budget stays in game_round because the allocation can change. Likewise role_id determines the power, so participation stores only role_id. A map can exist before a match, and deleting a bid cannot erase the description of a role.

Formally, for each nontrivial dependency X determines A, X must be a superkey or A must belong to a candidate key. Under these assumptions the following determinants are all keys. No extra dependencies between non-key fields are assumed.

| Relation | What identifies one row | Facts determined |
|---|---|---|
| account | user_id, alternatively email or username | Other identifiers and creation time |
| admin / player | user_id in each | Admin level / display name |
| game_match | match_id or permanent join_code | Mode, status and start |
| team | match_id + team_no | Name and vault balance |
| membership | match_id + user_id | Team, join time, individual final score |
| game_map | map_id or map_name | Project and opening test |
| game_round | match_id + round_no or match_id + map_id | Map or round number, ruling seat, phase, news, allocation and result |
| game_role | role_id or role_name | Category and ability |
| participation | match_id + round_no + user_id | Role and end-of-round or live state |
| bid | match_id + round_no + bidder_id | Price, promise, bribe and sample |
| project_section | match_id + round_no + section_name | Current winning bidder and stage |
| game_action | action_id | Participants, round, kind, value, result, initiator suspicion change and time |

Map projects, tests and powers are descriptions that can be reused. If maps later support several projects, revisit the map assumption. Each foreign key pairs columns in the order shown on the schema sheet. Joining a participation row to its unique membership and round returns one row without multiplying it. Actions are intentionally one-to-many.

## What MySQL checks and what the game decides

* The direct match and round references still work when optional team or bidder fields are NULL. Both sides of an action must have played in that exact round. The target may be absent. One bid per bidder per round is allowed. The section points to an existing bid when awarded.
* MySQL limits round numbers to 1 through 6 and prevents repeated maps. The game schedules all six, enforces team sizes, chooses eligible bidders, keeps admin and player disjoint, restricts private fields and handles timers. An unfinished lobby may have zero rounds. No triggers or stored procedures are required.
* PLAYS became participation. Cash, stars and suspicion are snapshots, never sum them across rounds. The game saves the final individual result in membership. Sort by score descending and last suspicion ascending for Solo. Team wins use vault_cash. Derive final rank, matches played and wins from completed matches instead of maintaining player counters.
* This is a course schema for the original records plus bidding and section assignment. It stores the current award, not its history. Photos remaining and action records do not store photo files, recipes, individual items or live movement. Those are future game systems.

**Tested in temporary MySQL 8.4.4**  
The example returned 5 players, 2 bids and 500 total. A second membership for the same player, an unknown target, suspicion 101 and a repeated map were each rejected.
