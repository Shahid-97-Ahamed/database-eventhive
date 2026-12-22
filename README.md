# EventHive Event Booking Database

## Project Overview

EventHive is a PostgreSQL database for an event booking platform. Organizers create events, and users book tickets for them. One booking can hold several tickets, and a booking can later be cancelled, which gives its seats back.

On top of this design, four SQL reports answer the organizer's questions: the full booking history, which events have never been booked, which upcoming tech events still have seats, and how many tickets and how much revenue each popular event has earned.

---

## Design Considerations

- There are three tables: `users`, `events` and `bookings`.
- A user's `role` is either `attendee` (the default) or `organizer`. Both roles can book tickets, but an organizer cannot book their own event.
- Different events can share a title, so `title` is not unique. Reports group by event `id`, not by title.
- The same user can book the same event more than once, so there is no unique rule on (`event_id`, `attendee_id`).
- `role` and `status` use PostgreSQL ENUM types, so only the allowed values can be stored.
- Money (`price`, `total_price`) uses `DECIMAL(10,2)`, which stores exact amounts with two decimal places.
- `total_price` is saved when the booking is made (tickets × the price at that moment). If the event's price changes later, old bookings keep their original totals.
- A cancelled booking is not deleted. Its status changes to `cancelled`, its seats are returned, and the row stays in the booking history. Cancelled bookings are left out of ticket sales and revenue.
- `available_seats` always stays between 0 and `total_seats`.
- Event `date` uses `TIMESTAMPTZ`, so times keep their time zone (Dhaka, UTC+06:00).
- Passwords are stored as hashes (`password_hash`), never as plain text.
- Every table has `created_at` and `updated_at` timestamps that fill in automatically.

---

## Database Tables

### Users Table

Stores everyone who uses EventHive, both attendees and organizers.

Attributes:

- id (Primary Key, auto-generated)
- name (required)
- email (Unique, required)
- password_hash (required, hashed)
- role (attendee or organizer, default attendee)
- created_at, updated_at

---

### Events Table

Stores the events that organizers run.

Attributes:

- id (Primary Key, auto-generated)
- title (required, not unique)
- description (required)
- category (required)
- date (date and time, with time zone)
- location (required)
- total_seats (greater than 0)
- available_seats (between 0 and total_seats; starts equal to total_seats)
- price (0 or more, two decimal places)
- organizer_id (Foreign Key referencing Users)
- created_at, updated_at

---

### Bookings Table

Stores every ticket booking. It connects users and events.

Attributes:

- id (Primary Key, auto-generated)
- event_id (Foreign Key referencing Events)
- attendee_id (Foreign Key referencing Users)
- tickets_booked (at least 1)
- total_price (0 or more, fixed at booking time)
- status (confirmed or cancelled, default confirmed)
- created_at, updated_at

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|---|---|---|
| User → Events (organizes) | 1:N | N:1 | An organizer can run zero or more events. Each event has one organizer. |
| User → Bookings (makes) | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user. |
| Event → Bookings (receives) | 1:N | N:1 | An event can have zero or more bookings. Each booking is for one event. |
| Users ↔ Events (attends) | M:N | M:N | A user can attend many events, and an event can have many attendees. The bookings table connects them and stores the tickets, total price and status. |

The organizer relationship (`events.organizer_id`) is separate from attendance, which goes through `bookings`.

---

## ERD

[EventHive ERD](https://drawsql.app/teams/shahid-ahamed/diagrams/eventhive)

---

## queries.sql Explanation

The four queries are in `queries.sql`, in order, each marked with a comment (`-- Query 1` to `-- Query 4`).

---

### Query 1: INNER JOIN

Requirement:
Show every booking with the attendee's name, the event ID and title, the ticket count, the original total and the status, ordered by booking ID.

Explanation:
`bookings` is joined to `users` on `attendee_id` and to `events` on `event_id`, using INNER JOIN. The foreign keys make sure every booking has a real user and a real event, so no booking is lost. There is no WHERE clause, so cancelled bookings are included. `total_price` comes from the booking itself, so it shows the original amount even after a price change.

---

### Query 2: NOT EXISTS

Requirement:
Find events that have never received a booking.

Explanation:
For each event, the inner query looks for any row in `bookings` with that `event_id`. NOT EXISTS keeps the event only when no row is found. The inner query does not check `status`, so an event whose only bookings were cancelled still counts as booked and is not listed.

---

### Query 3: WHERE

Requirement:
List tech events that have at least one free seat and start on or after 2027-02-01 09:00 Dhaka time.

Explanation:
Three conditions are combined with AND: the category is `tech`, `available_seats` is above 0, and `date` is on or after the fixed cutoff `2027-02-01 09:00:00+06`. An event starting exactly at 09:00 is included. The results are sorted by start time, then by event ID.

---

### Query 4: GROUP BY and HAVING

Requirement:
For events with more than two confirmed bookings, show the number of confirmed bookings, total tickets sold and revenue, highest revenue first.

Explanation:
WHERE removes cancelled bookings before grouping, because WHERE filters single rows. GROUP BY event ID makes one group per event, so two events with the same title stay separate. COUNT gives the number of bookings, SUM of `tickets_booked` gives the tickets sold, and SUM of `total_price` gives the revenue at the original prices. HAVING then keeps only groups with more than two bookings, because HAVING filters groups after COUNT and SUM are calculated. The results are sorted by revenue (highest first), then by event ID.

---

## Key Features

- Three-table design with primary keys, foreign keys, UNIQUE, NOT NULL, DEFAULT and CHECK constraints
- Booking total stored at booking time, so later price changes do not affect it
- Cancelled bookings kept in history and left out of sales and revenue
- Uses INNER JOIN, NOT EXISTS, WHERE, GROUP BY, HAVING, COUNT and SUM
- Queries tested in PostgreSQL against the sample dataset (5 users, 7 events, 15 bookings)

---

## Viva Video

[Paste your viva video link here: [an unlisted YouTube video or a Google Drive link set to](https://drive.google.com/drive/u/1/folders/1amuExVEI5iqWQP6Levigqs0zGoJkIoup) "Anyone with the link"]

---

## Conclusion

EventHive shows how an event booking platform can be modelled with three related tables, and how joins, existence checks, filters and grouped reports answer real questions from that data.
