import automata as a
import gleam/bit_array
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string
import gleam/time/calendar
import gleeunit/should

// ============================================================
// Fixtures
// ============================================================

const minimal_ics =
  "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//test//EN\r\nBEGIN:VEVENT\r\nUID:abc@test\r\nDTSTAMP:20260511T000000Z\r\nDTSTART:20260511T130000\r\nSUMMARY:Coffee\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"

const recurrence_ics =
  "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//test//recurrence//EN\r\nBEGIN:VEVENT\r\nUID:rec@test\r\nDTSTAMP:20260101T000000Z\r\nDTSTART:20260105T090000\r\nSUMMARY:Standup\r\nRRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR;COUNT=10\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"

const alarm_ics =
  "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//test//alarm//EN\r\nBEGIN:VEVENT\r\nUID:alm@test\r\nDTSTAMP:20260301T000000Z\r\nDTSTART:20260301T140000\r\nSUMMARY:Dentist\r\nBEGIN:VALARM\r\nACTION:DISPLAY\r\nTRIGGER:-PT15M\r\nDESCRIPTION:Reminder\r\nEND:VALARM\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"

const todo_ics =
  "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//test//todo//EN\r\nBEGIN:VTODO\r\nUID:todo1@test\r\nDTSTAMP:20260401T000000Z\r\nDUE:20260415T170000\r\nSUMMARY:File taxes\r\nSTATUS:NEEDS-ACTION\r\nPRIORITY:1\r\nPERCENT-COMPLETE:25\r\nEND:VTODO\r\nEND:VCALENDAR\r\n"

const apple_export_ics =
  "BEGIN:VCALENDAR\nVERSION:2.0\nPRODID:-//Apple Inc.//macOS 14.0//EN\nCALSCALE:GREGORIAN\nBEGIN:VEVENT\nUID:apple-event-1@icloud\nDTSTAMP:20260201T120000Z\nDTSTART:20260210T090000\nDTEND:20260210T100000\nSUMMARY:Team sync\nX-APPLE-CALENDAR-COLOR:#FF2968\nEND:VEVENT\nEND:VCALENDAR\n"

const google_export_ics =
  "BEGIN:VCALENDAR\r\nPRODID:-//Google Inc//Google Calendar 70.9054//EN\r\nVERSION:2.0\r\nCALSCALE:GREGORIAN\r\nMETHOD:PUBLISH\r\nBEGIN:VTIMEZONE\r\nTZID:Asia/Tokyo\r\nBEGIN:STANDARD\r\nDTSTART:19700101T000000\r\nTZOFFSETFROM:+0900\r\nTZOFFSETTO:+0900\r\nTZNAME:JST\r\nEND:STANDARD\r\nEND:VTIMEZONE\r\nBEGIN:VEVENT\r\nDTSTART;TZID=Asia/Tokyo:20260620T100000\r\nDTEND;TZID=Asia/Tokyo:20260620T110000\r\nRRULE:FREQ=WEEKLY;BYDAY=MO\r\nDTSTAMP:20260601T000000Z\r\nUID:google-event-1@google.com\r\nATTENDEE:mailto:alice@example.com\r\nSUMMARY:Weekly review\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"

const outlook_export_ics =
  "BEGIN:VCALENDAR\r\nMETHOD:PUBLISH\r\nPRODID:Microsoft Exchange Server 2010\r\nVERSION:2.0\r\nBEGIN:VEVENT\r\nUID:outlook-event-1@outlook\r\nDTSTAMP:20260315T080000Z\r\nDTSTART:20260320T130000Z\r\nDTEND:20260320T140000Z\r\nSUMMARY:Quarterly planning\r\nORGANIZER:mailto:boss@example.com\r\nSEQUENCE:2\r\nTRANSP:OPAQUE\r\nSTATUS:CONFIRMED\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"

const nextcloud_export_ics =
  "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//IDN nextcloud.com//Calendar app 4.0.0//EN\r\nBEGIN:VEVENT\r\nCREATED:20260101T100000Z\r\nDTSTAMP:20260105T120000Z\r\nLAST-MODIFIED:20260105T120000Z\r\nUID:nextcloud-event-1@nextcloud\r\nSUMMARY:Lunch with team\r\nDTSTART:20260110T120000\r\nDTEND:20260110T130000\r\nLOCATION:Cafeteria\r\nDESCRIPTION:Monthly catch-up\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"

// ============================================================
// Original smoke test (preserved)
// ============================================================

pub fn parse_and_validate_minimal_test() {
  let assert Ok(raw) = a.ical_parse_raw(minimal_ics)
  let assert Ok(cal) = a.ical_validate(raw)

  a.ical_version(cal) |> should.equal("2.0")
  a.ical_product_id(cal) |> should.equal("-//test//EN")

  let assert [event] = a.ical_events(cal)
  a.ical_event_uid(event) |> should.equal("abc@test")
  a.ical_event_summary(event) |> should.equal(Some("Coffee"))
}

// ============================================================
// Parsing correctness
// ============================================================

pub fn parse_empty_input_returns_error_test() {
  a.ical_parse("") |> should.equal(Error(a.IcalEmptyInputError))
}

pub fn parse_minimal_calendar_test() {
  let assert Ok(cal) = a.ical_parse(minimal_ics)
  a.ical_version(cal) |> should.equal("2.0")
  a.ical_product_id(cal) |> should.equal("-//test//EN")
  a.ical_events(cal) |> list.length |> should.equal(1)
}

pub fn parse_missing_version_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  a.ical_parse(ics) |> should.equal(Error(a.IcalMissingVersion))
}

pub fn parse_missing_prodid_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  a.ical_parse(ics) |> should.equal(Error(a.IcalMissingProductId))
}

pub fn parse_unmatched_begin_test() {
  let ics = "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\n"
  case a.ical_parse(ics) {
    Error(a.IcalMismatchedBlock(begin: "VCALENDAR", ..)) -> Nil
    other -> {
      other
      |> should.equal(Error(a.IcalMismatchedBlock("VCALENDAR", "<eof>", 1)))
      Nil
    }
  }
}

pub fn parse_unmatched_end_test() {
  let ics =
    "BEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nEND:VEVENT\r\n"
  case a.ical_parse(ics) {
    Error(_) -> Nil
    Ok(_) -> should.fail()
  }
}

pub fn parse_nested_valarm_test() {
  let assert Ok(cal) = a.ical_parse(alarm_ics)
  let assert [event] = a.ical_events(cal)
  let assert [alarm] = a.ical_event_alarms(event)
  a.ical_alarm_action(alarm) |> should.equal("DISPLAY")
  a.ical_alarm_trigger(alarm) |> should.equal("-PT15M")
  a.ical_alarm_description(alarm) |> should.equal(Some("Reminder"))
}

pub fn parse_unknown_component_preserved_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:X-CUSTOM\r\nX-FIELD:hello\r\nEND:X-CUSTOM\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [unknown] = a.ical_unknown_components(cal)
  let a.IcalUnknownComponent(kind: kind, ..) = unknown
  kind |> should.equal("X-CUSTOM")
}

pub fn parse_case_insensitive_property_names_test() {
  let ics =
    "begin:vcalendar\r\nversion:2.0\r\nprodid:-//x//EN\r\nbegin:vevent\r\nuid:u@x\r\ndtstamp:20260101T000000Z\r\nsummary:Hi\r\nend:vevent\r\nend:vcalendar\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_summary(event) |> should.equal(Some("Hi"))
}

pub fn parse_case_insensitive_parameter_names_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u@x\r\nDTSTAMP:20260101T000000Z\r\ndtstart;tzid=Asia/Tokyo:20260101T090000\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_dtstart_tzid(event) |> should.equal(Some("Asia/Tokyo"))
}

pub fn parse_quoted_parameter_value_with_comma_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u@x\r\nDTSTAMP:20260101T000000Z\r\nDTSTART;TZID=\"Asia/Tokyo,Standard\":20260101T090000\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_dtstart_tzid(event) |> should.equal(Some("Asia/Tokyo,Standard"))
}

pub fn parse_long_folded_summary_test() {
  let line1 = "SUMMARY:This is a very long summary that spans"
  let line2 = " across multiple physical lines via the §3.1 fold mechanism"
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u@x\r\nDTSTAMP:20260101T000000Z\r\n"
    <> line1
    <> "\r\n"
    <> line2
    <> "\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  case a.ical_event_summary(event) {
    Some(s) -> {
      string.contains(s, "very long summary") |> should.equal(True)
      string.contains(s, "fold mechanism") |> should.equal(True)
    }
    None -> should.fail()
  }
}

