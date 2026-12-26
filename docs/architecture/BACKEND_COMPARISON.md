# Backend Evaluation: Supabase vs. Firebase

| Criterion | Backend A: Supabase (PostgreSQL) | Backend B: Firebase (Firestore) | Verdict |
|---|---|---|---|
| **1. Security & Isolation** | PostgreSQL Row Level Security (RLS) enforces `auth.uid() = user_id` and `SECURITY DEFINER` group checks at the database engine level. | Firestore Security Rules (declarative JS-like rules), harder to express complex relational joins cleanly. | **Supabase** |
| **2. Relational Data & Integrity** | Native foreign keys, `CHECK` constraints, unique indexes, and normalized 24-table schema across sessions, quotas, rooms, and audit logs. | NoSQL document model; relational analytics & cross-collection constraints require denormalization or Cloud Functions. | **Supabase** |
| **3. Realtime Synchronization** | Built-in PostgreSQL logical replication Realtime channels for Focus Rooms & cross-device state. | Excellent real-time listeners (`onSnapshot`) with built-in offline cache. | **Tie** |
| **4. Offline-First Mobile** | Requires local persistence + sync queue (`SharedPreferences`/`SQLite` + `SyncQueueService`). | Built-in Firestore SDK offline persistence cache. | **Firebase** (native SDK), mitigated in Supabase via `SyncQueueService` |
| **5. Data Portability & Lock-In** | Standard open-source PostgreSQL (`pg_dump`, SQL migrations, portable to any cloud/self-hosted Postgres). | Proprietary Firestore document format & query semantics. | **Supabase** |
| **6. Cost Predictability** | Row/storage-based pricing; complex analytical aggregations are cheap in SQL. | Per-document read/write/delete billing can spike on analytics dashboards or leaderboards. | **Supabase** |
| **7. AI & Edge Functions** | Deno TypeScript Edge Functions + `pgvector` support for future semantic insights. | Cloud Functions (Node.js/Python) + Vertex AI extensions. | **Supabase** |
| **8. Backup & Recovery** | Point-in-time recovery (PITR) and standard SQL dumps. | Managed Firestore export/import to GCS buckets. | **Supabase** |

## Decision
**Supabase** is selected as the primary backend because FOCUS HQ relies heavily on **relational integrity** (24 normalized tables), **strict per-user & group RLS isolation**, **SQL-based analytics aggregations**, **server-validated leaderboard/XP Edge Functions**, and **zero vendor lock-in** for user data export and compliance.
