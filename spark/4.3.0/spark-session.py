"""Starts the Spark session of a PySpark notebook when its first cell runs, as `spark` and `sc`.

The session starts on the first cell rather than with the kernel, because starting it waits for YARN to run the
session's application master, which on a busy cluster takes longer than JupyterLab waits for a kernel to answer. Its
driver runs in this kernel, in client mode, and its executors in YARN on the core nodes. A session that fails to start,
such as while HDFS has no data nodes yet, is started again with the next cell.

The session runs one executor on each core node, sized to the node as YARN reports it when the session starts, since
the master the notebook runs on is not told how large the core nodes are. The sizes are the kernel's defaults rather
than the session's, so a session the notebook starts again keeps them for whatever it does not set itself.
"""

import json
import os
import urllib.request

from IPython import get_ipython

# Spark's least memory beside an application master's heap, which it takes when the session states none of its own.
_MIN_AM_MEMORY_OVERHEAD_MB = 384


def _executor_settings(conf, jvm):
    """Returns the executor settings sizing one executor to each core node, leaving out those the session states.

    An executor is given 90% of the memory YARN offers a node for its heap and 9% beside it, and every processor YARN
    offers, which is the node manager's share of the machine: the data node's is already left out of it. The application master takes memory on one of the nodes, so it
    is left out of every node's memory first: executors of one size, each filling its node, would otherwise leave the
    node holding the application master without one. YARN allocates memory in steps, rounding each request up, so the
    executor is sized from the whole steps that remain.
    """
    keys = (
        "spark.executor.memory",
        "spark.executor.memoryOverhead",
        "spark.executor.cores",
        "spark.dynamicAllocation.maxExecutors",
    )
    if all(conf.contains(key) for key in keys):
        return {}

    yarn = jvm.org.apache.hadoop.yarn.conf.YarnConfiguration()
    step_mb = yarn.getInt("yarn.scheduler.minimum-allocation-mb", 1024)
    address = yarn.get("yarn.resourcemanager.webapp.address")
    with urllib.request.urlopen(f"http://{address}/ws/v1/cluster/nodes?states=RUNNING", timeout=30) as response:
        nodes = (json.load(response).get("nodes") or {}).get("node") or []
    if not nodes:
        raise RuntimeError("No core node has joined YARN yet, so there is nowhere to run executors; run a cell again "
                           "once the core nodes are running.")
    # The smallest node decides, so that every node fits an executor.
    node_mb = min(node["usedMemoryMB"] + node["availMemoryMB"] for node in nodes)
    node_vcores = min(node["usedVirtualCores"] + node["availableVirtualCores"] for node in nodes)

    am_mb = conf._jconf.getSizeAsMb("spark.yarn.am.memory", "512m")
    if conf.contains("spark.yarn.am.memoryOverhead"):
        am_overhead_mb = conf._jconf.getSizeAsMb("spark.yarn.am.memoryOverhead", "0")
    else:
        factor = float(conf.get("spark.yarn.am.memoryOverheadFactor", "0.1"))
        am_overhead_mb = max(int(am_mb * factor), _MIN_AM_MEMORY_OVERHEAD_MB)
    am_allocation_mb = -(-(am_mb + am_overhead_mb) // step_mb) * step_mb
    executor_allocation_mb = (node_mb - am_allocation_mb) // step_mb * step_mb

    settings = {
        "spark.executor.memory": f"{executor_allocation_mb * 90 // 100}m",
        "spark.executor.memoryOverhead": f"{executor_allocation_mb * 9 // 100}m",
        "spark.executor.cores": str(node_vcores),
        "spark.dynamicAllocation.maxExecutors": os.environ.get("K_US_CORE_NODE_COUNT") or str(len(nodes)),
    }
    return {key: value for key, value in settings.items() if not conf.contains(key)}


def _start_spark_session(_info):
    from pyspark import SparkConf, SparkContext
    from pyspark.sql import SparkSession

    # The notebook's name tells its application from the others in YARN and in the history server.
    name = os.path.splitext(os.path.basename(os.environ.get("JPY_SESSION_NAME", "")))[0] or "notebook"
    print("Starting the Spark session; the first time, YARN takes a little while to start its application.")
    # The JVM is what reads spark-defaults.conf, so it is started first, to tell what the session states itself.
    SparkContext._ensure_initialized()
    jvm = SparkContext._jvm
    # Spark reads its defaults from the JVM's system properties, where spark-defaults.conf was loaded, so what is set
    # there is a default of every session this kernel starts: one the notebook stops and starts again with settings of
    # its own keeps the rest, and its settings win.
    settings = {"spark.app.name": name, **_executor_settings(SparkConf(), jvm)}
    for key, value in settings.items():
        jvm.java.lang.System.setProperty(key, value)
    spark = SparkSession.builder.getOrCreate()
    shell.user_ns.update(spark=spark, sc=spark.sparkContext)
    shell.events.unregister("pre_run_cell", _start_spark_session)


shell = get_ipython()
shell.events.register("pre_run_cell", _start_spark_session)
