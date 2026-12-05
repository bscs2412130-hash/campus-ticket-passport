# UniPass implementation plan

Build UniPass as a mobile-first university event ticketing app for SZABIST, IBA, and IOBM, with a working student experience and organizer operations.

## Product experience
- Replace the home placeholder with a polished event discovery screen: searchable listings, university/category filters, event details, seat availability, and booking entry points.
- Add separate student and organizer account flows, with university-email validation, student ID and white-background profile photo requirements, and organizer approval status. Hold final profile/auth storage setup until the open profile question is answered.
- Add student ticket, transaction/refund history, QR ticket, scanned-attendance feedback, and profile views.
- Add organizer event, complimentary ticket, scanner, attendance, revenue/refund, feedback, and CSV reporting views. Include camera scanning, entry identity review, and an offline-capable scanner flow.
- Apply the requested navy/teal/orange brand, mobile-first layouts, accessible controls, and light/dark appearance selection.

## Data and workflows
- Enable Lovable Cloud for authentication, university-scoped records, file storage, and persistent app data. Seed the three named universities and useful demo events.
- Use row-level policies for every user-facing data table; store authorization roles separately from profile records. Keep organizer approval and super-admin actions server-validated.
- Make ticket reservation atomic so concurrent bookings cannot exceed capacity. Record payment attempts and outcomes through a sandbox payment-service interface; keep complimentary tickets distinct from paid tickets.
- Generate signed, unique, single-use tickets; reject wrong-event, duplicate, and refunded tickets. Queue scanner synchronization safely when offline.
- Record cancellation cutoffs, refunds, attendance/no-shows, and attendee-only post-event feedback. Provide organizer summaries and CSV export.
- Add booking/refund confirmations and the 24-hour event reminder using supported app-email infrastructure when its sender setup is available. Keep WhatsApp as an integration placeholder until a business connection is configured.

## Technical approach
- Use TanStack Start routes, React, the existing Tailwind v4 semantic-token system, and the generated Lovable Cloud clients; do not introduce a second router or manually managed database migrations.
- Add focused route-level components and validation for signup, event booking, payment, cancellation, scanner, and feedback inputs. Keep secrets and privileged writes server-side.
- Add route-specific page metadata, tests for booking capacity and ticket/refund rules, and a README covering setup, demo accounts/data, supported workflows, and integration limitations.
- Verify the central student booking and organizer scanning experiences in the running preview, inspect diagnostics, and commit the finished changes.
