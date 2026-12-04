-- The owner must confirm the number or chat before reports are sent to it: a code is sent there and typed back on the dashboard.
alter table digest_settings add column recipient_verified integer not null default 0;
alter table digest_settings add column verify_code_hash text not null default '';
alter table digest_settings add column verify_sent_at integer not null default 0;
alter table digest_settings add column verify_attempts integer not null default 0;
