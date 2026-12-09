A MySQL server on a machine of your own, with its data on a volume and its buffer pool sized to the machine.

## Versions

- **8.4** is MySQL's long-term support release: choose it for an application that wants fixes without new features.
- **9.7** is its latest innovation release, with the newest features.

## Getting started

1. Set the **root password**, which is required. Optionally name a **database** to create (`app` unless you change
   it) and a **user** with its own **password**, who is given every privilege on that database.
2. Create the app. MySQL listens on port **3306** of the machine.
3. Connect from your application, for example from another machine in the same VPC:
   `mysql -h <machine address> -u root -p`.

The database, user and passwords are set when the server first starts, on an empty data directory; changing them in
the app's environment afterwards changes nothing in a database that exists. Change them with SQL instead.

## Data

The data directory, `/var/lib/mysql`, is kept on a volume of 20GB or more, which the console adds for it where the
region offers block storage, and which outlives the container. Back it up as you would any MySQL server, with
`mysqldump` or volume snapshots.

## Sizing

The template asks for 1 processor and 1GB for MySQL. The InnoDB buffer pool, which keeps data in memory, is sized to
the memory MySQL is given: half of it up to 4GB, three quarters above. A larger machine therefore keeps more of the
database in memory without any setting.

## Access

Port 3306 accepts connections from wherever the machine's network and firewall let them through. Keep it to the
machines that need it: place the app in a private subnet, or allow the port only from your application's addresses.
See [Networking](https://kopernik.us/docs/concepts/networking.md) and
[Firewalls](https://kopernik.us/docs/console/firewall.md).
