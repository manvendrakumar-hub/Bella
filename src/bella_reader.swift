// bella_reader.swift
// Native macOS EventKit reader for Bella.
// Prints a JSON array of upcoming (non-all-day, non-declined) calendar events
// starting within the next N minutes. N is the first CLI arg (default 15).
//
// Usage: bella-reader [windowMinutes]
// Exit codes: 0 ok, 2 calendar access denied.

import EventKit
import Foundation

let store = EKEventStore()
let sema = DispatchSemaphore(value: 0)
var granted = false

if #available(macOS 14.0, *) {
    store.requestFullAccessToEvents { ok, _ in granted = ok; sema.signal() }
} else {
    store.requestAccess(to: .event) { ok, _ in granted = ok; sema.signal() }
}
sema.wait()

func die(_ msg: String, _ code: Int32) -> Never {
    FileHandle.standardError.write((msg + "\n").data(using: .utf8)!)
    print("[]")
    exit(code)
}

guard granted else {
    die("ERROR: Calendar access not granted. Open System Settings > Privacy & Security > Calendars and enable bella-reader.", 2)
}

let windowMin: Double = CommandLine.arguments.count > 1
    ? (Double(CommandLine.arguments[1]) ?? 15)
    : 15

let now = Date()
let end = now.addingTimeInterval(windowMin * 60)
let predicate = store.predicateForEvents(withStart: now, end: end, calendars: nil)
let events = store.events(matching: predicate)

let iso = ISO8601DateFormatter()
var out: [[String: Any]] = []

for ev in events {
    if ev.isAllDay { continue }
    guard let start = ev.startDate, start >= now else { continue }

    // Skip meetings the user has declined.
    var declined = false
    if let attendees = ev.attendees {
        for a in attendees where a.isCurrentUser {
            if a.participantStatus == .declined { declined = true }
        }
    }
    if declined { continue }

    var item: [String: Any] = [
        "id": ev.eventIdentifier ?? UUID().uuidString,
        "title": ev.title ?? "(no title)",
        "start": iso.string(from: start),
        "calendar": ev.calendar?.title ?? ""
    ]
    if let loc = ev.location, !loc.isEmpty { item["location"] = loc }
    // A URL or video link is often stored in notes/url.
    if let url = ev.url?.absoluteString { item["url"] = url }
    out.append(item)
}

let data = try JSONSerialization.data(withJSONObject: out, options: [])
print(String(data: data, encoding: .utf8) ?? "[]")
