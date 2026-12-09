A PostgreSQL server on a machine of your own, from the official PostgreSQL image.

## Getting started

1. Set the **admin password**, which is required. The **database** and **user** it is set for are both `app` unless
   you change them; the user owns the database and is the server's superuser.
2. Create the app. PostgreSQL listens on port **5432** of the machine.
3. Connect from your application, for example from another machine in the same VPC:
   `psql -h <machine address> -U app app`.

The database, user and password are set when the server first starts, on an empty data directory; changing them in the
app's environment afterwards changes nothing in a database that exists. Change them with SQL instead.

## Data

The server keeps its data under `/var/lib/postgresql`, on a volume of 20GB or more, which the console adds for it where
the region offers block storage, and which outlives the container. PostgreSQL 18 puts the database itself in
`18/docker` there, so a later major version starts beside it rather than on top of it. Back it up as you would any
PostgreSQL server, with `pg_dump` or volume snapshots.

## Sizing

The template asks for 1 processor and 1GB for PostgreSQL. PostgreSQL starts with its own modest memory settings,
such as 128MB of `shared_buffers`, whatever the machine; raise them with `ALTER SYSTEM` on a larger machine.

## Access

Port 5432 accepts connections from wherever the machine's network and firewall let them through, and the image accepts
any address with a password. Keep it to the machines that need it: place the app in a private subnet, or allow the
port only from your application's addresses. See [Networking](https://kopernik.us/docs/concepts/networking.md) and
[Firewalls](https://kopernik.us/docs/console/firewall.md).
