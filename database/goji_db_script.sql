-- Hard-coded credentials are for local development only.
\set ON_ERROR_STOP on

CREATE USER goji_svc WITH PASSWORD 'password';
CREATE USER goji_admin WITH PASSWORD 'password';

CREATE DATABASE goji OWNER goji_admin;

\connect goji

GRANT USAGE ON SCHEMA public TO goji_svc;

\connect goji goji_admin

CREATE TABLE Users (
    Id UUID PRIMARY KEY,
    Name TEXT NOT NULL,
    Email TEXT NOT NULL,
    Active BOOLEAN NOT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL
);

CREATE TABLE Projects (
    Id UUID PRIMARY KEY,
    BusinessKey TEXT,
    Name TEXT NOT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL
);

CREATE TABLE ProjectUsers (
    ProjectId UUID NOT NULL REFERENCES Projects(Id) ON DELETE CASCADE,
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE CASCADE,
    PRIMARY KEY (ProjectId, UserId)
);

CREATE TABLE TaskItems (
    Id UUID PRIMARY KEY,
    Name TEXT NOT NULL,
    ProjectId UUID NOT NULL REFERENCES Projects(Id) ON DELETE CASCADE,
    AssigneeId UUID NOT NULL REFERENCES Users(Id),
    Description TEXT,
    Status TEXT,
    Priority TEXT,
    CreatedAt TIMESTAMPTZ NOT NULL
);

CREATE TABLE Alarms (
    Id UUID PRIMARY KEY,
    TaskItemId UUID NOT NULL REFERENCES TaskItems(Id) ON DELETE CASCADE,
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE CASCADE,
    TriggerAtUtc TIMESTAMPTZ NOT NULL,
    Status TEXT NOT NULL,
    FiredAtUtc TIMESTAMPTZ,
    LockedUntilUtc TIMESTAMPTZ,
    CreatedAt TIMESTAMPTZ NOT NULL,
    CONSTRAINT CK_Alarms_Status
        CHECK (Status IN ('Pending', 'Processing', 'Fired', 'Cancelled'))
);

CREATE INDEX IX_Alarms_Due
    ON Alarms (TriggerAtUtc)
    WHERE Status IN ('Pending', 'Processing');

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO goji_svc;
ALTER DEFAULT PRIVILEGES IN SCHEMA public
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO goji_svc;
