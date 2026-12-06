UPDATE stream_announcer_streams SET status = 'offline', last_seen_online = $1 WHERE twitch_name = ANY($2) AND enabled IS TRUE;
