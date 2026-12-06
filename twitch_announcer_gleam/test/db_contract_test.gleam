import db
import decide
import envoy
import gleam/int
import gleam/list
import gleam/time/timestamp
import gleeunit/should

fn live_url() -> Result(String, Nil) {
  case
    envoy.get("PGHOST"),
    envoy.get("PGPORT"),
    envoy.get("PGUSER"),
    envoy.get("PGPASSWORD"),
    envoy.get("PGDATABASE")
  {
    Ok(host), Ok(port), Ok(user), Ok(password), Ok(database) ->
      Ok(
        "postgres://"
        <> user
        <> ":"
        <> password
        <> "@"
        <> host
        <> ":"
        <> port
        <> "/"
        <> database,
      )
    _, _, _, _, _ -> Error(Nil)
  }
}

fn with_live_rows(f: fn(List(decide.DbRow)) -> Nil) -> Nil {
  case live_url() {
    Error(_) -> Nil
    Ok(url) ->
      case db.connect(url) {
        Error(_) -> should.fail()
        Ok(conn) ->
          case db.fetch_enabled(conn) {
            Error(_) -> should.fail()
            Ok(rows) -> f(rows)
          }
      }
  }
}

pub fn db_shape_smoke_test() {
  with_live_rows(fn(rows) {
    case list.find(rows, fn(r) { r.twitch_name == "c3_smoke_alice" }) {
      Error(_) -> should.fail()
      Ok(row) -> {
        should.equal(row.discord_webhook, "https://example.invalid/c3")
        should.equal(row.announce_message, "@here alice live")
        should.equal(row.status, "offline")
      }
    }
  })
}

pub fn db_null_last_seen_empty_test() {
  with_live_rows(fn(rows) {
    case list.find(rows, fn(r) { r.twitch_name == "c3_smoke_alice" }) {
      Error(_) -> should.fail()
      Ok(row) -> should.equal(row.last_seen_online, "")
    }
  })
}

pub fn db_disabled_excluded_test() {
  with_live_rows(fn(rows) {
    list.any(rows, fn(r) { r.twitch_name == "c3_smoke_disabled" })
    |> should.equal(False)
  })
}

fn with_live_conn(f: fn(db.Conn) -> Nil) -> Nil {
  case live_url() {
    Error(_) -> Nil
    Ok(url) ->
      case db.connect(url) {
        Error(_) -> should.fail()
        Ok(conn) -> f(conn)
      }
  }
}

fn fetch_flap(conn: db.Conn) -> decide.DbRow {
  case db.fetch_enabled(conn) {
    Error(_) -> {
      should.fail()
      panic as "unreachable"
    }
    Ok(rows) ->
      case list.find(rows, fn(r) { r.twitch_name == "c3_smoke_flap" }) {
        Error(_) -> {
          should.fail()
          panic as "missing c3_smoke_flap fixture row"
        }
        Ok(row) -> row
      }
  }
}

fn assert_last_seen_recent(row: decide.DbRow, at: timestamp.Timestamp) -> Nil {
  should.not_equal(row.last_seen_online, "")
  case decide.parse_postgres_time(row.last_seen_online) {
    Error(_) -> should.fail()
    Ok(epoch) -> {
      let #(expected, _) = timestamp.to_unix_seconds_and_nanoseconds(at)
      { int.absolute_value(epoch - expected) <= 120 }
      |> should.be_true
    }
  }
}

pub fn db_mark_offline_bumps_last_seen_test() {
  with_live_conn(fn(conn) {
    let at = timestamp.system_time()
    case db.mark_status(conn, ["c3_smoke_flap"], at, db.Offline) {
      Error(_) -> should.fail()
      Ok(_) -> {
        let row = fetch_flap(conn)
        should.equal(row.status, "offline")
        assert_last_seen_recent(row, at)
      }
    }
  })
}

pub fn db_mark_online_bumps_last_seen_test() {
  with_live_conn(fn(conn) {
    let at = timestamp.system_time()
    case db.mark_status(conn, ["c3_smoke_flap"], at, db.Online) {
      Error(_) -> should.fail()
      Ok(_) -> {
        let row = fetch_flap(conn)
        should.equal(row.status, "online")
        assert_last_seen_recent(row, at)
      }
    }
    let reset = timestamp.system_time()
    case db.mark_status(conn, ["c3_smoke_flap"], reset, db.Offline) {
      Error(_) -> should.fail()
      Ok(_) -> Nil
    }
  })
}
