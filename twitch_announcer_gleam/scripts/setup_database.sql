CREATE TABLE IF NOT EXISTS public.stream_announcer_streams (
	id int8 NOT NULL,
	created_at timestamp(6) NULL DEFAULT now(),
	enabled bool DEFAULT true NOT NULL,
	twitch_name varchar NULL,
	discord_webhook varchar NULL,
	announce_message varchar NULL,
	announced_at timestamp(6) DEFAULT '1970-01-01 00:00:00'::timestamp without time zone NOT NULL,
	status text NULL,
	last_seen_online timestamp(6) DEFAULT '1970-01-01 00:00:00'::timestamp without time zone NOT NULL,
	CONSTRAINT stream_announcer_streams_rows_csv_pkey PRIMARY KEY (id)
);

CREATE SEQUENCE IF NOT EXISTS public.stream_announcer_streams_id_seq AS bigint START WITH 1;

ALTER SEQUENCE public.stream_announcer_streams_id_seq OWNED BY public.stream_announcer_streams.id;

ALTER TABLE public.stream_announcer_streams ALTER COLUMN id SET DEFAULT nextval('public.stream_announcer_streams_id_seq');
ALTER TABLE public.stream_announcer_streams ALTER COLUMN created_at SET DEFAULT now();
