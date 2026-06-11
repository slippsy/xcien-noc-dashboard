// ─── Supabase config ─────────────────────────────────────────────────────────
// 1. Create a project at https://supabase.com (free tier is enough)
// 2. Run supabase/schema.sql in the SQL Editor of your project
// 3. Paste your values below (Project Settings → Data API):
//    - SUPABASE_URL:      "Project URL"  (looks like https://abcd1234.supabase.co)
//    - SUPABASE_ANON_KEY: "anon public" API key
//
// Leave both empty ("") and the dashboard runs with local mock data instead.
// The anon key is safe to expose in the frontend: the tables are read-only
// for anonymous users (enforced by RLS policies in schema.sql).

window.XCIEN_CONFIG = {
  SUPABASE_URL: "https://ehhfzxsabtpeqarczigf.supabase.co",
  SUPABASE_ANON_KEY: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVoaGZ6eHNhYnRwZXFhcmN6aWdmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODEyMDk0MTYsImV4cCI6MjA5Njc4NTQxNn0.qAfZ707HlN1j5F_B8W0EbTESvI78JsQTof_3HLzlc4Y",
};
