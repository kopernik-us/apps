Apache Spark on Apache Hadoop, ready for PySpark notebooks. HDFS keeps your data on the core nodes, YARN runs
Spark's executors on the machines holding it, and JupyterLab on the master runs each notebook's Spark driver.

## What a cluster runs

| Node | Runs |
|---|---|
| Master | HDFS NameNode, YARN ResourceManager, Spark history server, JupyterLab |
| Each core node | HDFS DataNode and YARN NodeManager, which run Spark's executors |

JupyterLab is an optional component, chosen by default. Leave it out if you submit jobs another way, and its memory
goes to the master's other services.

## Getting started

1. Create the cluster, with one master and as many core nodes as your work needs.
2. Once it runs, open the cluster's **Services** tab and click **Open** next to **JupyterLab**. Services open
   through kopernik.us, so the cluster needs no public address or firewall rule for them.
3. Create a notebook with the **PySpark** kernel. Its first cell starts a Spark session as `spark` (and `sc`); the
   first start takes a little while, as YARN starts the session's application.

The [Spark cluster tutorial](https://kopernik.us/docs/tutorials/spark-cluster.md) walks through all of it, from
creating the cluster to reading data from a bucket, in 15 to 30 minutes.

## Data

- **HDFS** keeps files on the core nodes' disks, each block on up to three of them.
- **Buckets** the cluster is granted when it is created are configured for you: read and write them as
  `s3a://<bucket>/...`, or as `s3://<bucket>/...`.

## Sizing

The template asks for a master of 2 processors and core nodes of 4. A notebook session gives each core node one
executor sized to fill it, with every processor of the node manager's share, three quarters of the node's, so larger
core nodes mean larger executors rather than more of them. The image runs on x86_64 machines only.

## Configuring

Spark settings go in the cluster's environment as `SPARK-DEFAULTS.PROPERTIES_<property>`, such as
`SPARK-DEFAULTS.PROPERTIES_spark.sql.shuffle.partitions`, and Hadoop's as `<FILE>.<EXT>_<property>`, such as
`HDFS-SITE.XML_dfs.replication`. A notebook can also stop its session and build another with settings of its own.

Notebooks are kept on the master, in a volume that outlives the container. A kernel idle for an hour is shut down,
which gives its resources back to the cluster.

## Services

| Service | Node | Shows |
|---|---|---|
| JupyterLab | master | notebooks and a terminal |
| Spark history | master | the jobs every session ran |
| HDFS NameNode | master | the filesystem and its data nodes |
| YARN ResourceManager | master | running applications and the nodes they use |
| HDFS DataNode | core | one node's blocks |
| YARN NodeManager | core | one node's containers |
