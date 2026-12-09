A Valkey server on a machine of your own, for caching, queues and other fast, in-memory application state. Valkey is
an open-source fork of Redis and speaks its protocol, so Redis clients work with it.

## Getting started

1. Set a password in **Startup flags**: `--requirepass <password>`. Without one, anyone who can reach the port can
   read and change every key.
2. Create the app. Valkey listens on port **6379** of the machine.
3. Connect from your application, for example from another machine in the same VPC:
   `valkey-cli -h <machine address> -a <password>`, or `redis-cli` alike.

## Data

Valkey keeps its data in memory and saves snapshots of it to `/data`, on a volume the console adds for it where the
region offers block storage. A restart loses what changed since the last snapshot; add `--appendonly yes` to the
startup flags to log every write as well.

## Using it as a cache

Valkey grows until the machine runs out of memory unless told otherwise. For a cache, cap it and choose what is evicted:
`--maxmemory 1gb --maxmemory-policy allkeys-lru`.

## Versions

The template runs the image tagged `9`, so an app created later gets the latest Valkey 9 release at that time.

## Access

Port 6379 accepts connections from wherever the machine's network and firewall let them through. Keep it to the
machines that need it: place the app in a private subnet, or allow the port only from your application's addresses.
See [Networking](https://kopernik.us/docs/concepts/networking.md) and
[Firewalls](https://kopernik.us/docs/console/firewall.md).
