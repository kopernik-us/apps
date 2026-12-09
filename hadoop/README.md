Apache Hadoop for storing large files across a cluster and processing them where they are stored. HDFS keeps the
data on the core nodes, and YARN schedules work on the machines holding it.

## What a cluster runs

| Node | Runs |
|---|---|
| Master | HDFS NameNode and YARN ResourceManager |
| Each core node | HDFS DataNode and YARN NodeManager, which run the cluster's work |

The namenode's metadata and the data nodes' blocks are kept in volumes on each node's disk, which outlive a container
that is replaced.

## Getting started

1. Create the cluster, with one master and as many core nodes as your data and work need.
2. Once it runs, open the cluster's **Services** tab to see HDFS and YARN at work: **HDFS NameNode** shows the
   filesystem and its data nodes, **YARN ResourceManager** the running applications. Services open through
   kopernik.us, so the cluster needs no public address or firewall rule for them.
3. Store files with `hdfs dfs` and run MapReduce jobs with `yarn jar`, from a shell in one of the cluster's
   containers, which are configured to reach the master.

For notebooks and Spark on the same Hadoop, choose the Apache Spark template instead.

## Sizing

The template asks for machines of at least 2 processors, and is recommended memory for each role from what its daemons
need. MapReduce's defaults are scaled down so that jobs fit core nodes of 4GB: a 1GB application master and 512MB
tasks. HDFS keeps each block on up to three core nodes. The image runs on x86_64 machines only.

## Configuring

Hadoop settings go in the cluster's environment as `<FILE>.<EXT>_<property>`, such as
`HDFS-SITE.XML_dfs.replication=2` or `MAPRED-SITE.XML_mapreduce.map.memory.mb=2048`, and replace what the template
sets. A job can also set its own with `-D`.

## Services

| Service | Node | Shows |
|---|---|---|
| HDFS NameNode | master | the filesystem and its data nodes |
| YARN ResourceManager | master | running applications and the nodes they use |
| HDFS DataNode | core | one node's blocks |
| YARN NodeManager | core | one node's containers |
