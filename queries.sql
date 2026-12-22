-- Query 1
-- Booking history: every booking with the attendee's name and the event's title.
-- INNER JOIN across all three tables, cancelled bookings included, lowest booking ID first.
SELECT
    b.id             AS booking_id,
    u.name           AS attendee_name,
    e.id             AS event_id,
    e.title          AS event_title,
    b.tickets_booked,
    b.total_price,
    b.status
FROM bookings AS b
INNER JOIN users  AS u ON u.id = b.attendee_id
INNER JOIN events AS e ON e.id = b.event_id
ORDER BY b.id ASC;


-- Query 2
-- Events with no booking history: events that have never received any booking.
-- NOT EXISTS; an event with only cancelled bookings still counts as booked, lowest event ID first.
SELECT
    e.id AS event_id,
    e.title,
    e.category
FROM events AS e
WHERE NOT EXISTS (
    SELECT 1
    FROM bookings AS b
    WHERE b.event_id = e.id
)
ORDER BY e.id ASC;


-- Query 3
-- Available tech events: tech events with at least one free seat starting on or after 2027-02-01 09:00 Dhaka time.
-- WHERE with AND, fixed cutoff, sorted by start time then event ID.
SELECT
    e.id AS event_id,
    e.title,
    e.available_seats,
    e.price
FROM events AS e
WHERE e.category = 'tech'
  AND e.available_seats > 0
  AND e.date >= TIMESTAMPTZ '2027-02-01 09:00:00+06'
ORDER BY e.date ASC, e.id ASC;


-- Query 4
-- Ticket sales and revenue: events with more than two confirmed bookings.
-- WHERE removes cancelled rows, GROUP BY event ID, HAVING filters groups, COUNT and SUM; highest revenue first, then smaller event ID.
SELECT
    e.id                  AS event_id,
    e.title,
    COUNT(*)              AS confirmed_bookings,
    SUM(b.tickets_booked) AS tickets_sold,
    SUM(b.total_price)    AS revenue
FROM events AS e
INNER JOIN bookings AS b ON b.event_id = e.id
WHERE b.status = 'confirmed'
GROUP BY e.id, e.title
HAVING COUNT(*) > 2
ORDER BY revenue DESC, e.id ASC;