-- Outreach: keep the whole conversation with a founder who replied, so Swetha's queue can show it.
-- The extension saves the messages it read from LinkedIn into outreach_queue.thread:
--   [{ "who": "us" | "them" | "raw", "name": "...", "at": "...", "text": "..." }, ...]
-- Run in the SQL editor of the project it is meant for (dev first). Safe to run twice. Requires 20261110_outreach_v3.sql.

begin;

alter table outreach_queue add column if not exists thread jsonb;

create or replace function outreach_queue_patch(p_key text, p_id bigint, p_patch jsonb) returns outreach_queue
language plpgsql security definer set search_path = public as $$
declare r outreach_queue; old_stage text;
begin
  perform outreach_auth(p_key);
  select stage into old_stage from outreach_queue where id = p_id;
  if not found then raise exception 'Unknown lead'; end if;
  update outreach_queue set
    stage = case when p_patch ? 'stage' then p_patch ->> 'stage' else stage end,
    linkedin_company_url = case when p_patch ? 'linkedin_company_url' then p_patch ->> 'linkedin_company_url' else linkedin_company_url end,
    founder_name = case when p_patch ? 'founder_name' then p_patch ->> 'founder_name' else founder_name end,
    founder_title = case when p_patch ? 'founder_title' then p_patch ->> 'founder_title' else founder_title end,
    founder_url = case when p_patch ? 'founder_url' then p_patch ->> 'founder_url' else founder_url end,
    founder_candidates = case when p_patch ? 'founder_candidates' then nullif(p_patch -> 'founder_candidates', 'null'::jsonb) else founder_candidates end,
    connect_sent_at = case when p_patch ? 'connect_sent_at' then (p_patch ->> 'connect_sent_at')::timestamptz else connect_sent_at end,
    accepted_at = case when p_patch ? 'accepted_at' then (p_patch ->> 'accepted_at')::timestamptz else accepted_at end,
    dm_sent_at = case when p_patch ? 'dm_sent_at' then (p_patch ->> 'dm_sent_at')::timestamptz else dm_sent_at end,
    fu1_sent_at = case when p_patch ? 'fu1_sent_at' then (p_patch ->> 'fu1_sent_at')::timestamptz else fu1_sent_at end,
    fu2_sent_at = case when p_patch ? 'fu2_sent_at' then (p_patch ->> 'fu2_sent_at')::timestamptz else fu2_sent_at end,
    replied_at = case when p_patch ? 'replied_at' then (p_patch ->> 'replied_at')::timestamptz else replied_at end,
    verified_at = case when p_patch ? 'verified_at' then (p_patch ->> 'verified_at')::timestamptz else verified_at end,
    reply_text = case when p_patch ? 'reply_text' then p_patch ->> 'reply_text' else reply_text end,
    reply_label = case when p_patch ? 'reply_label' then p_patch ->> 'reply_label' else reply_label end,
    thread = case when p_patch ? 'thread' then nullif(p_patch -> 'thread', 'null'::jsonb) else thread end,
    hook = case when p_patch ? 'hook' then p_patch ->> 'hook' else hook end,
    flag = case when p_patch ? 'flag' then p_patch ->> 'flag' else flag end,
    already_first = case when p_patch ? 'already_first' then coalesce((p_patch ->> 'already_first')::boolean, false) else already_first end,
    round_name = case when p_patch ? 'round_name' then p_patch ->> 'round_name' else round_name end,
    round_amount = case when p_patch ? 'round_amount' then p_patch ->> 'round_amount' else round_amount end,
    lead_investor = case when p_patch ? 'lead_investor' then p_patch ->> 'lead_investor' else lead_investor end,
    investors = case when p_patch ? 'investors' then p_patch ->> 'investors' else investors end,
    description = case when p_patch ? 'description' then p_patch ->> 'description' else description end,
    last_error = case when p_patch ? 'last_error' then p_patch ->> 'last_error' else last_error end,
    attempts = attempts + case when coalesce((p_patch ->> 'bump_attempts')::boolean, false) then 1 else 0 end,
    updated_at = now()
  where id = p_id returning * into r;
  if r.stage is distinct from old_stage or (p_patch ? 'log' and coalesce(p_patch ->> 'log', '') <> '') then
    perform outreach_log(p_id, coalesce(nullif(p_patch ->> 'log', ''), 'Moved to: ' || outreach_stage_label(r.stage)));
  end if;
  return r;
end $$;

commit;
