-- 1. USER TABLE
CREATE TABLE users (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_users_full_name CHECK (BTRIM(full_name) <> ''),
    CONSTRAINT chk_users_email CHECK (BTRIM(email) <> ''),

    CONSTRAINT chk_users_phone CHECK (BTRIM(phone) <> ''),

    CONSTRAINT chk_users_password_hash CHECK (BTRIM(password_hash) <> '')
);

-- Email uniqueness (case-insensitive)
CREATE UNIQUE INDEX uk_users_email_lower ON users (LOWER(BTRIM(email)));
-- Phone uniqueness
CREATE UNIQUE INDEX uk_users_phone ON users (phone);


--USER ROLE TYPE
CREATE TYPE user_role AS ENUM(
   'USER',
   'OPERATOR',
   'ADMIN',
   'STAFF'
);
-- USER ROLES TABLE

CREATE TABLE user_roles(
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id BIGINT NOT NULL,
  role user_role NOT NULL,

  CONSTRAINT fk_user_user FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT uk_user_roles_user_role UNIQUE (user_id, role)
);


-- OPERATOR APPROVAL STATUS TYPE
CREATE TYPE operator_approval_status AS ENUM (
    'PENDING',
    'APPROVED',
    'REJECTED'
);

-- 3. OPERATORS TABLE

CREATE TABLE operators (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    company_name VARCHAR(200) NOT NULL,
    registration_number VARCHAR(100) NOT NULL,
    approval_status operator_approval_status NOT NULL DEFAULT 'PENDING',
    reviewed_by BIGINT,
    reviewed_at TIMESTAMPTZ,

    rejection_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_operators_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_operators_reviewer
        FOREIGN KEY (reviewed_by)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_operators_company_name
        CHECK (BTRIM(company_name) <> ''),
    CONSTRAINT chk_operators_registration_number
        CHECK (BTRIM(registration_number) <> ''),

    CONSTRAINT chk_operators_review_details
        CHECK (
            (approval_status = 'PENDING'
                AND reviewed_by IS NULL
                AND reviewed_at IS NULL)
            OR
            (approval_status IN ('APPROVED', 'REJECTED')
                AND reviewed_by IS NOT NULL
                AND reviewed_at IS NOT NULL)
        )
);
CREATE UNIQUE INDEX uk_operators_registration_number
ON operators (LOWER(BTRIM(registration_number)));


-- STAFF ROLE TYPE
CREATE TYPE staff_role AS ENUM (
    'DRIVER',
    'CONDUCTOR',
    'ATTENDANT'
);

-- 4. STAFFS TABLE
CREATE TABLE staffs (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    operator_id BIGINT NOT NULL,
    staff_role staff_role NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_staffs_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_staffs_operator
        FOREIGN KEY (operator_id)
        REFERENCES operators(id)
        ON DELETE RESTRICT,
    CONSTRAINT uk_staffs_id_operator
        UNIQUE (id, operator_id)
);


-- BUS TYPES
CREATE TYPE bus_type AS ENUM (
    'SEATER',
    'SLEEPER',
    'SEATER_SLEEPER'
);

CREATE TYPE ac_type AS ENUM (
    'AC',
    'NON_AC'
);

