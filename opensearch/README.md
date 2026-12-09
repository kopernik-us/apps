A single-node OpenSearch for full-text search, log analytics and observability, from the official OpenSearch image.

## Getting started

1. Set the **admin password**, which is required. OpenSearch refuses to start with a weak one: use at least 8
   characters, with an uppercase and a lowercase letter, a digit and a special character.
2. Create the app. The REST API listens on port **9200** of the machine, with the user `admin` and your password.
3. Open the **OpenSearch API** service on the app's **Services** tab to try it from your browser, which asks for the
   user and password, or call it from another machine in the same VPC:
   `curl -u admin http://<machine address>:9200`.

The API is served over plain HTTP, with OpenSearch's security plugin still asking every request for a user and
password. The service in the console reaches it through kopernik.us's encrypted connection; a call from another
machine sends the password unencrypted, so keep port 9200 to machines you trust.

## Data

Indices are kept in `/usr/share/opensearch/data`, on a volume of 30GB or more, which the console adds for it where the
region offers block storage, and which outlives the container.

A single node holds no replicas, so an index asking for one reports its health as yellow. Create indices with
`"number_of_replicas": 0` to keep them green.

## Sizing

The template asks for 2 processors and 2GB for OpenSearch. Its Java heap is 1GB unless you set
`OPENSEARCH_JAVA_OPTS`, such as `-Xms4g -Xmx4g` on a machine of 8GB: half of the memory is the usual size, the rest
being what OpenSearch keeps in the file cache.

## Access

Port 9200 is the REST API, and the template opens port 9600 as well, which OpenSearch's performance analyzer uses.
Both accept connections from wherever the machine's network and firewall let them through; the API service in the
console needs neither. See
[Opening HTTP services](https://kopernik.us/docs/concepts/services.md) and
[Firewalls](https://kopernik.us/docs/console/firewall.md).