pub fn parse_lf_only_line_endings_test() {
  let lf_input = string.replace(minimal_ics, "\r\n", "\n")
  let assert Ok(cal) = a.ical_parse(lf_input)
  a.ical_version(cal) |> should.equal("2.0")
}

pub fn parse_bom_tolerated_test() {
  let bom_input = "\u{FEFF}" <> minimal_ics
  let assert Ok(cal) = a.ical_parse(bom_input)
  a.ical_version(cal) |> should.equal("2.0")
}

// ============================================================
// Escape handling
// ============================================================

pub fn escape_backslash_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nSUMMARY:back\\\\slash\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_summary(event) |> should.equal(Some("back\\slash"))
}

pub fn escape_comma_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nSUMMARY:a\\,b\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_summary(event) |> should.equal(Some("a,b"))
}

pub fn escape_semicolon_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nSUMMARY:a\\;b\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_summary(event) |> should.equal(Some("a;b"))
}

pub fn escape_newline_lower_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nSUMMARY:a\\nb\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_summary(event) |> should.equal(Some("a\nb"))
}

pub fn escape_newline_upper_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nSUMMARY:a\\Nb\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_summary(event) |> should.equal(Some("a\nb"))
}

pub fn escape_applied_to_location_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nLOCATION:Tokyo\\, Japan\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_location(event) |> should.equal(Some("Tokyo, Japan"))
}

pub fn escape_not_applied_to_uri_test() {
  // URLs contain ; in some cases; we don't unescape URL.
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\nURL:https://example.com/path\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(ics)
  let assert [event] = a.ical_events(cal)
  a.ical_event_url(event) |> should.equal(Some("https://example.com/path"))
}

// ============================================================
// RRULE composition
// ============================================================

pub fn rrule_returned_as_raw_test() {
  let assert Ok(cal) = a.ical_parse(recurrence_ics)
  let assert [event] = a.ical_events(cal)
  case a.ical_event_rrule(event) {
    Some(_raw) -> Nil
    None -> should.fail()
  }
}