-- 5. BUSES TABLE
CREATE TABLE buses (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    operator_id BIGINT NOT NULL,
    registration_number VARCHAR(30) NOT NULL,
    bus_name VARCHAR(150) NOT NULL,
    bus_type bus_type NOT NULL,
    ac_type ac_type NOT NULL,
    total_seats INTEGER NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_buses_operator
        FOREIGN KEY (operator_id)
        REFERENCES operators(id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_buses_registration_number
        CHECK (BTRIM(registration_number) <> ''),
    CONSTRAINT chk_buses_bus_name
        CHECK (BTRIM(bus_name) <> ''),
    CONSTRAINT chk_buses_total_seats
        CHECK (total_seats > 0),
    CONSTRAINT uk_buses_operator_registration
        UNIQUE (operator_id, registration_number),
    CONSTRAINT uk_buses_id_operator
        UNIQUE (id, operator_id)
);

-- SEAT TYPE
CREATE TYPE seat_type AS ENUM (
    'SEATER',
    'SLEEPER'
);

CREATE TYPE seat_deck AS ENUM (
    'LOWER',
    'UPPER',
    'NOT_APPLICABLE'
);

-- 6. SEATS TABLE
CREATE TABLE seats (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    bus_id BIGINT NOT NULL,
    seat_number VARCHAR(20) NOT NULL,
    seat_type seat_type NOT NULL,
    seat_deck seat_deck NOT NULL DEFAULT 'NOT_APPLICABLE',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_seats_bus
        FOREIGN KEY (bus_id)
        REFERENCES buses(id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_seats_seat_number
        CHECK (BTRIM(seat_number) <> ''),
    CONSTRAINT uk_seats_bus_seat_number
        UNIQUE (bus_id, seat_number),
    CONSTRAINT uk_seats_id_bus
        UNIQUE (id, bus_id)
);

-- 7. ROUTES TABLE
CREATE TABLE routes (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    operator_id BIGINT NOT NULL,
    route_name VARCHAR(150) NOT NULL,
    origin VARCHAR(150) NOT NULL,
    destination VARCHAR(150) NOT NULL,
    total_distance_km NUMERIC(8,2),
    estimated_duration_minutes INTEGER,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_routes_operator
        FOREIGN KEY (operator_id)
        REFERENCES operators(id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_routes_route_name
        CHECK (BTRIM(route_name) <> ''),
    CONSTRAINT chk_routes_origin
        CHECK (BTRIM(origin) <> ''),
    CONSTRAINT chk_routes_destination
        CHECK (BTRIM(destination) <> ''),
    CONSTRAINT chk_routes_distance
        CHECK (total_distance_km IS NULL OR total_distance_km > 0),
    CONSTRAINT chk_routes_duration
        CHECK (estimated_duration_minutes IS NULL OR estimated_duration_minutes > 0),
    CONSTRAINT uk_routes_id_operator
        UNIQUE (id, operator_id)
);

-- 8. ROUTE STOPS TABLE
CREATE TABLE route_stops (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    route_id BIGINT NOT NULL,
    stop_name VARCHAR(150) NOT NULL,
    stop_order INTEGER NOT NULL,
    distance_from_origin_km NUMERIC(8,2) NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_route_stops_route
        FOREIGN KEY (route_id)
        REFERENCES routes(id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_route_stops_name
        CHECK (BTRIM(stop_name) <> ''),
    CONSTRAINT chk_route_stops_order
        CHECK (stop_order > 0),
    CONSTRAINT chk_route_stops_distance
        CHECK (distance_from_origin_km >= 0),
    CONSTRAINT uk_route_stops_order
        UNIQUE (route_id, stop_order),
    CONSTRAINT uk_route_stops_id_route
        UNIQUE (id, route_id)
);

-- 9. TRIPS TABLE
CREATE TABLE trips (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    operator_id BIGINT NOT NULL,
    bus_id BIGINT NOT NULL,
    route_id BIGINT NOT NULL,
    departure_time TIMESTAMPTZ NOT NULL,
    arrival_time TIMESTAMPTZ NOT NULL,
    base_fare NUMERIC(10,2) NOT NULL,
    trip_status VARCHAR(20) NOT NULL DEFAULT 'SCHEDULED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_trips_bus_operator
        FOREIGN KEY (bus_id, operator_id)
        REFERENCES buses(id, operator_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_trips_route_operator
        FOREIGN KEY (route_id, operator_id)
        REFERENCES routes(id, operator_id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_trips_time
        CHECK (arrival_time > departure_time),
    CONSTRAINT chk_trips_base_fare
        CHECK (base_fare >= 0),
    CONSTRAINT chk_trips_status
        CHECK (trip_status IN ('SCHEDULED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED')),
    CONSTRAINT uk_trips_id_route
        UNIQUE (id, route_id),
    CONSTRAINT uk_trips_id_operator
        UNIQUE (id, operator_id),
    CONSTRAINT uk_trips_id_bus
        UNIQUE (id, bus_id)
);

-- 10. TRIP STOPS TABLE
CREATE TABLE trip_stops (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id BIGINT NOT NULL,
    route_id BIGINT NOT NULL,
    route_stop_id BIGINT NOT NULL,
    arrival_time TIMESTAMPTZ,
    departure_time TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_trip_stops_trip_route
        FOREIGN KEY (trip_id, route_id)
        REFERENCES trips(id, route_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_trip_stops_route_stop
        FOREIGN KEY (route_stop_id, route_id)
        REFERENCES route_stops(id, route_id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_trip_stops_time
        CHECK (
            arrival_time IS NULL
            OR departure_time IS NULL
            OR departure_time >= arrival_time
        ),
    CONSTRAINT uk_trip_stops_trip_route_stop
        UNIQUE (trip_id, route_stop_id),
    CONSTRAINT uk_trip_stops_id_trip
        UNIQUE (id, trip_id)
);

-- 11. BOOKINGS TABLE
CREATE TABLE bookings (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_reference UUID NOT NULL UNIQUE,
    user_id BIGINT NOT NULL,
    trip_id BIGINT NOT NULL,
    boarding_trip_stop_id BIGINT NOT NULL,
    dropping_trip_stop_id BIGINT NOT NULL,
    total_passengers INTEGER NOT NULL,
    total_amount NUMERIC(12,2) NOT NULL,
    booking_status VARCHAR(30) NOT NULL DEFAULT 'PENDING_PAYMENT',
    booking_time TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_bookings_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_bookings_trip
        FOREIGN KEY (trip_id)
        REFERENCES trips(id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_bookings_boarding_stop
        FOREIGN KEY (boarding_trip_stop_id, trip_id)
        REFERENCES trip_stops(id, trip_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_bookings_dropping_stop
        FOREIGN KEY (dropping_trip_stop_id, trip_id)
        REFERENCES trip_stops(id, trip_id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_bookings_passengers
        CHECK (total_passengers > 0),
    CONSTRAINT chk_bookings_amount
        CHECK (total_amount >= 0),
    CONSTRAINT chk_bookings_status
        CHECK (booking_status IN (
            'PENDING_PAYMENT',
            'CONFIRMED',
            'EXPIRED',
            'CANCELLED'
        )),
    CONSTRAINT chk_bookings_different_stops CHECK (boarding_trip_stop_id <> dropping_trip_stop_id),
    CONSTRAINT uk_bookings_id_trip UNIQUE (id, trip_id)
);

-- 12. BOOKING PASSENGERS TABLE
CREATE TABLE booking_passengers (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id BIGINT NOT NULL,
    passenger_name VARCHAR(150) NOT NULL,
    age INTEGER NOT NULL,
    gender VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_booking_passengers_booking
        FOREIGN KEY (booking_id)
        REFERENCES bookings(id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_booking_passengers_name
        CHECK (BTRIM(passenger_name) <> ''),
    CONSTRAINT chk_booking_passengers_age
        CHECK (age BETWEEN 0 AND 120),
    CONSTRAINT chk_booking_passengers_gender
        CHECK (gender IN ('MALE', 'FEMALE', 'OTHER')),
    CONSTRAINT uk_booking_passengers_id_booking
        UNIQUE (id, booking_id)
);

-- 13. BOOKING SEATS TABLE
CREATE TABLE booking_seats (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id BIGINT NOT NULL,
    trip_id BIGINT NOT NULL,
    bus_id BIGINT NOT NULL,
    booking_passenger_id BIGINT NOT NULL,
    seat_id BIGINT NOT NULL,
    fare NUMERIC(10,2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_booking_seats_booking_trip
        FOREIGN KEY (booking_id, trip_id)
        REFERENCES bookings(id, trip_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_booking_seats_passenger
        FOREIGN KEY (booking_passenger_id, booking_id)
        REFERENCES booking_passengers(id, booking_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_booking_seats_trip_bus
        FOREIGN KEY (trip_id, bus_id)
        REFERENCES trips(id, bus_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_booking_seats_seat_bus
        FOREIGN KEY (seat_id, bus_id)
        REFERENCES seats(id, bus_id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_booking_seats_fare
        CHECK (fare >= 0),
    CONSTRAINT uk_booking_seats_booking_seat
        UNIQUE (booking_id, seat_id),
    CONSTRAINT uk_booking_seats_passenger
        UNIQUE (booking_passenger_id),
    CONSTRAINT uk_booking_seats_id_trip_bus_seat
        UNIQUE (id, trip_id, bus_id, seat_id)
);

-- 14. SEAT SEGMENT ALLOCATIONS TABLE
CREATE TABLE seat_segment_allocations (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id BIGINT NOT NULL,
    bus_id BIGINT NOT NULL,
    seat_id BIGINT NOT NULL,
    booking_seat_id BIGINT NOT NULL,
    segment_index INTEGER NOT NULL,
    allocation_status VARCHAR(20) NOT NULL DEFAULT 'HELD',
    reservation_token UUID NOT NULL,
    expires_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_seat_allocations_trip_bus
        FOREIGN KEY (trip_id, bus_id)
        REFERENCES trips(id, bus_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_seat_allocations_seat_bus
        FOREIGN KEY (seat_id, bus_id)
        REFERENCES seats(id, bus_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_seat_allocations_booking_seat
        FOREIGN KEY (booking_seat_id, trip_id, bus_id, seat_id)
        REFERENCES booking_seats(id, trip_id, bus_id, seat_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_seat_allocations_segment
        CHECK (segment_index > 0),

    CONSTRAINT chk_seat_allocations_status
        CHECK (allocation_status IN (
            'HELD',
            'CONFIRMED',
            'RELEASED',
            'EXPIRED'
        )),

    CONSTRAINT chk_seat_allocations_held_expiry
        CHECK (
            allocation_status <> 'HELD'
            OR expires_at IS NOT NULL
        )
);

-- Prevent overlapping active seat allocations
CREATE UNIQUE INDEX uk_active_trip_seat_segment
ON seat_segment_allocations (trip_id, seat_id, segment_index)
WHERE allocation_status IN ('HELD', 'CONFIRMED');

-- 15. PAYMENTS TABLE
CREATE TABLE payments (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id BIGINT NOT NULL,
    payment_reference UUID NOT NULL UNIQUE,
    gateway_transaction_id VARCHAR(150),
    payment_method VARCHAR(30) NOT NULL,
    payment_status VARCHAR(20) NOT NULL DEFAULT 'INITIATED',
    amount NUMERIC(10,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'INR',
    failure_reason TEXT,
    initiated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_payments_booking
        FOREIGN KEY (booking_id)
        REFERENCES bookings(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_payments_method
        CHECK (payment_method IN (
            'UPI',
            'CARD',
            'NET_BANKING',
            'WALLET'
        )),

    CONSTRAINT chk_payments_status
        CHECK (payment_status IN (
            'INITIATED',
            'PROCESSING',
            'SUCCESS',
            'FAILED',
            'TIMED_OUT'
        )),

    CONSTRAINT chk_payments_amount
        CHECK (amount > 0),

    CONSTRAINT chk_payments_currency
        CHECK (BTRIM(currency) <> ''),

    CONSTRAINT chk_payments_gateway_transaction
        CHECK (
            gateway_transaction_id IS NULL
            OR BTRIM(gateway_transaction_id) <> ''
        ),

    CONSTRAINT chk_payments_completed_at
        CHECK (
            payment_status NOT IN ('SUCCESS', 'FAILED')
            OR completed_at IS NOT NULL
        )
);

-- 16. REFUNDS TABLE
CREATE TABLE refunds (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    payment_id BIGINT NOT NULL,
    refund_reference UUID NOT NULL UNIQUE,
    gateway_refund_id VARCHAR(150),
    refund_amount NUMERIC(10,2) NOT NULL,
    refund_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    refund_reason TEXT,
    failure_reason TEXT,
    initiated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_refunds_payment
        FOREIGN KEY (payment_id)
        REFERENCES payments(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_refunds_amount
        CHECK (refund_amount > 0),

    CONSTRAINT chk_refunds_status
        CHECK (refund_status IN (
            'PENDING',
            'PROCESSING',
            'SUCCESS',
            'FAILED'
        )),

    CONSTRAINT chk_refunds_gateway_id
        CHECK (
            gateway_refund_id IS NULL
            OR BTRIM(gateway_refund_id) <> ''
        ),
    CONSTRAINT chk_refunds_completed_at
        CHECK (
            refund_status NOT IN ('SUCCESS', 'FAILED')
            OR completed_at IS NOT NULL
        )
);

-- 17. TRIP STAFF ASSIGNMENTS TABLE
CREATE TABLE trip_staff_assignments (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id BIGINT NOT NULL,
    staff_id BIGINT NOT NULL,
    operator_id BIGINT NOT NULL,
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    assignment_status VARCHAR(20) NOT NULL DEFAULT 'ASSIGNED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_trip_staff_trip_operator
        FOREIGN KEY (trip_id, operator_id)
        REFERENCES trips(id, operator_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_trip_staff_staff_operator
        FOREIGN KEY (staff_id, operator_id)
        REFERENCES staffs(id, operator_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_trip_staff_assignment_status
        CHECK (assignment_status IN (
            'ASSIGNED',
            'COMPLETED',
            'CANCELLED'
        )),
    CONSTRAINT uk_trip_staff_assignment
        UNIQUE (trip_id, staff_id)
);

-- 18. NOTIFICATIONS TABLE
CREATE TABLE notifications (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL,
    notification_type VARCHAR(50) NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    notification_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    read_at TIMESTAMPTZ,
    sent_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_notifications_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_notifications_type
        CHECK (BTRIM(notification_type) <> ''),

    CONSTRAINT chk_notifications_title
        CHECK (BTRIM(title) <> ''),

    CONSTRAINT chk_notifications_message
        CHECK (BTRIM(message) <> ''),

    CONSTRAINT chk_notifications_status
        CHECK (notification_status IN (
            'PENDING',
            'SENT',
            'FAILED'
        )),

    CONSTRAINT chk_notifications_read_at
        CHECK (
            (is_read = FALSE AND read_at IS NULL)
            OR
            (is_read = TRUE AND read_at IS NOT NULL)
        )
);

-- 19. AUDIT LOGS TABLE
CREATE TABLE audit_logs (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id BIGINT,
    description TEXT,
    ip_address INET,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_audit_logs_user
        FOREIGN KEY (user_id)
        REFERENCES users(id)
        ON DELETE SET NULL,

    CONSTRAINT chk_audit_logs_action
        CHECK (BTRIM(action) <> ''),

    CONSTRAINT chk_audit_logs_entity_type
        CHECK (BTRIM(entity_type) <> '')
);

CREATE INDEX idx_audit_logs_user_created
ON audit_logs (user_id, created_at DESC);

CREATE INDEX idx_audit_logs_entity
ON audit_logs (entity_type, entity_id);

CREATE INDEX idx_audit_logs_created
ON audit_logs (created_at DESC);


-- 20. OUTBOX EVENTS TABLE
CREATE TABLE outbox_events (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    aggregate_type VARCHAR(100) NOT NULL,
    aggregate_id BIGINT NOT NULL,
    event_type VARCHAR(150) NOT NULL,
    event_payload JSONB NOT NULL,
    event_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    retry_count INTEGER NOT NULL DEFAULT 0,
    next_retry_at TIMESTAMPTZ,
    last_error TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processed_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_outbox_aggregate_type
        CHECK (BTRIM(aggregate_type) <> ''),

    CONSTRAINT chk_outbox_event_type
        CHECK (BTRIM(event_type) <> ''),

    CONSTRAINT chk_outbox_status
        CHECK (event_status IN (
            'PENDING',
            'PROCESSING',
            'PROCESSED',
            'FAILED'
        )),

    CONSTRAINT chk_outbox_retry_count
        CHECK (retry_count >= 0),

    CONSTRAINT chk_outbox_processed_at
        CHECK (
            (event_status = 'PROCESSED' AND processed_at IS NOT NULL)
            OR
            (event_status <> 'PROCESSED' AND processed_at IS NULL)
        )
);

CREATE INDEX idx_outbox_pending_events
ON outbox_events (next_retry_at, created_at)
WHERE event_status IN ('PENDING', 'FAILED');

CREATE INDEX idx_outbox_aggregate
ON outbox_events (aggregate_type, aggregate_id);