pub fn rrule_pipes_to_validator_test() {
  let assert Ok(cal) = a.ical_parse(recurrence_ics)
  let assert [event] = a.ical_events(cal)
  let assert Some(raw) = a.ical_event_rrule(event)
  case a.rrule_validate(raw: raw) {
    Ok(_spec) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn rrule_duplicate_rejected_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:dup@x\r\nDTSTAMP:20260101T000000Z\r\nRRULE:FREQ=DAILY\r\nRRULE:FREQ=WEEKLY\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  case a.ical_parse(ics) {
    Error(a.IcalDuplicateRRule(component_uid: "dup@x")) -> Nil
    other -> {
      other
      |> should.equal(Error(a.IcalDuplicateRRule(component_uid: "dup@x")))
      Nil
    }
  }
}

// ============================================================
// Round-trip stability
// ============================================================

fn round_trip_preserves_event_count(input: String) -> Nil {
  let assert Ok(cal1) = a.ical_parse(input)
  let encoded = encode_calendar(cal1)
  let assert Ok(cal2) = a.ical_parse(encoded)
  list.length(a.ical_events(cal1))
  |> should.equal(list.length(a.ical_events(cal2)))
}

pub fn round_trip_minimal_test() {
  round_trip_preserves_event_count(minimal_ics)
}

pub fn round_trip_recurrence_test() {
  let assert Ok(cal1) = a.ical_parse(recurrence_ics)
  let encoded = encode_calendar(cal1)
  let assert Ok(cal2) = a.ical_parse(encoded)
  let assert [e1] = a.ical_events(cal1)
  let assert [e2] = a.ical_events(cal2)
  a.ical_event_rrule(e1) |> should.equal(a.ical_event_rrule(e2))
}

pub fn round_trip_todo_test() {
  let assert Ok(cal1) = a.ical_parse(todo_ics)
  let encoded = encode_calendar(cal1)
  let assert Ok(cal2) = a.ical_parse(encoded)
  let assert [t1] = a.ical_todos(cal1)
  let assert [t2] = a.ical_todos(cal2)
  a.ical_todo_uid(t1) |> should.equal(a.ical_todo_uid(t2))
  a.ical_todo_summary(t1) |> should.equal(a.ical_todo_summary(t2))
  a.ical_todo_priority(t1) |> should.equal(a.ical_todo_priority(t2))
}

pub fn round_trip_alarm_test() {
  let assert Ok(cal1) = a.ical_parse(alarm_ics)
  let encoded = encode_calendar(cal1)
  let assert Ok(cal2) = a.ical_parse(encoded)
  let assert [e1] = a.ical_events(cal1)
  let assert [e2] = a.ical_events(cal2)
  let assert [a1] = a.ical_event_alarms(e1)
  let assert [a2] = a.ical_event_alarms(e2)
  a.ical_alarm_action(a1) |> should.equal(a.ical_alarm_action(a2))
  a.ical_alarm_trigger(a1) |> should.equal(a.ical_alarm_trigger(a2))
}

pub fn round_trip_google_test() {
  let assert Ok(cal1) = a.ical_parse(google_export_ics)
  let encoded = encode_calendar(cal1)
  let assert Ok(cal2) = a.ical_parse(encoded)
  list.length(a.ical_events(cal1))
  |> should.equal(list.length(a.ical_events(cal2)))
  list.length(a.ical_timezones(cal1))
  |> should.equal(list.length(a.ical_timezones(cal2)))
}

pub fn round_trip_apple_test() {
  round_trip_preserves_event_count(apple_export_ics)
}

pub fn round_trip_outlook_test() {
  let assert Ok(cal1) = a.ical_parse(outlook_export_ics)
  let encoded = encode_calendar(cal1)
  let assert Ok(cal2) = a.ical_parse(encoded)
  a.ical_method(cal1) |> should.equal(a.ical_method(cal2))
}

pub fn round_trip_nextcloud_test() {
  round_trip_preserves_event_count(nextcloud_export_ics)
}

// ============================================================
// Emit format compliance
// ============================================================

pub fn emit_no_line_exceeds_75_octets_test() {
  let long_summary = string.repeat("a", 200)
  let assert Ok(start_dt) =
    make_checked_datetime(
      year: 2026,
      month: 5,
      day: 11,
      hour: 9,
      minute: 0,
      second: 0,
    )
  let cal =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_event(
      a.ical_new_event(uid: "long@x", dtstamp: start_dt)
      |> a.ical_with_summary(long_summary),
    )
  let encoded = encode_calendar(cal)
  let lines = string.split(encoded, "\r\n")
  list.each(lines, fn(line) {
    // 75 octet limit is on the raw bytes pre-CRLF; ASCII char count == bytes
    case bit_array.byte_size(bit_array.from_string(line)) > 75 {
      True -> should.fail()
      False -> Nil
    }
  })
}

pub fn emit_uses_crlf_test() {
  let assert Ok(cal) = a.ical_parse(minimal_ics)
  let encoded = encode_calendar(cal)
  string.contains(encoded, "\r\n") |> should.equal(True)
}

pub fn emit_escapes_text_specials_test() {
  let assert Ok(start_dt) =
    make_checked_datetime(
      year: 2026,
      month: 5,
      day: 11,
      hour: 9,
      minute: 0,
      second: 0,
    )
  let cal =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_event(
      a.ical_new_event(uid: "esc@x", dtstamp: start_dt)
      |> a.ical_with_summary("a,b;c\nd"),
    )
  let encoded = encode_calendar(cal)
  string.contains(encoded, "a\\,b\\;c\\nd") |> should.equal(True)
}

// ============================================================
// Real-world fixture parsing
// ============================================================

pub fn fixture_minimal_parses_test() {
  case a.ical_parse(minimal_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn fixture_recurrence_parses_test() {
  case a.ical_parse(recurrence_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn fixture_todo_parses_test() {
  case a.ical_parse(todo_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn fixture_alarm_parses_test() {
  case a.ical_parse(alarm_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn fixture_google_parses_test() {
  case a.ical_parse(google_export_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn fixture_apple_parses_test() {
  case a.ical_parse(apple_export_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn fixture_outlook_parses_test() {
  case a.ical_parse(outlook_export_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

pub fn fixture_nextcloud_parses_test() {
  case a.ical_parse(nextcloud_export_ics) {
    Ok(_) -> Nil
    Error(_) -> should.fail()
  }
}

// ============================================================
// Error reporting
// ============================================================

pub fn error_carries_line_number_test() {
  // Malformed property: missing colon (and not BEGIN/END marker) on line 3.
  let ics = "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nNOCOLONHERE\r\nEND:VCALENDAR\r\n"
  case a.ical_parse(ics) {
    Error(a.IcalMalformedProperty(line: ln, ..)) -> {
      ln |> should.equal(3)
    }
    other -> {
      other
      |> should.equal(Error(a.IcalMalformedProperty(3, "NOCOLONHERE")))
      Nil
    }
  }
}

pub fn error_carries_raw_text_test() {
  let ics =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\nUID:u\r\nDTSTAMP:not-a-date\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  case a.ical_parse(ics) {
    Error(a.IcalInvalidDateTime(name: "DTSTAMP", raw: "not-a-date")) -> Nil
    other -> {
      other
      |> should.equal(Error(a.IcalInvalidDateTime("DTSTAMP", "not-a-date")))
      Nil
    }
  }
}

// ============================================================
// Internal helpers (emitter)
// ============================================================

pub fn fold_line_short_returns_single_test() {
  old_ical_emitter_fold_line("hello") |> should.equal(["hello"])
}

pub fn fold_line_long_folds_test() {
  let long = string.repeat("a", 200)
  let folded = old_ical_emitter_fold_line(long)
  list.length(folded) |> { fn(n) { n > 1 } } |> should.equal(True)
  list.each(folded, fn(line) {
    case bit_array.byte_size(bit_array.from_string(line)) > 75 {
      True -> should.fail()
      False -> Nil
    }
  })
}

pub fn escape_text_round_trip_test() {
  let s = "comma,semi;back\\nl\nnormal"
  let escaped = old_ical_emitter_escape_text(s)
  // We can't directly call validator.unescape_text but we can verify the
  // escaped string parses back through a round trip via SUMMARY.
  let assert Ok(start_dt) =
    make_checked_datetime(
      year: 2026,
      month: 5,
      day: 11,
      hour: 9,
      minute: 0,
      second: 0,
    )
  let cal =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_event(
      a.ical_new_event(uid: "esc@x", dtstamp: start_dt)
      |> a.ical_with_summary(s),
    )
  let encoded = encode_calendar(cal)
  string.contains(encoded, escaped) |> should.equal(True)
  let assert Ok(cal2) = a.ical_parse(encoded)
  let assert [e2] = a.ical_events(cal2)
  a.ical_event_summary(e2) |> should.equal(Some(s))
}

// ============================================================
// UTC marker preservation (RFC 5545 §3.3.5 FORM #2)
// ============================================================

const utc_event_ics =
  "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//test//EN\r\nBEGIN:VEVENT\r\nUID:utc@test\r\nDTSTAMP:20240101T120000Z\r\nDTSTART:20240615T090000Z\r\nDTEND:20240615T100000Z\r\nSUMMARY:Meeting\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"

pub fn encode_preserves_z_marker_on_dtstamp_test() {
  let body = utc_event_ics
  let assert Ok(cal) = a.ical_parse(body)
  let encoded = encode_calendar(cal)
  // Every emitted DATE-TIME line should keep its Z suffix.
  string.contains(encoded, "DTSTAMP:20240101T120000Z") |> should.equal(True)
  string.contains(encoded, "DTSTART:20240615T090000Z") |> should.equal(True)
  string.contains(encoded, "DTEND:20240615T100000Z") |> should.equal(True)
}

pub fn encode_keeps_no_z_under_tzid_test() {
  // When DTSTART carries TZID, the value is FORM #3 (local time anchored
  // to a named zone) and MUST NOT have a Z suffix.
  let assert Ok(cal) = a.ical_parse(google_export_ics)
  let encoded = encode_calendar(cal)
  // Should emit DTSTART;TZID=Asia/Tokyo:20260620T100000 (no Z)
  string.contains(encoded, "DTSTART;TZID=Asia/Tokyo:20260620T100000")
  |> should.equal(True)
  // ... but DTSTAMP (which has no TZID) should keep its Z
  string.contains(encoded, "DTSTAMP:20260601T000000Z") |> should.equal(True)
}

pub fn encode_preserves_z_on_created_and_last_modified_test() {
  let assert Ok(cal) = a.ical_parse(nextcloud_export_ics)
  let encoded = encode_calendar(cal)
  string.contains(encoded, "CREATED:20260101T100000Z") |> should.equal(True)
  string.contains(encoded, "LAST-MODIFIED:20260105T120000Z")
  |> should.equal(True)
}

// ============================================================
// Component order
// ============================================================

fn stamp() -> a.DateTime {
  make_datetime(year: 2026, month: 5, day: 11, hour: 9, minute: 0, second: 0)
}

pub fn add_component_keeps_insertion_order_test() {
  let cal =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_event(a.ical_new_event(uid: "e1", dtstamp: stamp()))
    |> a.ical_add_todo(a.ical_new_todo(uid: "t1", dtstamp: stamp()))
    |> a.ical_add_event(a.ical_new_event(uid: "e2", dtstamp: stamp()))
    |> a.ical_add_todo(a.ical_new_todo(uid: "t2", dtstamp: stamp()))
    |> a.ical_add_event(a.ical_new_event(uid: "e3", dtstamp: stamp()))

  list.map(a.ical_events(cal), a.ical_event_uid)
  |> should.equal(["e1", "e2", "e3"])
  list.map(a.ical_todos(cal), a.ical_todo_uid) |> should.equal(["t1", "t2"])

  let assert Ok(decoded) = a.ical_parse(encode_calendar(cal))
  list.map(a.ical_events(decoded), a.ical_event_uid)
  |> should.equal(["e1", "e2", "e3"])
  decoded |> should.equal(cal)
}

pub fn add_many_events_keeps_order_test() {
  let cal =
    list.fold(
      list.repeat(Nil, 3000),
      #(a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN"), 0),
      fn(acc, _) {
        let #(cal, n) = acc
        #(
          a.ical_add_event(
            cal,
            a.ical_new_event(uid: "e" <> int.to_string(n), dtstamp: stamp()),
          ),
          n + 1,
        )
      },
    ).0
  let uids = list.map(a.ical_events(cal), a.ical_event_uid)
  list.length(uids) |> should.equal(3000)
  list.first(uids) |> should.equal(Ok("e0"))
  list.last(uids) |> should.equal(Ok("e2999"))
}

// ============================================================
// Round trip of value forms and parameters
// ============================================================

fn wrap_event(lines: List(String)) -> String {
  string.join(
    list.flatten([
      [
        "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//x//EN", "BEGIN:VEVENT",
        "UID:u@x", "DTSTAMP:20260101T000000Z",
      ],
      lines,
      ["END:VEVENT", "END:VCALENDAR", ""],
    ]),
    "\r\n",
  )
}

fn encoded_lines(input: String) -> List(String) {
  let assert Ok(cal) = a.ical_parse(input)
  string.split(encode_calendar(cal), "\r\n")
}

pub fn encode_keeps_floating_datetime_test() {
  // DTSTART without Z is floating local time; adding Z would move it
  // to UTC.
  let lines = encoded_lines(minimal_ics)
  list.contains(lines, "DTSTART:20260511T130000") |> should.equal(True)
  list.contains(lines, "DTSTART:20260511T130000Z") |> should.equal(False)
}

pub fn encode_keeps_utc_datetime_test() {
  encoded_lines(outlook_export_ics)
  |> list.contains("DTSTART:20260320T130000Z")
  |> should.equal(True)
}

pub fn encode_keeps_date_value_test() {
  let lines =
    encoded_lines(
      wrap_event(["DTSTART;VALUE=DATE:20260101", "DTEND;VALUE=DATE:20260102"]),
    )
  list.contains(lines, "DTSTART;VALUE=DATE:20260101") |> should.equal(True)
  list.contains(lines, "DTEND;VALUE=DATE:20260102") |> should.equal(True)
}

pub fn encode_keeps_date_list_test() {
  encoded_lines(
    wrap_event([
      "DTSTART;VALUE=DATE:20260101", "RDATE;VALUE=DATE:20260105,20260106",
      "EXDATE;VALUE=DATE:20260108",
    ]),
  )
  |> list.filter(fn(line) {
    string.starts_with(line, "RDATE") || string.starts_with(line, "EXDATE")
  })
  |> should.equal([
    "RDATE;VALUE=DATE:20260105,20260106", "EXDATE;VALUE=DATE:20260108",
  ])
}

pub fn encode_keeps_property_parameters_test() {
  let lines =
    encoded_lines(
      wrap_event([
        "DTSTART:20260511T130000Z", "ORGANIZER;CN=\"Doe, John: Jr\":mailto:j@x",
        "SUMMARY;LANGUAGE=de:Kaffee",
      ]),
    )
  list.contains(lines, "ORGANIZER;CN=\"Doe, John: Jr\":mailto:j@x")
  |> should.equal(True)
  list.contains(lines, "SUMMARY;LANGUAGE=de:Kaffee") |> should.equal(True)
}

pub fn encode_keeps_todo_tzid_test() {
  let input =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VTODO\r\nUID:t@x\r\nDTSTAMP:20260101T000000Z\r\nDUE;TZID=Asia/Tokyo:20260415T170000\r\nEND:VTODO\r\nEND:VCALENDAR\r\n"
  encoded_lines(input)
  |> list.contains("DUE;TZID=Asia/Tokyo:20260415T170000")
  |> should.equal(True)
}

pub fn encode_keeps_alarm_trigger_parameters_test() {
  encoded_lines(
    wrap_event([
      "BEGIN:VALARM", "ACTION:DISPLAY", "TRIGGER;RELATED=END:-PT5M",
      "DESCRIPTION:Soon", "END:VALARM",
    ]),
  )
  |> list.contains("TRIGGER;RELATED=END:-PT5M")
  |> should.equal(True)
}

pub fn setter_replaces_parsed_value_form_test() {
  // A new value from a setter has no form of its own, so it is written
  // as UTC like any built value.
  let assert Ok(cal) = a.ical_parse(wrap_event(["DTSTART;VALUE=DATE:20260101"]))
  let assert [event] = a.ical_events(cal)
  let moved =
    a.ical_with_dtstart(
      event,
      make_datetime(year: 2026, month: 1, day: 2, hour: 9, minute: 0, second: 0),
    )
  let out =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_event(moved)
    |> encode_calendar
  string.contains(out, "DTSTART:20260102T090000Z\r\n") |> should.equal(True)
}

pub fn duplicate_single_valued_property_keeps_first_test() {
  // RFC 5545 allows DTSTART once; a second one is ignored, both in the
  // model and in the encoded output.
  let input =
    wrap_event(["DTSTART:20260511T130000", "DTSTART:20270101T000000Z"])
  let assert Ok(cal) = a.ical_parse(input)
  let assert [event] = a.ical_events(cal)
  a.ical_event_dtstart(event)
  |> should.equal(
    Some(make_datetime(
      year: 2026,
      month: 5,
      day: 11,
      hour: 13,
      minute: 0,
      second: 0,
    )),
  )
  encoded_lines(input)
  |> list.filter(fn(line) { string.starts_with(line, "DTSTART") })
  |> should.equal(["DTSTART:20260511T130000"])
}

fn encode_events(events: List(a.IcalEvent)) -> List(String) {
  list.fold(
    events,
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN"),
    a.ical_add_event,
  )
  |> encode_calendar
  |> string.split("\r\n")
}

fn starting_with(lines: List(String), prefix: String) -> List(String) {
  list.filter(lines, string.starts_with(_, prefix))
}

pub fn added_rdate_is_written_as_utc_test() {
  // The parsed RDATE line is a DATE; a value added later is a UTC
  // DATE-TIME and must not take the parsed line's form.
  let assert Ok(cal) =
    a.ical_parse(
      wrap_event([
        "DTSTART;VALUE=DATE:20260101", "RDATE;VALUE=DATE:20260105",
        "EXDATE;TZID=Asia/Tokyo:20260108T090000",
      ]),
    )
  let assert [event] = a.ical_events(cal)
  let lines =
    event
    |> a.ical_add_rdate(make_datetime(
      year: 2026,
      month: 1,
      day: 7,
      hour: 9,
      minute: 0,
      second: 0,
    ))
    |> a.ical_add_exdate(make_datetime(
      year: 2026,
      month: 1,
      day: 9,
      hour: 9,
      minute: 0,
      second: 0,
    ))
    |> list.wrap
    |> encode_events
  starting_with(lines, "RDATE")
  |> should.equal(["RDATE;VALUE=DATE:20260105", "RDATE:20260107T090000Z"])
  starting_with(lines, "EXDATE")
  |> should.equal([
    "EXDATE;TZID=Asia/Tokyo:20260108T090000", "EXDATE:20260109T090000Z",
  ])
}

pub fn added_todo_rdate_is_written_as_utc_test() {
  let input =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VTODO\r\nUID:t@x\r\nDTSTAMP:20260101T000000Z\r\nRDATE;VALUE=DATE:20260105\r\nEXDATE;VALUE=DATE:20260106\r\nEND:VTODO\r\nEND:VCALENDAR\r\n"
  let assert Ok(cal) = a.ical_parse(input)
  let assert [t] = a.ical_todos(cal)
  let updated =
    t
    |> a.ical_add_todo_rdate(make_datetime(
      year: 2026,
      month: 1,
      day: 7,
      hour: 9,
      minute: 0,
      second: 0,
    ))
    |> a.ical_add_todo_exdate(make_datetime(
      year: 2026,
      month: 1,
      day: 8,
      hour: 9,
      minute: 0,
      second: 0,
    ))
  let lines =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_todo(updated)
    |> encode_calendar
    |> string.split("\r\n")
  starting_with(lines, "RDATE")
  |> should.equal(["RDATE;VALUE=DATE:20260105", "RDATE:20260107T090000Z"])
  starting_with(lines, "EXDATE")
  |> should.equal(["EXDATE;VALUE=DATE:20260106", "EXDATE:20260108T090000Z"])
}

pub fn date_list_lines_keep_their_own_forms_test() {
  let lines =
    encoded_lines(
      wrap_event([
        "DTSTART:20260101T090000Z", "RDATE;VALUE=DATE:20260105,20260106",
        "RDATE;TZID=Asia/Tokyo:20260107T090000", "RDATE:20260108T090000Z",
      ]),
    )
  starting_with(lines, "RDATE")
  |> should.equal([
    "RDATE;VALUE=DATE:20260105,20260106",
    "RDATE;TZID=Asia/Tokyo:20260107T090000", "RDATE:20260108T090000Z",
  ])
}

pub fn date_without_value_parameter_stays_a_date_test() {
  // An 8-digit value is a DATE even without VALUE=DATE.
  let lines = encoded_lines(wrap_event(["DTSTART:20250101"]))
  starting_with(lines, "DTSTART") |> should.equal(["DTSTART:20250101"])
}

pub fn moving_date_dtstart_also_resets_dtend_test() {
  // DTSTART and DTEND must have the same value type, so replacing a DATE
  // DTSTART with a DATE-TIME also writes DTEND as a DATE-TIME.
  let assert Ok(cal) =
    a.ical_parse(
      wrap_event(["DTSTART;VALUE=DATE:20260101", "DTEND;VALUE=DATE:20260102"]),
    )
  let assert [event] = a.ical_events(cal)
  let lines =
    event
    |> a.ical_with_dtstart(make_datetime(
      year: 2026,
      month: 1,
      day: 1,
      hour: 9,
      minute: 0,
      second: 0,
    ))
    |> list.wrap
    |> encode_events
  starting_with(lines, "DTSTART") |> should.equal(["DTSTART:20260101T090000Z"])
  starting_with(lines, "DTEND") |> should.equal(["DTEND:20260102T000000Z"])
}

fn wrap_component(kind: String, lines: List(String)) -> String {
  wrap_event(lines)
  |> string.replace("VEVENT", kind)
}

pub fn repeated_properties_keep_parameters_per_value_test() {
  let attendees = [
    "ATTENDEE;CN=Alice;PARTSTAT=ACCEPTED:mailto:a@x",
    "ATTENDEE;CN=Bob;PARTSTAT=DECLINED:mailto:b@x",
    "ATTENDEE:mailto:c@x",
  ]
  ["VEVENT", "VFREEBUSY", "VALARM"]
  |> list.each(fn(kind) {
    let lines = list.append(["ACTION:EMAIL", "TRIGGER:-PT5M"], attendees)
    let input = case kind {
      "VALARM" ->
        wrap_event(list.append(["BEGIN:VALARM", ..lines], ["END:VALARM"]))
      _ -> wrap_component(kind, lines)
    }
    encoded_lines(input)
    |> starting_with("ATTENDEE")
    |> should.equal(attendees)
  })
}

pub fn freebusy_lines_keep_their_busy_types_test() {
  let periods = [
    "FREEBUSY;FBTYPE=FREE:20260101T090000Z/20260101T100000Z",
    "FREEBUSY;FBTYPE=BUSY-TENTATIVE:20260102T090000Z/PT1H",
    "FREEBUSY:20260103T090000Z/PT1H",
  ]
  wrap_component("VFREEBUSY", periods)
  |> encoded_lines
  |> starting_with("FREEBUSY")
  |> should.equal(periods)
}

pub fn category_lines_keep_their_languages_test() {
  let categories = [
    "CATEGORIES;LANGUAGE=en:Work,Home\\, office",
    "CATEGORIES;LANGUAGE=de:Arbeit",
    "CATEGORIES:Travel",
  ]
  ["VEVENT", "VTODO", "VJOURNAL"]
  |> list.each(fn(kind) {
    wrap_component(kind, categories)
    |> encoded_lines
    |> starting_with("CATEGORIES")
    |> should.equal(categories)
  })
}

pub fn appended_properties_do_not_inherit_parsed_parameters_test() {
  let assert Ok(cal) =
    a.ical_parse(
      wrap_event([
        "ATTENDEE;CN=Alice:mailto:a@x", "CATEGORIES;LANGUAGE=de:Arbeit",
      ]),
    )
  let assert [event] = a.ical_events(cal)
  let lines =
    event
    |> a.ical_add_attendee("mailto:b@x")
    |> a.ical_add_category("Work")
    |> list.wrap
    |> encode_events
  starting_with(lines, "ATTENDEE")
  |> should.equal(["ATTENDEE;CN=Alice:mailto:a@x", "ATTENDEE:mailto:b@x"])
  starting_with(lines, "CATEGORIES")
  |> should.equal(["CATEGORIES;LANGUAGE=de:Arbeit", "CATEGORIES:Work"])
}

pub fn event_setters_clear_replaced_property_parameters_test() {
  let assert Ok(cal) =
    a.ical_parse(
      wrap_event([
        "SUMMARY;LANGUAGE=de:Alt", "DESCRIPTION;LANGUAGE=de:Alt",
        "LOCATION;ALTREP=\"cid:old\":Alt", "URL;X-LABEL=old:https://old",
        "DURATION;X-LABEL=old:PT1H", "STATUS;X-LABEL=old:TENTATIVE",
        "TRANSP;X-LABEL=old:OPAQUE",
      ]),
    )
  let assert [event] = a.ical_events(cal)
  let lines =
    event
    |> a.ical_with_summary("New")
    |> a.ical_with_description("New")
    |> a.ical_with_location("New")
    |> a.ical_with_url("https://new")
    |> a.ical_with_duration("PT2H")
    |> a.ical_with_status("CONFIRMED")
    |> a.ical_with_transparency("TRANSPARENT")
    |> list.wrap
    |> encode_events
  [
    "SUMMARY:New",
    "DESCRIPTION:New",
    "LOCATION:New",
    "URL:https://new",
    "DURATION:PT2H",
    "STATUS:CONFIRMED",
    "TRANSP:TRANSPARENT",
  ]
  |> list.each(fn(expected) { list.contains(lines, expected) |> should.be_true })
}

pub fn other_component_setters_clear_replaced_parameters_test() {
  let input =
    string.concat([
      "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\n",
      "BEGIN:VTODO\r\nUID:t\r\nDTSTAMP:20260101T000000Z\r\nSUMMARY;LANGUAGE=de:Alt\r\nEND:VTODO\r\n",
      "BEGIN:VJOURNAL\r\nUID:j\r\nDTSTAMP:20260101T000000Z\r\nSUMMARY;LANGUAGE=de:Alt\r\nEND:VJOURNAL\r\n",
      "BEGIN:VEVENT\r\nUID:e\r\nDTSTAMP:20260101T000000Z\r\nBEGIN:VALARM\r\nACTION:DISPLAY\r\nTRIGGER:-PT5M\r\nDESCRIPTION;LANGUAGE=de:Alt\r\nEND:VALARM\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n",
    ])
  let assert Ok(cal) = a.ical_parse(input)
  let assert [task] = a.ical_todos(cal)
  let assert [journal] = a.ical_journals(cal)
  let assert [event] = a.ical_events(cal)
  let assert [alarm] = a.ical_event_alarms(event)
  let lines =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_todo(a.ical_with_todo_summary(task, "New"))
    |> a.ical_add_journal(a.ical_with_journal_summary(journal, "New"))
    |> a.ical_add_event(
      a.ical_new_event(uid: "new", dtstamp: stamp())
      |> a.ical_add_alarm(a.ical_with_alarm_description(alarm, "New")),
    )
    |> encode_calendar
    |> string.split("\r\n")
  starting_with(lines, "SUMMARY")
  |> should.equal(["SUMMARY:New", "SUMMARY:New"])
  starting_with(lines, "DESCRIPTION") |> should.equal(["DESCRIPTION:New"])
}

pub fn exdate_lines_keep_their_own_forms_on_events_and_todos_test() {
  let dates = [
    "EXDATE:20260101T090000Z", "EXDATE;TZID=Asia/Tokyo:20260102T090000",
    "EXDATE;VALUE=DATE:20260103,20260104", "EXDATE:20260105T090000",
  ]
  ["VEVENT", "VTODO"]
  |> list.each(fn(kind) {
    encoded_lines(wrap_component(kind, dates))
    |> starting_with("EXDATE")
    |> should.equal(dates)
  })
}

pub fn categories_distinguish_escaped_backslashes_from_escaped_commas_test() {
  let input = wrap_event(["CATEGORIES:Path\\\\,Next,Home\\, office"])
  let assert Ok(cal) = a.ical_parse(input)
  let assert [event] = a.ical_events(cal)
  a.ical_event_categories(event)
  |> should.equal(["Path\\", "Next", "Home, office"])
  encoded_lines(input)
  |> starting_with("CATEGORIES")
  |> should.equal(["CATEGORIES:Path\\\\,Next,Home\\, office"])
}

pub fn scalar_property_parameters_survive_encoding_test() {
  let props = [
    "CREATED;X-SOURCE=one:20260101T000000Z",
    "LAST-MODIFIED;X-SOURCE=two:20260102T000000Z",
    "SEQUENCE;X-SOURCE=three:0",
    "RRULE;X-SOURCE=four:FREQ=DAILY",
  ]
  let lines = encoded_lines(wrap_event(props))
  props |> list.each(fn(prop) { list.contains(lines, prop) |> should.be_true })
}

pub fn extension_properties_keep_raw_values_and_last_parameters_test() {
  let props = [
    "X-TEXT;LANGUAGE=en:Hello\\, world\\nAgain",
    "X-LINK;VALUE=URI:https://x/a,b;c",
    "X-REPEATED;LANGUAGE=en:old",
    "X-REPEATED;LANGUAGE=de:neu",
  ]
  ["VEVENT", "VTODO", "VJOURNAL", "VFREEBUSY"]
  |> list.each(fn(kind) {
    let input = wrap_component(kind, props)
    let lines = encoded_lines(input)
    starting_with(lines, "X-")
    |> list.sort(string.compare)
    |> should.equal([
      "X-LINK;VALUE=URI:https://x/a,b;c",
      "X-REPEATED;LANGUAGE=de:neu",
      "X-TEXT;LANGUAGE=en:Hello\\, world\\nAgain",
    ])
    encoded_lines(string.join(lines, "\r\n")) |> should.equal(lines)
  })
}

pub fn calendar_and_timezone_keep_text_escaping_and_parameters_test() {
  let props = [
    "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Example\\, Inc//EN",
    "X-TEXT;LANGUAGE=de:eins\\, zwei", "BEGIN:VTIMEZONE", "TZID:Example",
    "BEGIN:STANDARD", "DTSTART:20260101T020000", "TZOFFSETFROM:+0100",
    "TZOFFSETTO:+0100", "TZNAME;LANGUAGE=de:Zeit\\, Name", "END:STANDARD",
    "BEGIN:DAYLIGHT", "DTSTART:20260601T020000", "TZOFFSETFROM:+0100",
    "TZOFFSETTO:+0200", "TZNAME;LANGUAGE=en:Summer", "END:DAYLIGHT",
    "END:VTIMEZONE", "END:VCALENDAR", "",
  ]
  let input = string.join(props, "\r\n")
  encoded_lines(input) |> should.equal(props)
}

pub fn replacing_extension_property_clears_parameters_and_escapes_text_test() {
  let assert Ok(cal) = a.ical_parse(wrap_event(["X-NAME;LANGUAGE=de:Alt"]))
  let assert [event] = a.ical_events(cal)
  let lines =
    event
    |> a.ical_with_event_x_property("X-NAME", "New, text")
    |> list.wrap
    |> encode_events
  starting_with(lines, "X-NAME") |> should.equal(["X-NAME:New\\, text"])
}

pub fn parameter_lists_keep_quoted_value_boundaries_test() {
  // The first line has three values; the second has one comma-containing
  // value. Quoting the entire first list would change its meaning.
  let props = [
    "X-LIST;X-OPTIONS=one,\"two,three\",four:value",
    "X-SINGLE;X-OPTIONS=\"one,two\":value",
    "ATTENDEE;MEMBER=\"mailto:a@x\",\"mailto:b@x\":mailto:c@x",
  ]
  ["VEVENT", "X-CUSTOM"]
  |> list.each(fn(kind) {
    let lines = encoded_lines(wrap_component(kind, props))
    props
    |> list.each(fn(prop) { list.contains(lines, prop) |> should.be_true })
    encoded_lines(string.join(lines, "\r\n")) |> should.equal(lines)
  })
}

pub fn parsed_timezone_rule_keeps_an_explicit_utc_marker_test() {
  // Even when accepting a non-local DTSTART in a timezone rule, encoding
  // must not silently reinterpret the retained value as local time.
  let input =
    string.join(
      [
        "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//x//EN", "BEGIN:VTIMEZONE",
        "TZID:Example", "BEGIN:STANDARD", "DTSTART:20260101T020000Z",
        "TZOFFSETFROM:+0100", "TZOFFSETTO:+0100", "END:STANDARD",
        "END:VTIMEZONE", "END:VCALENDAR", "",
      ],
      "\r\n",
    )
  encoded_lines(input)
  |> starting_with("DTSTART")
  |> should.equal(["DTSTART:20260101T020000Z"])
}

fn encode_calendar(value: a.IcalCalendar) -> String {
  let assert Ok(value) = a.ical_encode(value)
  value
}

fn make_checked_datetime(
  year year: Int,
  month month: Int,
  day day: Int,
  hour hour: Int,
  minute minute: Int,
  second second: Int,
) -> Result(a.DateTime, a.DateTimeError) {
  make_valid_datetime(
    year: year,
    month: month,
    day: day,
    hour: hour,
    minute: minute,
    second: second,
  )
  |> result.map(a.datetime_value)
}

fn make_date(year year: Int, month month: Int, day day: Int) -> calendar.Date {
  let assert Ok(month) = calendar.month_from_int(month)
  calendar.Date(year, month, day)
}

fn make_datetime(
  year year: Int,
  month month: Int,
  day day: Int,
  hour hour: Int,
  minute minute: Int,
  second second: Int,
) -> a.DateTime {
  a.DateTime(
    make_date(year: year, month: month, day: day),
    make_time(hour: hour, minute: minute, second: second),
  )
}

fn make_time(
  hour hour: Int,
  minute minute: Int,
  second second: Int,
) -> calendar.TimeOfDay {
  calendar.TimeOfDay(hour, minute, second, 0)
}

fn make_valid_datetime(
  year year: Int,
  month month: Int,
  day day: Int,
  hour hour: Int,
  minute minute: Int,
  second second: Int,
) -> Result(a.ValidDateTime, a.DateTimeError) {
  case calendar.month_from_int(month) {
    Error(_) -> Error(a.InvalidDate(year, month, day))
    Ok(month) ->
      a.datetime_validate(a.DateTime(
        calendar.Date(year, month, day),
        make_time(hour: hour, minute: minute, second: second),
      ))
  }
}

fn old_ical_emitter_fold_line(value: String) -> List(String) {
  let encoded =
    encode_calendar(a.ical_new_calendar(version: "2.0", prod_id: value))
  let lines =
    string.split(encoded, "\r\n")
    |> list.drop(2)
    |> list.take_while(fn(line) { line != "END:VCALENDAR" && line != "" })
  let assert [first, ..rest] = lines
  [string.drop_start(first, 7), ..rest]
}

fn old_ical_emitter_escape_text(value: String) -> String {
  let at =
    make_datetime(year: 2026, month: 1, day: 1, hour: 0, minute: 0, second: 0)
  let event =
    a.ical_new_event(uid: "escape", dtstamp: at) |> a.ical_with_summary(value)
  let encoded =
    a.ical_new_calendar(version: "2.0", prod_id: "test")
    |> a.ical_add_event(event)
    |> encode_calendar
  let assert Ok(line) =
    encoded
    |> string.replace("\r\n ", "")
    |> string.split("\r\n")
    |> list.find(fn(line) { string.starts_with(line, "SUMMARY:") })
  string.drop_start(line, 8)
}

fn parse_dtstart(
  raw: String,
) -> Result(List(option.Option(a.DateTime)), a.IcalError) {
  let ics =
    string.concat([
      "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//x//EN\r\nBEGIN:VEVENT\r\n",
      "UID:u\r\nDTSTAMP:20260101T000000Z\r\nDTSTART:",
      raw,
      "\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n",
    ])
  use cal <- result.map(a.ical_parse(ics))
  list.map(a.ical_events(cal), a.ical_event_dtstart)
}

pub fn ical_dtstart_accepts_last_valid_component_values_test() {
  // RFC 5545 DATE-TIME: month 01-12, day up to the month length, hour 00-23,
  // minute 00-59; the largest legal values must parse.
  assert parse_dtstart("20261231T235959")
    == Ok([
      Some(a.DateTime(
        calendar.Date(2026, calendar.December, 31),
        calendar.TimeOfDay(23, 59, 59, 0),
      )),
    ])
  assert parse_dtstart("20240229T000000")
    == Ok([
      Some(a.DateTime(
        calendar.Date(2024, calendar.February, 29),
        calendar.TimeOfDay(0, 0, 0, 0),
      )),
    ])
}

pub fn ical_dtstart_rejects_out_of_range_components_test() {
  list.each(
    [
      "20260001T000000", "20261301T000000", "20260100T000000", "20260132T000000",
      "20250229T000000", "20260101T240000", "20260101T126000", "20260101T120061",
      "20260101T12000", "2026011T120000",
    ],
    fn(raw) {
      assert parse_dtstart(raw)
        == Error(a.IcalInvalidDateTime(name: "DTSTART", raw: raw))
    },
  )
}

fn encoded_prodid_lines(prod_id: String) -> List(String) {
  encode_calendar(a.ical_new_calendar(version: "2.0", prod_id: prod_id))
  |> string.split("\r\n")
  |> list.drop_while(fn(line) { !string.starts_with(line, "PRODID:") })
  |> list.take_while(fn(line) { line != "END:VCALENDAR" && line != "" })
}

pub fn emit_folds_at_exactly_seventy_five_octets_test() {
  // RFC 5545 3.1: a content line holds at most 75 octets; a continuation
  // line starts with one space, which counts toward its 75 octets.
  let a68 = string.repeat("a", 68)
  assert encoded_prodid_lines(a68) == ["PRODID:" <> a68]
  assert encoded_prodid_lines(string.repeat("a", 100))
    == ["PRODID:" <> a68, " " <> string.repeat("a", 32)]
  assert encoded_prodid_lines(string.repeat("a", 150))
    == [
      "PRODID:" <> a68,
      " " <> string.repeat("a", 74),
      " " <> string.repeat("a", 8),
    ]
}

pub fn emit_fold_counts_utf8_octets_at_encoding_boundaries_test() {
  // U+0080, U+0800 and U+10000 are the first code points needing 2, 3 and 4
  // UTF-8 octets. Each case puts the character one octet past the limit, so
  // the line must fold just before it.
  list.each([#("\u{0080}", 2), #("\u{0800}", 3), #("\u{10000}", 4)], fn(c) {
    let #(char, octets) = c
    let filler = string.repeat("a", 69 - octets)
    assert encoded_prodid_lines(filler <> char)
      == ["PRODID:" <> filler, " " <> char]
  })
}

pub fn lexer_line_numbers_count_physical_lines_test() {
  // A folded line still occupies two physical lines, so the malformed line
  // after it is physical line 5.
  let folded =
    "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nX-A:abc\r\n def\r\nNOCOLONHERE\r\nEND:VCALENDAR\r\n"
  assert a.ical_parse_raw(folded)
    == Error(a.IcalMalformedProperty(line: 5, raw: "NOCOLONHERE"))
  // A stray continuation line at the very start is kept as its own line 1.
  let leading =
    " X-A:abc\r\nBEGIN:VCALENDAR\r\nNOCOLONHERE\r\nEND:VCALENDAR\r\n"
  assert a.ical_parse_raw(leading)
    == Error(a.IcalMalformedProperty(line: 3, raw: "NOCOLONHERE"))
}

pub fn parse_requires_begin_vcalendar_as_first_property_test() {
  let ics = "X-FOO:VCALENDAR\r\nVERSION:2.0\r\nPRODID:x\r\nEND:VCALENDAR\r\n"
  assert a.ical_parse_raw(ics) == Error(a.IcalUnexpectedEnd(line: 1))
}

fn dtstart_lines_after_dtend_update(dtstart_line: String) -> List(String) {
  // RFC 5545 3.6.1: DTSTART and DTEND must share a value type, so replacing
  // DTEND with a DATE-TIME also resets a DATE-typed DTSTART to the default
  // UTC DATE-TIME form, while a DATE-TIME DTSTART keeps its parsed form.
  let assert Ok(cal) =
    a.ical_parse(wrap_event([dtstart_line, "DTEND:20260102T000000"]))
  let assert [event] = a.ical_events(cal)
  let assert Ok(end) =
    make_checked_datetime(
      year: 2026,
      month: 1,
      day: 3,
      hour: 0,
      minute: 0,
      second: 0,
    )
  let updated = a.ical_with_dtend(event, end)
  let encoded =
    encode_calendar(a.ical_add_event(
      a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN"),
      updated,
    ))
  string.split(encoded, "\r\n") |> starting_with("DTSTART")
}

pub fn dtend_update_resets_only_date_typed_dtstart_form_test() {
  assert dtstart_lines_after_dtend_update("DTSTART:20260101")
    == ["DTSTART:20260101T000000Z"]
  assert dtstart_lines_after_dtend_update("DTSTART;VALUE=DATE:20260101")
    == ["DTSTART:20260101T000000Z"]
  // The VALUE parameter, not the shape of the text, names the value type.
  assert dtstart_lines_after_dtend_update("DTSTART;VALUE=DATE:20260101T090000")
    == ["DTSTART:20260101T090000Z"]
  assert dtstart_lines_after_dtend_update(
      "DTSTART;VALUE=DATE-TIME:20260101T090000",
    )
    == ["DTSTART;VALUE=DATE-TIME:20260101T090000"]
}

pub fn encode_keeps_explicit_date_time_value_parameter_test() {
  let lines =
    encoded_lines(wrap_event(["DTSTART;VALUE=DATE-TIME:20260101T090000"]))
  assert starting_with(lines, "DTSTART")
    == ["DTSTART;VALUE=DATE-TIME:20260101T090000"]
}

pub fn built_timezone_rule_dtstart_is_local_time_test() {
  // RFC 5545 3.6.5: DTSTART in STANDARD/DAYLIGHT is a local DATE-TIME.
  let assert Ok(start) =
    make_checked_datetime(
      year: 1970,
      month: 1,
      day: 1,
      hour: 0,
      minute: 0,
      second: 0,
    )
  let tz =
    a.ical_new_timezone(tzid: "Asia/Tokyo")
    |> a.ical_add_timezone_standard(a.IcalTimezoneRule(
      start,
      "+0900",
      "+0900",
      None,
      None,
    ))
  let lines =
    a.ical_new_calendar(version: "2.0", prod_id: "-//x//EN")
    |> a.ical_add_timezone(tz)
    |> encode_calendar
    |> string.split("\r\n")
  assert starting_with(lines, "DTSTART") == ["DTSTART:19700101T000000"]
}

pub fn raw_text_prodid_round_trips_escapes_test() {
  // PRODID is kept as raw text when it contains a backslash, comma or
  // semicolon, so re-encoding must not escape it a second time.
  list.each(["-//A\\,B//EN", "-//A,B//EN", "-//A\\;B//EN"], fn(prod_id) {
    let ics =
      string.concat([
        "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:",
        prod_id,
        "\r\nEND:VCALENDAR\r\n",
      ])
    assert starting_with(encoded_lines(ics), "PRODID") == ["PRODID:" <> prod_id]
  })
}

fn round_trip_summary(text: String) -> option.Option(String) {
  let event =
    a.ical_new_event(uid: "u", dtstamp: stamp()) |> a.ical_with_summary(text)
  let wire =
    a.ical_new_calendar(version: "2.0", prod_id: "p")
    |> a.ical_add_event(event)
    |> encode_calendar
  let assert Ok(cal) = a.ical_parse(wire)
  let assert [parsed] = a.ical_events(cal)
  a.ical_event_summary(parsed)
}

pub fn fold_before_combining_character_round_trips_test() {
  // The line is folded after 75 octets, which can fall between a letter and
  // its combining mark. Unfolding removes the inserted space only.
  let lengths =
    list.index_map(list.repeat(Nil, 21), fn(_, index) { 60 + index })
  list.each(lengths, fn(length) {
    list.each(["\u{0301}", "\u{200D}\u{1F469}", "\u{FE0F}"], fn(mark) {
      let text = string.repeat("a", length) <> mark <> "b"
      assert round_trip_summary(text) == Some(text)
    })
  })
  let text = string.repeat("e\u{0301}", 200)
  assert round_trip_summary(text) == Some(text)
}

pub fn unfold_removes_one_space_or_tab_before_combining_character_test() {
  list.each([" ", "\t"], fn(space) {
    let assert Ok(cal) =
      wrap_event(["SUMMARY:e"])
      |> string.replace("SUMMARY:e", "SUMMARY:e\r\n" <> space <> "\u{0301}  x")
      |> a.ical_parse
    let assert [event] = a.ical_events(cal)
    assert a.ical_event_summary(event) == Some("e\u{0301}  x")
  })
}

// U+0301 attaches to the character before it and U+0600 to the one after it,
// so next to a separator they form a single grapheme with it.
const joining_characters = ["\u{0301}", "\u{200D}", "\u{FE0F}", "\u{0600}"]

pub fn text_with_joining_character_next_to_separator_round_trips_test() {
  list.each(joining_characters, fn(mark) {
    list.each(["", ",", ";", "\\", "\n", ":", "\"", "=", "a"], fn(separator) {
      let text = mark <> separator <> mark <> "z" <> separator <> mark
      let event =
        a.ical_new_event(
          uid: text |> string.replace("\n", ""),
          dtstamp: stamp(),
        )
        |> a.ical_with_summary(text)
        |> a.ical_with_description(text)
        |> a.ical_with_location(text)
        |> a.ical_add_category(text)
        |> a.ical_add_category("plain")
        |> a.ical_add_category(text)
      let wire =
        encode_calendar(a.ical_add_event(
          a.ical_new_calendar(version: "2.0", prod_id: "p"),
          event,
        ))
      let assert Ok(cal) = a.ical_parse(wire)
      let assert [parsed] = a.ical_events(cal)
      assert a.ical_event_uid(parsed) == a.ical_event_uid(event)
      assert a.ical_event_summary(parsed) == Some(text)
      assert a.ical_event_description(parsed) == Some(text)
      assert a.ical_event_location(parsed) == Some(text)
      assert a.ical_event_categories(parsed) == [text, "plain", text]
    })
  })
}

pub fn escape_puts_backslash_before_joining_character_test() {
  assert old_ical_emitter_escape_text("a,\u{0301};\u{0301}\\\u{0301}\n\u{0301}")
    == "a\\,\u{0301}\\;\u{0301}\\\\\u{0301}\\n\u{0301}"
}

pub fn parameter_with_joining_character_round_trips_test() {
  list.each(joining_characters, fn(mark) {
    list.each(["", ":", ";", ",", "=", "a"], fn(separator) {
      let tzid = mark <> separator <> mark
      let event =
        a.ical_new_event(uid: "u", dtstamp: stamp())
        |> a.ical_with_dtstart(stamp())
        |> a.ical_with_dtstart_tzid(tzid)
      let wire =
        encode_calendar(a.ical_add_event(
          a.ical_new_calendar(version: "2.0", prod_id: "p"),
          event,
        ))
      let assert Ok(cal) = a.ical_parse(wire)
      let assert [parsed] = a.ical_events(cal)
      assert a.ical_event_dtstart_tzid(parsed) == Some(tzid)
    })
  })
}

pub fn quoted_parameter_list_with_joining_character_test() {
  let line =
    "ATTENDEE;MEMBER=\"\u{0301}a:b\u{0600}\",\"\u{0301}\",\u{0301};CN=\u{0301}:\u{0301}x"
  let assert Ok(raw) = a.ical_parse_raw(wrap_event([line]))
  let assert [component] = raw.components
  let assert Ok(property) = list.last(component.properties)
  assert property.name == "ATTENDEE"
  assert property.parameters
    == [
      a.IcalParameter("MEMBER", "\u{0301}a:b\u{0600}"),
      a.IcalParameter("MEMBER", "\u{0301}"),
      a.IcalParameter("MEMBER", "\u{0301}"),
      a.IcalParameter("CN", "\u{0301}"),
    ]
  assert property.raw_value == "\u{0301}x"
  let assert Ok(cal) = a.ical_validate(raw)
  let assert Ok(again) = a.ical_parse(encode_calendar(cal))
  assert again == cal
}

pub fn encode_rejects_dquote_before_joining_character_in_parameter_test() {
  let event =
    a.ical_new_event(uid: "u", dtstamp: stamp())
    |> a.ical_with_dtstart(stamp())
    |> a.ical_with_dtstart_tzid("A\"\u{0301}")
  assert a.ical_new_calendar(version: "2.0", prod_id: "p")
    |> a.ical_add_event(event)
    |> a.ical_encode
    == Error(a.IcalInvalidParameterValue("DTSTART", "TZID", "A\"\u{0301}"))
}

pub fn raw_text_with_joining_character_is_not_escaped_twice_test() {
  list.each(["a\\,\u{0301}b", "\u{0301},\u{0301}", "a;\u{0301}b"], fn(text) {
    let source =
      "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:"
      <> text
      <> "\r\nX-CUSTOM:"
      <> text
      <> "\r\nEND:VCALENDAR\r\n"
    let lines = encoded_lines(source)
    assert starting_with(lines, "PRODID") == ["PRODID:" <> text]
    assert starting_with(lines, "X-CUSTOM") == ["X-CUSTOM:" <> text]
  })
}

pub fn rrule_with_joining_character_round_trips_test() {
  let rule =
    a.RawRRule([
      a.RawRulePart(name: "\u{0301}FREQ", value: "\u{0301}DAILY"),
      a.RawRulePart(name: "\u{0301}X", value: "\u{0301}"),
    ])
  let text = "\u{0301}FREQ=\u{0301}DAILY;\u{0301}X=\u{0301}"
  assert a.rrule_parse_raw(input: text) == Ok(rule)
  assert a.rrule_parse_raw(input: "rrule:" <> text) == Ok(rule)
  let event =
    a.ical_new_event(uid: "u", dtstamp: stamp()) |> a.ical_with_rrule(rule)
  let wire =
    encode_calendar(a.ical_add_event(
      a.ical_new_calendar(version: "2.0", prod_id: "p"),
      event,
    ))
  let assert Ok(cal) = a.ical_parse(wire)
  let assert [parsed] = a.ical_events(cal)
  assert a.ical_event_rrule(parsed) == Some(rule)
}

pub fn backslash_before_joining_character_is_an_invalid_escape_test() {
  // RFC 5545 3.3.11: a backslash in TEXT is always written as "\\".
  assert a.ical_parse(wrap_event(["SUMMARY:a\\\u{0301}"]))
    == Error(a.IcalInvalidEscape(raw: "a\\\u{0301}"))
  assert a.ical_parse(wrap_event(["SUMMARY:a\\"]))
    == Error(a.IcalInvalidEscape(raw: "a\\"))
  assert a.ical_parse(wrap_event(["CATEGORIES:ok,b\\x,c"]))
    == Error(a.IcalInvalidEscape(raw: "b\\x"))
}

pub fn categories_split_only_at_unescaped_commas_test() {
  let categories = fn(raw) {
    let assert Ok(cal) = a.ical_parse(wrap_event(["CATEGORIES:" <> raw]))
    let assert [event] = a.ical_events(cal)
    a.ical_event_categories(event)
  }
  assert categories("a\\,b,c") == ["a,b", "c"]
  assert categories("a\\\\,b") == ["a\\", "b"]
  assert categories("a\\\\\\,b") == ["a\\,b"]
  assert categories("\\,,\\,\\,,") == [",", ",,", ""]
  assert categories("\\\\\\\\,\\n") == ["\\\\", "\n"]
  assert categories("") == [""]
}

fn parse_error(name: String, raw: String) -> Result(Nil, a.IcalError) {
  a.ical_parse(wrap_event([name <> ":" <> raw])) |> result.replace(Nil)
}

pub fn dates_reject_signs_inside_fields_test() {
  // RFC 5545 3.3.4, 3.3.5 and 3.3.12: every field is written with digits only.
  let dates = [
    "2026+1+1", "2026-1-1", "2026+101", "202601+1", "202601-1", "202612-0",
    "20260101T+90000", "20260101T-00000", "20260101T09+100", "20260101T09-000",
    "20260101T0900+1", "20260101T0900-0", "20260101T-0-0-0Z", "20260101T+1+1+1Z",
    "-001+1+1", "+001-1-1", "--010101", "++010101", "-+010101", "+-010101",
  ]
  list.each(dates, fn(raw) {
    list.each(
      ["DTSTART", "DTEND", "CREATED", "LAST-MODIFIED", "RDATE", "EXDATE"],
      fn(name) {
        assert parse_error(name, raw)
          == Error(a.IcalInvalidDateTime(name: name, raw: raw))
      },
    )
  })
  assert parse_error("RDATE", "20260101,2026+1+1,20260103")
    == Error(a.IcalInvalidDateTime(name: "RDATE", raw: "2026+1+1"))
}

pub fn dates_in_every_component_reject_signs_inside_fields_test() {
  list.each(
    [
      #("VTODO", "DUE"),
      #("VTODO", "COMPLETED"),
      #("VJOURNAL", "DTSTART"),
      #("VFREEBUSY", "DTEND"),
    ],
    fn(row) {
      let #(kind, name) = row
      let input =
        "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:p\r\nBEGIN:"
        <> kind
        <> "\r\nUID:u\r\nDTSTAMP:20260101T000000Z\r\n"
        <> name
        <> ":2026-1-1T000000\r\nEND:"
        <> kind
        <> "\r\nEND:VCALENDAR\r\n"
      assert a.ical_parse(input)
        == Error(a.IcalInvalidDateTime(name: name, raw: "2026-1-1T000000"))
    },
  )
}

pub fn dates_reject_characters_other_than_digits_test() {
  list.each(
    [
      "2026010", "202601011", "2026 101", "2026010a", "", "Z", "T", "20260101T",
      "20260101TZ", "20260101ZZ", "20260101T000000ZZ", "20260101T000000T",
      "20260101T00000", "20260101T0000000", "2026010\u{0661}",
      "20260101\u{0600}Z", "20260101\u{0301}", "20260101T000000Z\u{0301}",
    ],
    fn(raw) {
      assert parse_error("DTSTART", raw)
        == Error(a.IcalInvalidDateTime(name: "DTSTART", raw: raw))
      assert parse_error("EXDATE", raw)
        == Error(a.IcalInvalidDateTime(name: "EXDATE", raw: raw))
    },
  )
}

pub fn dates_keep_signed_four_character_years_test() {
  // The encoder writes the years -999 to -1 this way.
  list.each([#("-999", -999), #("-001", -1), #("+001", 1)], fn(row) {
    let #(text, year) = row
    let date = calendar.Date(year, calendar.December, 31)
    assert parse_dtstart(text <> "1231")
      == Ok([Some(a.DateTime(date, calendar.TimeOfDay(0, 0, 0, 0)))])
    assert parse_dtstart(text <> "1231T235958Z")
      == Ok([Some(a.DateTime(date, calendar.TimeOfDay(23, 59, 58, 0)))])
  })
}
